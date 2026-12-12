// Selects the native staging executor when dart:io exists.
export 'recovery_platform_unsupported.dart'
    if (dart.library.io) 'recovery_platform_native.dart';
