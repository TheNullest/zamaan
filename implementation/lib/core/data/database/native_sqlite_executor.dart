import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

/// SQLite's close-time checkpoint setting. It suppresses automatic WAL removal
/// when inspection or migration fails, while ordinary checkpointing stays enabled.
const _noCheckpointOnClose = 1006;

/// Checks the store before constructing its executor. [existing] requires
/// the same file on outcome reopen and therefore cannot create a fresh store.
/// The caller retains installation ownership from inspection through close.
Future<QueryExecutor> openCheckedNativeDatabase(
  File file, {
  bool existing = false,
}) async {
  if (existing && !await file.exists()) {
    throw StateError('Local storage is unavailable.');
  }
  await _inspectHeader(file);
  return _backgroundDatabase(file, preserveSidecars: true);
}

/// Opens a caller-owned SQLite file, including isolated integration fixtures.
QueryExecutor openNativeDatabase(File file) =>
    _backgroundDatabase(file, preserveSidecars: false);

/// Starts the same WAL/FULL executor for both paths. Installation owners
/// preserve sidecars through failed migration, rollback and outcome inspection.
QueryExecutor _backgroundDatabase(File file, {required bool preserveSidecars}) {
  return NativeDatabase.createInBackground(
    file,
    setup: (database) {
      // Install before any schema read so a failed SQLite open does not clean
      // up recovery evidence when Drift closes the native connection.
      if (preserveSidecars) {
        database.config.setIntConfig(_noCheckpointOnClose, 1);
      }
      database.execute('PRAGMA foreign_keys = ON');
      database.execute('PRAGMA busy_timeout = 5000');
      database.execute('PRAGMA journal_mode = WAL');
      database.execute('PRAGMA synchronous = FULL');
    },
  );
}

/// Fails before SQLite can alter the sidecars of a visibly damaged installation.
/// Ordinary SQLite migration, WAL recovery and integrity checks still own
/// decisions about content. Neither archive bytes nor paths enter this opener.
Future<void> _inspectHeader(File file) async {
  if (!await file.exists() || await file.length() == 0) {
    for (final suffix in ['-wal', '-shm', '-journal']) {
      if (await File('${file.path}$suffix').exists()) {
        throw StateError('Local storage has incomplete database evidence.');
      }
    }
    return;
  }
  final stream = await file.open();
  try {
    final header = await stream.read(100);
    const magic = 'SQLite format 3\u0000';
    if (header.length != 100 ||
        !header
            .take(magic.length)
            .indexed
            .every((entry) => entry.$2 == magic.codeUnitAt(entry.$1))) {
      throw StateError('Local storage has an unreadable database header.');
    }
  } finally {
    await stream.close();
  }
}
