import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

/// Only these native targets have an installation ownership implementation.
bool get supportsNativeRecovery => Platform.isAndroid || Platform.isWindows;

/// A private SQLite executor opened inside the recovery worker isolate.
/// Staging opens no platform files, preferences or device journals.
QueryExecutor recoveryMemoryDatabase() => NativeDatabase.memory();
