// Opens support-directory SQLite in a background isolate with WAL, FULL synchronization,
// foreign keys and bounded busy timeout. Never opens legacy Hive paths.
//
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

/// Uses application support storage, separate from the legacy Documents Hive files.
Future<QueryExecutor> openDatabaseConnection() async {
  final support = await getApplicationSupportDirectory();
  final directory = Directory(
    '${support.path}${Platform.pathSeparator}persistence',
  );
  await directory.create(recursive: true);
  return openNativeDatabase(
    File('${directory.path}${Platform.pathSeparator}zamaan.sqlite'),
  );
}

/// The caller supplies the file explicitly, including for isolated test databases.
QueryExecutor openNativeDatabase(File file) =>
    NativeDatabase.createInBackground(
      file,
      setup: (database) {
        database.execute('PRAGMA foreign_keys = ON');
        database.execute('PRAGMA busy_timeout = 5000');
        database.execute('PRAGMA journal_mode = WAL');
        database.execute('PRAGMA synchronous = FULL');
      },
    );
