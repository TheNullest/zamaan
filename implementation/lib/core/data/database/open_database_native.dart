// Opens support-directory SQLite in a background isolate with WAL, FULL synchronization,
// foreign keys and bounded busy timeout. Never opens legacy Hive paths.
//
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'installation_lock.dart';
import 'native_sqlite_executor.dart';
import 'open_database.dart' show DatabaseInstallation;

export 'native_sqlite_executor.dart'
    show openCheckedNativeDatabase, openNativeDatabase;

/// Acquires ownership before opening or migrating the support-directory store.
/// The returned lease survives closing and reopening the SQLite driver.
Future<DatabaseInstallation> openInstallationDatabase() async {
  final support = await getApplicationSupportDirectory();
  final directory = Directory(
    '${support.path}${Platform.pathSeparator}persistence',
  );
  await directory.create(recursive: true);
  final exclusive = Platform.isAndroid || Platform.isWindows;
  final lock = exclusive ? await InstallationLock.acquire(directory) : null;
  final file = File('${directory.path}${Platform.pathSeparator}zamaan.sqlite');
  return (
    open: () => openCheckedNativeDatabase(file),
    reopen: () => openCheckedNativeDatabase(file, existing: true),
    release: () async => lock?.close(),
    exclusive: exclusive,
  );
}
