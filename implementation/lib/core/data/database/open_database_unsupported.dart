// Reports unsupported platform storage rather than silently creating volatile data.
//
import 'open_database.dart' show DatabaseInstallation;

/// Throws UnsupportedError because this platform has no supported durable SQLite opener.
Future<DatabaseInstallation> openInstallationDatabase() => Future.error(
  UnsupportedError('Local database storage is not supported on this platform.'),
);

/// Unsupported platforms never allocate a recovery evaluation store.
Future<DatabaseInstallation> openEvaluationInstallation(String slot) =>
    openInstallationDatabase();
