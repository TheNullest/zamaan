import 'package:drift/drift.dart';

Future<QueryExecutor> openDatabaseConnection() => Future.error(
  UnsupportedError('Local database storage is not supported on this platform.'),
);
