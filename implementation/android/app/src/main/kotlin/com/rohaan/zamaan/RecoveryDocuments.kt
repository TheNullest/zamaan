package com.rohaan.zamaan

import android.app.Activity
import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * One transient Storage Access Framework operation owned by the activity.
 * SAF creates a new document for export and grants no broad storage access.
 * Provider bytes are processed on a worker; no plaintext or key crosses the channel.
 */
internal class RecoveryDocuments(private val activity: Activity, messenger: BinaryMessenger) {
    /** One pending picker/worker operation, retained through the result callback. */
    private class Operation(val result: MethodChannel.Result, val encrypted: ByteArray?) {
        /** Worker-visible request to stop and clean up its own output. */
        val cancelled = AtomicBoolean(false)

        /** Main-thread flag identifying whether the scoped picker has returned. */
        var pickerReturned = false
    }

    /** Single worker serializes all provider effects away from Android's main thread. */
    private val worker = Executors.newSingleThreadExecutor()

    /** Activity-thread state, kept until the worker has closed its provider handle. */
    private var operation: Operation? = null

    /** Activity-owned bridge to the explicitly selected document. */
    private val channel = MethodChannel(messenger, "zamaan/recovery_documents").apply {
        setMethodCallHandler { call, result ->
            when (call.method) {
                "cancel" -> {
                    operation?.let {
                        it.cancelled.set(true)
                        if (!it.pickerReturned) {
                            activity.finishActivity(REQUEST)
                        }
                    }
                    result.success(null)
                }
                "read" -> select(null, result)
                "write" -> {
                    val bytes = call.arguments as? ByteArray
                    if (bytes == null || bytes.isEmpty() || bytes.size > MAX_ARCHIVE_BYTES) {
                        result.error("limit", "Archive exceeds its supported size.", null)
                    } else {
                        select(bytes, result)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Opens the system picker without keeping a persistent URI grant. */
    private fun select(encrypted: ByteArray?, result: MethodChannel.Result) {
        if (operation != null) {
            result.error("busy", "A document operation is already active.", null)
            return
        }
        operation = Operation(result, encrypted)
        val intent = if (encrypted == null) {
            Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*")
        } else {
            Intent(Intent.ACTION_CREATE_DOCUMENT).setType("application/octet-stream")
                .putExtra(Intent.EXTRA_TITLE, "zamaan-backup.zamaan")
        }
        intent.addCategory(Intent.CATEGORY_OPENABLE)
        try {
            activity.startActivityForResult(intent, REQUEST)
        } catch (_: RuntimeException) {
            operation = null
            result.error("unavailable", "Could not open document selection.", null)
        }
    }

    /** Completes our picker request and leaves unrelated activity results untouched. */
    fun accept(request: Int, resultCode: Int, data: Intent?): Boolean {
        if (request != REQUEST) return false
        val current = operation ?: return true
        if (current.pickerReturned) return true
        current.pickerReturned = true
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            finish(current, if (current.encrypted == null) null else "cancelled")
            return true
        }
        if (uri.scheme != ContentResolver.SCHEME_CONTENT) {
            if (current.encrypted == null) fail(current, "read") else finish(current, "failed")
            return true
        }
        worker.execute {
            if (current.encrypted == null) {
                try {
                    finish(current, read(uri, current))
                } catch (_: Limit) {
                    fail(current, "limit")
                } catch (_: Exception) {
                    if (current.cancelled.get()) finish(current, null) else fail(current, "read")
                }
            } else {
                finish(current, write(uri, current))
            }
        }
        return true
    }

    /** Reads one scoped handle into bounded operation-owned storage. */
    private fun read(uri: Uri, current: Operation): ByteArray {
        val output = ByteArrayOutputStream()
        val buffer = ByteArray(CHUNK_BYTES)
        val source = activity.contentResolver.openInputStream(uri) ?: throw IOException()
        source.use {
            while (true) {
                if (current.cancelled.get()) throw IOException()
                val count = it.read(buffer)
                if (count < 0) break
                if (count == 0) throw IOException()
                if (count > MAX_ARCHIVE_BYTES - output.size()) throw Limit()
                output.write(buffer, 0, count)
            }
        }
        return output.toByteArray()
    }

    /**
     * Writes only to a newly created URI. A failed/interrupted provider write
     * is partial unless deletion of that operation's document is confirmed.
     */
    private fun write(uri: Uri, current: Operation): String {
        val bytes = current.encrypted ?: return "failed"
        try {
            if (current.cancelled.get()) throw IOException()
            val sink = activity.contentResolver.openOutputStream(uri, "wt") ?: throw IOException()
            sink.use {
                for (offset in bytes.indices step CHUNK_BYTES) {
                    if (current.cancelled.get()) throw IOException()
                    it.write(bytes, offset, minOf(CHUNK_BYTES, bytes.size - offset))
                }
                it.flush()
            }
            if (current.cancelled.get()) throw IOException()
        } catch (_: Exception) {
            val deleted = try {
                DocumentsContract.deleteDocument(activity.contentResolver, uri)
            } catch (_: Exception) {
                false
            }
            return if (!deleted) "partial" else if (current.cancelled.get()) "cancelled" else "failed"
        }
        // Some providers acknowledge a write without permitting readback.
        // Return a distinct result for that case, truncation or changed bytes.
        return try {
            if (read(uri, current).contentEquals(bytes)) "verified" else "unverified"
        } catch (_: Exception) {
            "unverified"
        }
    }

    /** Delivers an operation result only while its activity still owns it. */
    private fun finish(current: Operation, value: Any?) = activity.runOnUiThread {
        if (operation === current) {
            operation = null
            current.result.success(value)
        }
    }

    /** Returns only stable, sanitized error categories to Dart. */
    private fun fail(current: Operation, code: String) = activity.runOnUiThread {
        if (operation === current) {
            operation = null
            current.result.error(code, "Could not read the backup document.", null)
        }
    }

    /**
     * Revokes the activity's channel and asks active I/O to stop. A pending
     * create-document launch may already have produced an output, so teardown
     * cannot acknowledge either clean cancellation or a verified write.
     */
    fun close() {
        channel.setMethodCallHandler(null)
        operation?.let {
            it.cancelled.set(true)
            if (it.encrypted == null) {
                it.result.error("unavailable", "The document operation was interrupted.", null)
            } else {
                it.result.success("unverified")
            }
        }
        operation = null
        worker.shutdown()
    }

    /** A provider read exceeded the maximum byte count before allocation. */
    private class Limit : IOException()

    private companion object {
        const val REQUEST = 0x5A27
        const val CHUNK_BYTES = 64 * 1024
        // Keep this provisional platform ceiling aligned with RecoveryLimits.
        const val MAX_ARCHIVE_BYTES = 8 * 1024 * 1024 + 54
    }
}
