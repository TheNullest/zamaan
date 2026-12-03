// Typed measurement category vocabulary/labels. Declaring a value does not execute a
// workflow or establish ordinal persistence.
//
import 'package:zamaan/core/utils/domain_text.dart';

/// Represents measurement categories with Persian translations for VM display.
/// This enum is strictly for VM purposes and **not intended for database storage**.
///
/// Example Usage:
/// ```dart
/// print(MeasurementCategory.length.name);         // Output: "Length"
/// print(MeasurementCategory.length.nameInPersian);  // Output: "طول"
/// print(MeasurementCategory.fromName("mass"));    // Output: MeasurementCategory.mass
/// print(MeasurementCategory.fromIndex(2, inPersian: true)); // Output: "مساحت"
/// ```

enum MeasurementCategory {
  /// Length variant of is.
  length('طول'),

  /// Mass variant of is.
  mass('جرم'),

  /// Area variant of is.
  area('مساحت'),

  /// Time variant of is.
  time('زمان'),

  /// Currency variant of is.
  currency('ارز'),

  /// Volume variant of is.
  volume('حجم'),

  /// Count variant of is.
  count('تعداد'), // Newly added category for countable units.

  /// Custom variant of is.
  custom('اختیاری');

  /// Constructs a [MeasurementCategory] with its Persian translation.
  const MeasurementCategory(this._inPersian);

  /// The Persian representation used for VM display.
  final String _inPersian;

  /// Retrieves a [MeasurementCategory] by its English name.
  /// Comparison is case-insensitive.
  ///
  /// Example:
  /// ```dart
  /// print(MeasurementCategory.fromName("mass")); // Output: MeasurementCategory.mass
  /// ```
  static MeasurementCategory fromName(String name) {
    return MeasurementCategory.values.firstWhere(
      (e) => e.name.toLowerCase() == name.toLowerCase(),
      orElse: () =>
          throw Exception('The MeasurementCategory "$name" is not defined.'),
    );
  }

  /// Retrieves either the English or Persian name using its index.
  /// Throws an exception if the index is invalid.
  ///
  /// Example:
  /// ```dart
  /// print(MeasurementCategory.fromIndex(2)); // Output: "Area"
  /// print(MeasurementCategory.fromIndex(2, inPersian: true)); // Output: "مساحت"
  /// ```
  static String fromIndex(int index, {bool inPersian = false}) {
    if (index < 0 || index >= MeasurementCategory.values.length) {
      throw Exception('The MeasurementCategory index $index is not valid.');
    }
    final item = MeasurementCategory.values[index];
    return inPersian ? item._inPersian : item.name;
  }

  /// Returns the English name with proper capitalization.
  /// Extracts the enum value from the string and then applies [DomainStringText.toSentenceCase].
  ///
  /// Example:
  /// ```dart
  /// print(MeasurementCategory.currency.name); // Output: "Currency"
  /// ```
  String get name => toString().split('.').last.toSentenceCase();

  /// Returns the Persian name for VM display.
  ///
  /// Example:
  /// ```dart
  /// print(MeasurementCategory.custom.nameInPersian); // Output: "اختیاری"
  /// ```
  String get nameInPersian => _inPersian;
}
