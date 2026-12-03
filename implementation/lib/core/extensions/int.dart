// Presentation-oriented int conversions. Not a recurrence, timezone-projection or
// persistence policy.
//
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/extensions/time_of_day.dart';
import 'package:zamaan/core/utils/date_time.dart';

/// Presentation-oriented int conversions. Not a recurrence, timezone-projection or
/// persistence policy.
extension IntX on int {
  /// Interprets the integer as total elapsed minutes.
  Duration get toDuration => Duration(hours: this ~/ 60, minutes: this % 60);

  /// Converts total minutes into TimeOfDay; callers must supply a valid minute-of-day.
  TimeOfDay get toDayTime => TimeOfDay(hour: this ~/ 60, minute: this % 60);

  /// Adds this many elapsed minutes to local midnight. Across a timezone offset change this
  /// need not equal a wall-clock minute-of-day.
  DateTime toDateTimeForDate(DateTime date) => justDate(date).add(toDuration);

  /// Returns the to day time string representation using the explicit conversion below
  /// without persisting/mutating input.
  String get toDayTimeString => toDayTime.toDayTimeString;

  /// Formats an English ordinal using the implemented 11-13 exception and final digit;
  /// callers supply a sensible positive day.
  String get getMonthDayWithOrdinalSuffix {
    if (this >= 11 && this <= 13) return '${this}th';
    switch (this % 10) {
      case 1:
        return '${this}st';
      case 2:
        return '${this}nd';
      case 3:
        return '${this}rd';
      default:
        return '${this}th';
    }
  }
}
