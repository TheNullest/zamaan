import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/services/schedule_timezone.dart';
import 'schedule_timezone_extension.g.dart';

/// Offline IANA adapter retaining the full pinned historical package and
/// supplementing its dated transitions with independently generated TZif rules.
/// The domain still owns wall-time resolution and gap/overlap policy.
final class IanaScheduleTimezones implements ScheduleTimezoneDatabase {
  /// Uses immutable embedded data, without runtime files, network or OS lookup.
  const IanaScheduleTimezones();

  /// IANA release shared by the historical package and the generated extension.
  static const dataVersion = '2026e';

  /// Private name snapshot prevents later global package initialization from
  /// changing the adapter's named locations.
  static final Map<String, tz.Location> _bundledLocations = _load();

  /// Cached immutable rules and offset bounds for exact packaged names.
  static final _rules = <String, _IanaScheduleRules>{};

  /// Rejects a mismatched generated release before exposing named rules.
  static Map<String, tz.Location> _load() {
    if (scheduleExtensionVersion != dataVersion) {
      throw const ScheduleTimezoneException(
        null,
        'Mismatched timezone data version.',
      );
    }
    tzdata.initializeTimeZones();
    return Map.unmodifiable(tz.timeZoneDatabase.locations);
  }

  /// Returns rules only for exact names recognized by the historical bundle.
  /// A missing future extension does not erase existing historical coverage.
  @override
  ScheduleTimezoneRules? lookup(String id) {
    final location = _bundledLocations[id];
    if (location == null) return null;
    return _rules.putIfAbsent(id, () {
      final index = scheduleExtensionNames[id];
      return _IanaScheduleRules(
        location,
        id,
        index == null ? null : scheduleExtensionPeriods[index],
      );
    });
  }
}

/// UTC offset periods from one historical location and its future extension.
final class _IanaScheduleRules implements ScheduleTimezoneRules {
  /// Includes both historical and future offset types in the wall inversion
  /// envelope. The generated list is immutable and shared across aliases.
  _IanaScheduleRules(this._location, this._id, this._future) {
    final future = _future;
    final offsets = <int>[
      for (final zone in _location.zones) zone.offset.inMilliseconds,
      if (future != null)
        for (var i = 0; i < future.length; i += 2) future[i] * 1000,
    ];
    minOffsetMillis = offsets.reduce((a, b) => a < b ? a : b);
    maxOffsetMillis = offsets.reduce((a, b) => a > b ? a : b);
    // Reject a disagreement at the join instead of bridging with a guessed
    // offset. The full overlap year is also checked in the validation suite.
    if (_future != null &&
        _futurePeriod(_seam - 1).offsetMillis !=
            _location
                .lookupTimeZone(_seam - 1)
                .timeZone
                .offset
                .inMilliseconds) {
      throw ScheduleTimezoneException(
        _id,
        'Incompatible timezone data at coverage seam.',
      );
    }
  }

  /// Pinned historical transition source, retaining previous pre-2038 behavior.
  final tz.Location _location;

  /// Exact requested alias used in explicit errors.
  final String _id;

  /// Initial offset seconds followed by transition UTC seconds/new offsets.
  /// Null means future coverage is unavailable for this exact name.
  final List<int>? _future;

  /// UTC join: first instant the historical package did not promise coverage.
  static final int _seam = DateTime.utc(2038).millisecondsSinceEpoch;

  /// Smallest supported offset across both immutable data sources.
  @override
  late final int minOffsetMillis;

  /// Largest supported offset across both immutable data sources.
  @override
  late final int maxOffsetMillis;

  /// Finds the last transition at or before [utcMillis]. The search compares
  /// exact UTC milliseconds, including the first millisecond of a new period.
  /// The final period is clipped at the verified exclusive coverage end.
  ({int offsetMillis, int? untilMillis}) _futurePeriod(int utcMillis) {
    final data = _future!;
    var low = 0;
    var high = data.length ~/ 2;
    while (low < high) {
      final mid = (low + high + 1) ~/ 2;
      if (data[mid * 2 - 1] * 1000 <= utcMillis) {
        low = mid;
      } else {
        high = mid - 1;
      }
    }
    return (
      offsetMillis: data[low * 2] * 1000,
      untilMillis: low * 2 + 1 < data.length
          ? data[low * 2 + 1] * 1000
          : scheduleExtensionEnd * 1000,
    );
  }

  /// Returns the half-open UTC period containing the input. Truly constant
  /// named rules remain available over the existing calendar domain, but a
  /// historically variable zone with a constant tail remains horizon-bounded.
  /// Missing future data never freezes a last known offset.
  @override
  ({int offsetMillis, int? untilMillis}) periodAt(int utcMillis) {
    if (utcMillis < _seam) {
      final period = _location.lookupTimeZone(utcMillis);
      return (
        offsetMillis: period.timeZone.offset.inMilliseconds,
        untilMillis: period.end < _seam ? period.end : _seam,
      );
    }
    if (_future == null) {
      throw ScheduleTimezoneException(
        _id,
        'No verified future timezone coverage.',
      );
    }
    if (minOffsetMillis == maxOffsetMillis && utcMillis < tz.maxTime) {
      return (offsetMillis: minOffsetMillis, untilMillis: null);
    }
    if (utcMillis >= scheduleExtensionEnd * 1000) {
      throw ScheduleTimezoneException(
        _id,
        'The instant is outside bundled transition coverage (through 2499 UTC).',
      );
    }
    return _futurePeriod(utcMillis);
  }
}
