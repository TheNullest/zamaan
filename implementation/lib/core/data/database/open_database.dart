// Selects the platform-specific opener without exposing platform APIs to domain code.
//
import 'package:drift/drift.dart';

export 'open_database_unsupported.dart'
    if (dart.library.io) 'open_database_native.dart'
    if (dart.library.js_interop) 'open_database_web.dart';

/// Opens and reopens one SQLite installation while holding platform ownership.
typedef DatabaseInstallation = ({
  Future<QueryExecutor> Function() open,
  Future<QueryExecutor> Function() reopen,
  Future<void> Function() release,
  bool exclusive,
});
