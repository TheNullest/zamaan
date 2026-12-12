// Opens browser SQLite with deployed WASM/worker assets and refuses volatile/unsafe
// fallbacks. Browser durability requires separate runtime validation.
//
import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

import 'open_database.dart' show DatabaseInstallation;

/// Opens ordinary browser storage without advertising exclusive recovery.
Future<DatabaseInstallation> openInstallationDatabase() async => (
  open: _openDatabaseConnection,
  reopen: _openDatabaseConnection,
  release: () async {},
  exclusive: false,
);

/// Browser installations cannot open recovery evaluation storage.
Future<DatabaseInstallation> openEvaluationInstallation(String slot) =>
    Future.error(UnsupportedError('Recovery requires native storage.'));

/// Requires version-matched SQLite WASM and Drift worker deployment assets.
Future<QueryExecutor> _openDatabaseConnection() async {
  final opened = await WasmDatabase.open(
    databaseName: 'zamaan',
    sqlite3Uri: Uri.parse('sqlite3.wasm'),
    driftWorkerUri: Uri.parse('drift_worker.dart.js'),
  );
  if (opened.chosenImplementation == WasmStorageImplementation.inMemory ||
      opened.chosenImplementation ==
          WasmStorageImplementation.unsafeIndexedDb) {
    await opened.resolvedExecutor.executor.close();
    throw UnsupportedError(
      'This browser cannot provide reliable local persistence. '
      'Use a supported browser or the native application.',
    );
  }
  return opened.resolvedExecutor;
}
