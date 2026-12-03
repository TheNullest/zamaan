// Optional platform key/value secure-storage adapter; not a selected database encryption or
// backup-key mechanism.
//
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Optional platform key/value secure-storage adapter; not a selected database
/// encryption or backup-key mechanism.
abstract class FlutterSecureStorageWrapper {
  /// Reads an optional platform secure-storage string for the supplied key; plugin
  /// failures propagate.
  Future<String?> read(String key);

  /// Awaits platform secure-storage persistence for the supplied key/value; plugin
  /// failures propagate. Does not configure database encryption.
  Future<void> write({required String key, required String value});
}

/// Optional platform key/value secure-storage adapter; not a selected database
/// encryption or backup-key mechanism.
class FlutterSecureStorageWrapperImpl implements FlutterSecureStorageWrapper {
  /// Retained storage configuration.
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  /// Reads an optional platform secure-storage string for the supplied key; plugin
  /// failures propagate.
  @override
  Future<String?> read(String key) => _storage.read(key: key);

  /// Awaits platform secure-storage persistence for the supplied key/value; plugin
  /// failures propagate. Does not configure database encryption.
  @override
  Future<void> write({required String key, required String value}) =>
      _storage.write(key: key, value: value);
}
