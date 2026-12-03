// Presentation-oriented duration conversions. Not a recurrence, timezone-projection or
// persistence policy.
//
import 'package:material_ui/material_ui.dart';

/// Presentation-oriented duration conversions. Not a recurrence, timezone-projection or
/// persistence policy.
extension DurationX on Duration {
  /// Uses whole duration minutes as local wall-clock hour/minute on the supplied Gregorian
  /// date. Seconds are discarded; this is not elapsed-time addition across DST.
  DateTime toDateTimeForDate(DateTime date) {
    final totalMinutes = inMinutes;
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;

    return DateTime(date.year, date.month, date.day, hours, minutes);
  }

  /// Returns the to day time representation using the explicit conversion below without
  /// persisting/mutating input.
  TimeOfDay toDayTime() =>
      TimeOfDay(hour: inMinutes ~/ 60, minute: inMinutes % 60);
}
