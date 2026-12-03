// Typed priority vocabulary/labels. Declaring a value does not execute a workflow or
// establish ordinal persistence.
//
import 'package:zamaan/core/utils/domain_text.dart';

/// Priority vocabulary with legacy English/Persian display labels.
/// Production repositories persist explicit lowercase text mappings, never ordinals.
///
/// Example Usage:
/// ```dart
/// print(Priority.optional.name);         // Output: "Optional"
/// print(Priority.optional.nameInPersian);  // Output: "دلخواه"
/// print(Priority.fromName("low"));         // Output: Priority.low
/// print(Priority.fromIndex(3, inPersian: true)); // Output: "بالا"
/// ```

enum Priority {
  /// Optional variant of is.
  optional('دلخواه'),

  /// Low variant of is.
  low('پایین'),

  /// Medium variant of is.
  medium('میانی'),

  /// High variant of is.
  high('بالا'),

  /// Critical variant of is.
  critical('بحرانی');

  /// Constructs a [Priority] with its Persian translation.
  const Priority(this._inPersian);

  /// The Persian representation used for VM display.
  final String _inPersian;

  /// Retrieves a [Priority] by its English name.
  /// Comparison is case-insensitive.
  ///
  /// Example:
  /// ```dart
  /// print(Priority.fromName("medium")); // Output: Priority.medium
  /// ```
  static Priority fromName(String name) {
    return Priority.values.firstWhere(
      (e) => e.name.toLowerCase() == name.toLowerCase(),
      orElse: () => throw Exception('The Priority "$name" is not defined.'),
    );
  }

  /// Retrieves either the English or Persian name using its index.
  /// Throws an exception if the index is invalid.
  ///
  /// Example:
  /// ```dart
  /// print(Priority.fromIndex(2)); // Output: "Medium"
  /// print(Priority.fromIndex(2, inPersian: true)); // Output: "میانی"
  /// ```
  static String fromIndex(int index, {bool inPersian = false}) {
    if (index < 0 || index >= Priority.values.length) {
      throw Exception('The Priority index $index is not valid.');
    }
    final item = Priority.values[index];
    return inPersian ? item._inPersian : item.name;
  }

  /// Returns the English name with proper capitalization.
  /// It extracts the enum value from the string and then applies [DomainStringText.toSentenceCase].
  ///
  /// Example:
  /// ```dart
  /// print(Priority.high.name); // Output: "High"
  /// ```
  String get name => toString().split('.').last.toSentenceCase();

  /// Returns the Persian name for VM display.
  ///
  /// Example:
  /// ```dart
  /// print(Priority.critical.nameInPersian); // Output: "بحرانی"
  /// ```
  String get nameInPersian => _inPersian;
}
