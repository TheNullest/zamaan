import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/services/schedule_timezone.dart';

/// Offline IANA adapter for the package's full bundled variant, including
/// linked names. The domain owns transition policy and never imports this package.
final class IanaScheduleTimezones implements ScheduleTimezoneDatabase {
  /// Uses the embedded bundle on first lookup, not at application startup.
  /// The adapter never requires files, network access or OS zone lookup.
  const IanaScheduleTimezones();

  /// Takes a private name snapshot so later changes to package globals cannot
  /// alter which named rules this adapter uses.
  static final Map<String, tz.Location> _bundledLocations = _load();

  /// Reuses immutable offset bounds across candidate filtering and resolution.
  /// Keys are restricted to exact names from the bundle.
  static final _rules = <String, _IanaScheduleRules>{};

  /// Initializes the package only from the pinned offline data, then captures
  /// its named locations. Initialization errors propagate rather than falling
  /// back to the package's default local or UTC location.
  static Map<String, tz.Location> _load() {
    tzdata.initializeTimeZones();
    return Map.unmodifiable(tz.timeZoneDatabase.locations);
  }

  /// Returns rules for [id] only if exactly present in the packaged database.
  @override
  ScheduleTimezoneRules? lookup(String id) {
    final location = _bundledLocations[id];
    return location == null
        ? null
        : _rules.putIfAbsent(id, () => _IanaScheduleRules(location));
  }
}

/// Exposes period offsets from one packaged IANA location in UTC milliseconds.
final class _IanaScheduleRules implements ScheduleTimezoneRules {
  /// Uses [_location]'s recorded offset types to bound wall-to-UTC inversion.
  _IanaScheduleRules(this._location) {
    final offsets = _location.zones.map((zone) => zone.offset.inMilliseconds);
    minOffsetMillis = offsets.reduce((a, b) => a < b ? a : b);
    maxOffsetMillis = offsets.reduce((a, b) => a > b ? a : b);
  }

  /// A pinned location, including its initial period and dated transitions.
  final tz.Location _location;

  /// First UTC instant outside the bundled complete year horizon for variable
  /// offsets. The library stores transitions but does not expand POSIX tails;
  /// do not accept its silent final-offset extrapolation beyond 2037.
  static final int _variableOffsetEnd = DateTime.utc(2038)
      .millisecondsSinceEpoch;

  /// Minimum historical offset for this location in milliseconds.
  @override
  late final int minOffsetMillis;

  /// Maximum historical offset for this location in milliseconds.
  @override
  late final int maxOffsetMillis;

  /// Reads the half-open period containing [utcMillis]. A constant-offset name
  /// has no transition horizon; a variable name fails outside the supported
  /// future window even if its most recent offset has not changed in years.
  @override
  ({int offsetMillis, int? untilMillis}) periodAt(int utcMillis) {
    final limit = minOffsetMillis == maxOffsetMillis
        ? tz.maxTime
        : _variableOffsetEnd;
    if (utcMillis >= limit) {
      throw ScheduleTimezoneException(
        _location.name,
        'The instant is outside bundled transition coverage (through 2037 UTC).',
      );
    }
    final period = _location.lookupTimeZone(utcMillis);
    // Clip the last period as well as direct lookups: the resolver may otherwise
    // accept a candidate beyond the cutoff while scanning from an earlier instant.
    final end = period.end < limit ? period.end : limit;
    return (
      offsetMillis: period.timeZone.offset.inMilliseconds,
      untilMillis: end == tz.maxTime ? null : end,
    );
  }
}
