// Local minute-precision wall-clock value with assertion-only bounds; not a timezone-
// resolved instant.
//
// lib/core/value_objects/hour_minute.dart
/// Local wall-clock hour/minute value with assertion-only bounds. Does not resolve DST or
/// enforce release-mode validation.
class HourMinute {
  /// Local hour; bounds are asserted from zero through 23.
  final int hour; // 0-23
  /// Local minute; bounds are asserted from zero through 59.
  final int minute; // 0-59

  /// Constructs HourMinute with assertion-based bounds. These development assertions are
  /// not release input validation.
  ///
  /// [hour]: Local hour; bounds are asserted from zero through 23.
  /// [minute]: Local minute; bounds are asserted from zero through 59.
  const HourMinute(this.hour, this.minute)
    : assert(hour >= 0 && hour <= 23),
      assert(minute >= 0 && minute <= 59);

  /// Converts the supplied representation into HourMinute using the conversion below,
  /// without persisting it.
  factory HourMinute.fromDateTime(DateTime dateTime) =>
      HourMinute(dateTime.hour, dateTime.minute);

  /// Wall-clock hour/minute expressed as minutes after local midnight.
  int get minutesSinceMidnight => hour * 60 + minute;

  /// Combines local hour/minute with the supplied Gregorian date.
  DateTime onDate(DateTime date) =>
      DateTime(date.year, date.month, date.day, hour, minute);

  /// Returns the display/diagnostic representation without persisting state.
  @override
  String toString() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// Compares the same hour/minute value type and components.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HourMinute &&
          runtimeType == other.runtimeType &&
          hour == other.hour &&
          minute == other.minute;

  /// Hash consistent with the implemented value equality.
  @override
  int get hashCode => Object.hash(hour, minute);
}
