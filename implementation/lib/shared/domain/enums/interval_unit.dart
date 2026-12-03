// Typed interval unit vocabulary/labels. Declaring a value does not execute a workflow or
// establish ordinal persistence.
//
import 'package:zamaan/core/utils/domain_text.dart';

/// Represents time interval units with corresponding Persian translations for VM display.
///
/// This enum is used for specifying units of time (such as when scheduling durations),
/// and provides both English and Persian representations. It is designed for VM purposes only.
///
/// **Example Usage:**
/// ```dart
/// print(IntervalUnit.hours.name);             // Output: "Hours"
/// print(IntervalUnit.hours.nameInPersian);      // Output: "ساعت"
/// print(IntervalUnit.fromName("days"));         // Output: IntervalUnit.days
/// print(IntervalUnit.fromIndex(2, inPersian: true)); // Output: "هفته"
/// ```

enum IntervalUnit {
  /// Represents mintues as an interval unit.

  minutes('دقیقه'),

  /// Represents hours as an interval unit.

  hours('ساعت'),

  /// Represents days as an interval unit.

  days('روز'),

  /// Represents weeks as an interval unit.

  weeks('هفته'),

  /// Represents months as an interval unit.

  months('ماه'),

  /// Represents years as an interval unit.

  years('سال');

  /// Constructs an [IntervalUnit] with its Persian translation.
  const IntervalUnit(this._inPersian);

  /// The Persian representation used for VM display.
  final String _inPersian;

  /// Retrieves an [IntervalUnit] by its English name.
  /// Comparison is case-insensitive.
  ///
  /// **Example:**
  /// ```dart
  /// print(IntervalUnit.fromName("weeks")); // Output: IntervalUnit.weeks
  /// ```
  static IntervalUnit fromName(String name) {
    return IntervalUnit.values.firstWhere(
      (e) => e.name.toLowerCase() == name.toLowerCase(),
      orElse: () => throw Exception('The IntervalUnit "$name" is not defined.'),
    );
  }

  /// Retrieves either the English or Persian name using the index of the [IntervalUnit].
  /// Throws an exception if the index is invalid.
  ///
  /// **Example:**
  /// ```dart
  /// print(IntervalUnit.fromIndex(1)); // Output: "Days"
  /// print(IntervalUnit.fromIndex(1, inPersian: true)); // Output: "روز"
  /// ```
  static String fromIndex(int index, {bool inPersian = false}) {
    if (index < 0 || index >= IntervalUnit.values.length) {
      throw Exception('The IntervalUnit index $index is not valid.');
    }
    final item = IntervalUnit.values[index];
    return inPersian ? item._inPersian : item.name;
  }

  /// Returns the English name with proper capitalization.
  ///
  /// It extracts the enum's value from its string representation and applies [DomainStringText.toSentenceCase].
  ///
  /// **Example:**
  /// ```dart
  /// print(IntervalUnit.months.name); // Output: "Months"
  /// ```
  String get name => toString().split('.').last.toSentenceCase();

  /// Returns the Persian name for VM display.
  ///
  /// **Example:**
  /// ```dart
  /// print(IntervalUnit.days.nameInPersian); // Output: "روز"
  /// ```
  String get nameInPersian => _inPersian;
}
