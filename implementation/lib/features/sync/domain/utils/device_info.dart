// Shared device info utilities limited to the explicit operations below; no remote or
// persistence workflow is implied.
//
import 'package:zamaan/features/sync/domain/enums/os.dart';

/// Shared device info utilities limited to the explicit operations below; no remote or
/// persistence workflow is implied.
class DeviceInfo {
  /// Creates DeviceInfo from its explicit dependencies and values.
  const DeviceInfo({
    required this.deviceId,
    required this.os,
    required this.osVersion,
    required this.manufacturer,
    required this.model,
    required this.appVersion,
  });

  /// Retained device id component of this device info value.
  final String deviceId;

  /// Retained os component of this device info value.
  final OS os;

  /// Retained os version component of this device info value.
  final String osVersion;

  /// Retained manufacturer component of this device info value.
  final String manufacturer;

  /// Retained model component of this device info value.
  final String model;

  /// Retained app version component of this device info value.
  final String appVersion;
}
