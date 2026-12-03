// Selects the platform-specific opener without exposing platform APIs to domain code.
//
export 'open_database_unsupported.dart'
    if (dart.library.io) 'open_database_native.dart'
    if (dart.library.js_interop) 'open_database_web.dart';
