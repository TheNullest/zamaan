import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'recovery_contracts.dart';

/// Input captured from a Windows file chooser by the caller.
final class WindowsRecoveryInput implements RecoveryInput {
  /// Streams the selected [file] only when candidate preparation starts.
  const WindowsRecoveryInput(this.file);

  /// Scoped path granted by the caller's file selection.
  final File file;

  /// Opens one native read, in dart:io's bounded chunks.
  @override
  Stream<List<int>> openRead(RecoveryCancellation cancellation) =>
      cancellation.requested ? const Stream.empty() : file.openRead();
}

/// Windows same-volume, create-only publication of an encrypted archive.
final class WindowsRecoveryOutput implements RecoveryOutput {
  /// Publishes to the selected [destination]. Existing files are preserved.
  const WindowsRecoveryOutput(this.destination);

  /// User-selected location for a new file.
  final File destination;

  /// Flushes and verifies encrypted temporary data before atomic publication.
  /// A second process creating the target first wins without data loss.
  @override
  Future<RecoveryStatus> publish(
    Uint8List encrypted,
    RecoveryCancellation cancellation,
  ) async {
    if (!Platform.isWindows) return RecoveryStatus.unsupportedRuntime;
    if (cancellation.requested) return RecoveryStatus.cancelled;
    if (encrypted.length > RecoveryLimits.archiveBytes) {
      return RecoveryStatus.limitExceeded;
    }
    Directory? temporaryDirectory;
    File? temporary;
    var published = false;
    try {
      temporaryDirectory = await destination.absolute.parent.createTemp(
        '.zamaan-backup-',
      );
      temporary = File(
        '${temporaryDirectory.path}${Platform.pathSeparator}archive.tmp',
      );
      final handle = await temporary.open(mode: FileMode.writeOnly);
      try {
        const chunkSize = 64 * 1024;
        for (var start = 0; start < encrypted.length; start += chunkSize) {
          if (cancellation.requested) return RecoveryStatus.cancelled;
          final end = (start + chunkSize).clamp(0, encrypted.length);
          await handle.writeFrom(encrypted, start, end);
        }
        await handle.flush();
      } finally {
        await handle.close();
      }
      if (!await _verified(temporary, encrypted)) {
        return RecoveryStatus.exportUnverified;
      }
      if (cancellation.requested) return RecoveryStatus.cancelled;
      published = _publishNewFile(
        temporary.absolute.path,
        destination.absolute.path,
      );
      if (!published) return RecoveryStatus.fileWriteFailed;
      return await _verified(destination, encrypted)
          ? RecoveryStatus.exported
          : RecoveryStatus.exportUnverified;
    } catch (_) {
      return published
          ? RecoveryStatus.exportUnverified
          : RecoveryStatus.fileWriteFailed;
    } finally {
      // Only remove this operation's private temp. Publication never deletes
      // or uses an overwrite fallback for an existing destination.
      try {
        if (await temporary?.exists() ?? false) await temporary!.delete();
        await temporaryDirectory?.delete();
      } on FileSystemException {
        // The orphan holds ciphertext only. The selected destination outcome
        // is independent of permission to clean an adjacent temp directory.
      }
    }
  }
}

/// Reads at most the exact expected envelope and rejects truncation/trailing data.
Future<bool> _verified(File file, Uint8List expected) async {
  var offset = 0;
  await for (final chunk in file.openRead()) {
    if (chunk.length > expected.length - offset) return false;
    for (final byte in chunk) {
      if (byte != expected[offset++]) return false;
    }
  }
  return offset == expected.length;
}

/// Win32 no-replace move. MOVEFILE_WRITE_THROUGH requests flush and
/// MOVEFILE_COPY_ALLOWED is omitted so a cross-volume copy cannot occur.
bool _publishNewFile(String temporary, String destination) {
  final move = DynamicLibrary.open('kernel32.dll')
      .lookupFunction<
        Int32 Function(Pointer<Utf16>, Pointer<Utf16>, Uint32),
        int Function(Pointer<Utf16>, Pointer<Utf16>, int)
      >('MoveFileExW');
  return using(
    (arena) =>
        move(
          temporary.toNativeUtf16(allocator: arena),
          destination.toNativeUtf16(allocator: arena),
          8,
        ) !=
        0,
  );
}
