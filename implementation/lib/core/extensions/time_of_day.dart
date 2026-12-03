// Presentation-oriented time of day conversions. Not a recurrence, timezone-projection or
// persistence policy.
//
import 'package:material_ui/material_ui.dart';

/// Presentation-oriented time of day conversions. Not a recurrence, timezone-projection
/// or persistence policy.
extension TimeOfDayExtension on TimeOfDay {
  /// Converts `TimeOfDay` to a formatted string (e.g., "14:30").
  String get toDayTimeString =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// Returns the to minute as int representation using the explicit conversion below
  /// without persisting/mutating input.
  int get toMinuteAsInt => hour * 60 + minute;

  /// Returns the to date time representation using the explicit conversion below without
  /// persisting/mutating input.
  DateTime toDateTime(DateTime date) {
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  /// Returns the to duration representation using the explicit conversion below without
  /// persisting/mutating input.
  Duration toDuration() => Duration(hours: hour, minutes: minute);
}
