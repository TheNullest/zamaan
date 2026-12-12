import 'dart:io';

/// Locks the installation's store directory for the lifetime of its native
/// application graph, including uncertain commit reopen. The lock file is
/// never unlinked, so subsequent processes always contend on the same object.
final class InstallationLock {
  /// Owns the canonical installation key and open operating-system handle.
  InstallationLock._(this._key, this._handle);

  /// Normalized directory identity for intra-isolate ownership checks.
  final String _key;

  /// Open native handle holding the byte-range lock.
  final RandomAccessFile _handle;

  /// Whether this instance has released its handle.
  bool _closed = false;

  /// POSIX record locks are process-owned. Also reject a concurrent open in
  /// the application isolate before opening a second handle on the same inode.
  static final _held = <String>{};

  /// Acquires a nonblocking native exclusive lock adjacent to the database.
  /// Throws before any store is opened if ownership is unavailable.
  static Future<InstallationLock> acquire(Directory directory) async {
    final path = await directory.resolveSymbolicLinks();
    final key = Platform.isWindows ? path.toLowerCase() : path;
    if (!_held.add(key)) throw StateError('Local storage is already open.');
    RandomAccessFile? handle;
    try {
      handle = await File('$path${Platform.pathSeparator}installation.lock')
          .open(mode: FileMode.append);
      await handle.lock(FileLock.exclusive, 0, 1);
      return InstallationLock._(key, handle);
    } catch (_) {
      try {
        await handle?.close();
      } finally {
        _held.remove(key);
      }
      rethrow;
    }
  }

  /// Releases ownership only after SQLite closes. Process termination also
  /// releases the OS lock without removing the durable file.
  Future<void> close() async {
    if (_closed) return;
    await _handle.close();
    _closed = true;
    _held.remove(_key);
  }
}
