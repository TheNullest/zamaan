// Android Flutter activity entry point. Uses standard embedding; business workflows and
// database lifecycle are owned by Dart composition.
//
package com.rohaan.zamaan

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

/** Hosts Flutter, exposes Android's named timezone, and opens notification settings on request. */
class MainActivity : FlutterActivity() {
    /**
     * Binds discovery and explicit settings actions to [flutterEngine] after plugin registration.
     * Each call samples Android's default timezone ID without caching it in
     * the activity. Dart validates the name against its offline rules.
     */
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zamaan/device_timezone")
            .setMethodCallHandler { call, result ->
                if (call.method == "capture") {
                    // This is the OS ID, not DateTime's localized abbreviation.
                    // Dart rejects custom offsets and names absent in its offline rules.
                    result.success(TimeZone.getDefault().id)
                } else {
                    result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zamaan/reminder_settings")
            .setMethodCallHandler { call, result ->
                if (call.method != "openNotifications") {
                    result.notImplemented()
                } else {
                    try {
                        openNotificationSettings()
                        result.success(null)
                    } catch (error: RuntimeException) {
                        result.error("settings_unavailable", "Could not open notification settings.", null)
                    }
                }
            }
    }

    /** Opens the current app's notification page, with the app page on Android 7. */
    private fun openNotificationSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                .setData(Uri.fromParts("package", packageName, null))
        }
        startActivity(intent)
    }
}
