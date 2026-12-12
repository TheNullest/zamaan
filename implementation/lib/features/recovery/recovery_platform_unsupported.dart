import 'package:drift/drift.dart';

/// Recovery requires a verified native ownership mechanism.
bool get supportsNativeRecovery => false;

/// Web and other non-native runtimes cannot open a recovery staging store.
QueryExecutor recoveryMemoryDatabase() =>
    throw UnsupportedError('Native recovery is unavailable.');
