// Reports unsupported platform storage rather than silently creating volatile data.
//
import 'package:drift/drift.dart';

/// Throws UnsupportedError because this platform has no supported durable SQLite opener.
Future<QueryExecutor> openDatabaseConnection() => Future.error(
  UnsupportedError('Local database storage is not supported on this platform.'),
);
