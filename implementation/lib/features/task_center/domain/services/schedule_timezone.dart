/// Widest absolute UTC offset supported by the occurrence materializer's
/// named-zone planning envelope, including historical offset transitions.
const maximumScheduleOffsetMillis = 26 * Duration.millisecondsPerHour;

/// Captures the current named device zone without exposing platform APIs.
abstract interface class DeviceScheduleZoneProvider {
  /// Reads a fresh IANA identity. Throws [ScheduleTimezoneException] when the
  /// platform or identity is unsupported. An offset alone is never sufficient.
  /// The result is a snapshot, not a lease on the live OS setting. A write
  /// may verify it again during preflight without holding a database lock.
  Future<String> capture();
}

/// Supplies immutable offline offset rules for exact named timezone identities.
/// Implementations must not substitute UTC, a device zone or a numeric offset.
abstract interface class ScheduleTimezoneDatabase {
  /// Returns a snapshot of the rules for [id], or null if it is unsupported.
  ScheduleTimezoneRules? lookup(String id);
}

/// One named zone's UTC offset periods. The domain resolves wall times from
/// these facts rather than inheriting an external library's gap/overlap policy.
abstract interface class ScheduleTimezoneRules {
  /// Smallest supported UTC offset, in milliseconds (possibly negative).
  int get minOffsetMillis;

  /// Largest supported UTC offset, in milliseconds (possibly negative).
  int get maxOffsetMillis;

  /// Returns the offset in effect at [utcMillis] (epoch milliseconds) and
  /// the period's exclusive UTC end, or null end if unbounded. A non-null end
  /// must be strictly after the input. Throws [ScheduleTimezoneException] for
  /// instants outside the available rules.
  ({int offsetMillis, int? untilMillis}) periodAt(int utcMillis);
}

/// A named timezone identity or its rules could not resolve the wall time.
final class ScheduleTimezoneException implements Exception {
  /// Explains why resolution with [zoneId] failed; null means no device
  /// identity was provided.
  const ScheduleTimezoneException(this.zoneId, this.reason);

  /// Exact requested identity, or null for a missing device snapshot.
  final String? zoneId;

  /// Failure detail suitable for a caller to report or log.
  final String reason;

  /// Describes the requested zone and failure without suggesting a fallback.
  @override
  String toString() =>
      'ScheduleTimezoneException (${zoneId ?? 'device timezone'}): $reason';
}
