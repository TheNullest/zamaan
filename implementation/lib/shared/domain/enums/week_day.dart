// Typed week day vocabulary/labels. Declaring a value does not execute a workflow or
// establish ordinal persistence.
//
import 'package:zamaan/core/utils/domain_text.dart';

/// Represents the days of the week, with Persian translations for VM.
/// This is strictly for VM purposes and **not intended for database storage**.
///
/// **First day of week**: Monday (دوشنبه).
///
/// Example Usage:
/// ```dart
/// print(WeekDay.monday.name); // Output: "monday"
/// print(WeekDay.monday.nameInPersian); // Output: "دوشنبه"
/// print(WeekDay.fromName("monday")); // Output: WeekDay.monday
/// print(WeekDay.fromIndex(3, inPersian: true)); // Output: "پنج‌شنبه" (Thursday)
/// ```

enum WeekDay {
  /// Monday in the declared Monday-first weekday order.
  monday('دوشنبه'),

  /// Tuesday in the declared Monday-first weekday order.
  tuesday('سه‌شنبه'),

  /// Wednesday in the declared Monday-first weekday order.
  wednesday('چهارشنبه'),

  /// Thursday in the declared Monday-first weekday order.
  thursday('پنج‌شنبه'),

  /// Friday in the declared Monday-first weekday order.
  friday('جمعه'),

  /// Saturday in the declared Monday-first weekday order.
  saturday('شنبه'),

  /// Sunday in the declared Monday-first weekday order.
  sunday('یکشنبه');

  /// Persian equivalent used for VM display.
  const WeekDay(this._inPersian);

  /// Retained Persian display label for this enum value.
  final String _inPersian;

  /// Retrieves a `WeekDay` by its English name.
  /// Throws an exception if the name is invalid.
  ///
  /// Example:
  /// ```dart
  /// print(WeekDay.fromName("friday")); // Output: WeekDay.friday
  /// ```
  static WeekDay fromName(String name) {
    return WeekDay.values.firstWhere(
      (e) => e.name.toLowerCase() == name.toLowerCase(),
      orElse: () => throw Exception('The WeekDay "$name" is not defined.'),
    );
  }

  /// Retrieves either the English or Persian name using its index.
  /// Throws an exception if the index is invalid.
  ///
  /// Example:
  /// ```dart
  /// print(WeekDay.fromIndex(2)); // Output: "Monday"
  /// print(WeekDay.fromIndex(2, inPersian: true)); // Output: "دوشنبه"
  /// ```
  static String fromIndex(int index, {bool inPersian = false}) {
    if (index < 0 || index >= WeekDay.values.length) {
      throw Exception('The WeekDay index $index is not valid.');
    }
    final item = WeekDay.values[index];
    return inPersian ? item._inPersian : item.name;
  }

  /// Returns the label at a checked zero-based enum index. Despite the legacy name, it does
  /// not accept DateTime.weekday values directly.
  static String fromDateTimeIndex(int index) {
    if (index < 0 || index >= WeekDay.values.length) {
      throw Exception('The WeekDay index $index is not valid.');
    }
    return WeekDay.values[index].name;
  }

  /// Maps [WeekDay] enum values to short strings
  String get threeWordsFormat => name.substring(0, 3);

  /// Returns the English name with proper capitalization.
  ///
  /// Example:
  /// ```dart
  /// print(WeekDay.saturday.name); // Output: "Saturday"
  /// ```
  String get name => toString().substring(8).toSentenceCase();

  /// Returns index plus one, matching Dart weekday numbering for the declared Monday-first
  /// order.
  int get dateTimeWeekDayIndex => index + 1;

  /// Compares this enum value with the supplied date weekday using one-based Dart numbering.
  bool dateTimeWeekDayCompare(DateTime date) =>
      dateTimeWeekDayIndex == date.weekday;

  /// Returns the Persian name for VM display.
  ///
  /// Example:
  /// ```dart
  /// print(WeekDay.thursday.nameInPersian); // Output: "پنج‌شنبه"
  /// ```
  String get nameInPersian => _inPersian;
}
