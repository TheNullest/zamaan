import 'recovery_access.dart';

/// Runtimes without dart:io cannot resolve Windows dialog paths.
RecoveryFiles? get windowsRecoveryFiles => null;
