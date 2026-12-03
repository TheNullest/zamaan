import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/services/schedule_timezone.dart';

/// Discovers a named device timezone through the Android/Windows application
/// host. Other targets explicitly report unavailable discovery; offline fixed
/// zones do not depend on this adapter.
final class PlatformDeviceScheduleZone implements DeviceScheduleZoneProvider {
  /// Creates a stateless adapter; every [capture] samples the live OS setting.
  const PlatformDeviceScheduleZone();

  /// Matching channel registered by the native hosts, not a Flutter plugin.
  static const _channel = MethodChannel('zamaan/device_timezone');

  /// Returns an exact platform name or Windows' IANA mapping. The scheduling
  /// repository checks that the result exists in the pinned offline database.
  /// Throws [ScheduleTimezoneException] for unsupported hosts or failed reads;
  /// never substitutes a fixed offset, abbreviation, or fallback zone.
  @override
  Future<String> capture() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.windows)) {
      throw const ScheduleTimezoneException(
        null,
        'Device timezone discovery is unsupported on this platform.',
      );
    }
    try {
      final name = await _channel.invokeMethod<String>('capture');
      if (!isNamedScheduleZone(name)) {
        throw ScheduleTimezoneException(
          name,
          'The platform did not supply a named IANA timezone.',
        );
      }
      return name!;
    } on MissingPluginException {
      throw const ScheduleTimezoneException(
        null,
        'The application host does not provide device timezone discovery.',
      );
    } on PlatformException catch (error) {
      throw ScheduleTimezoneException(
        null,
        error.message ?? 'Device timezone discovery failed.',
      );
    }
  }
}
