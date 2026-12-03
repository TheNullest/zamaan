// Typed repetition type vocabulary/labels. Declaring a value does not execute a workflow or
// establish ordinal persistence.
//
import 'package:zamaan/core/utils/domain_text.dart';

/// Enum representing different types of repetition for a task.
/// This enum is used for VM purposes.

enum RepetitionType {
  /// Minutely variant of is.
  minutely('دقیقه ای'),

  /// Hourly variant of is.
  hourly('ساعتی'),

  /// Daily variant of is.
  daily('روزانه'),

  /// Weekdays variant of is.
  weekdays('روزهای هفته'),

  /// Weekly variant of is.
  weekly('هفتگی'),

  /// Monthly variant of is.
  monthly('ماهانه'),

  /// Yearly variant of is.
  yearly('سالانه'),

  /// Custom variant of is.
  custom('سفارشی');

  /// Constructs a [RepetitionType] with its localized Persian string.
  const RepetitionType(this._inPersian);

  /// The Persian representation used for VM display.
  final String _inPersian;

  /// Converts a string name to a [RepetitionType] enum value.
  /// Throws an exception if the provided name is not found.
  static RepetitionType fromName(String name) =>
      RepetitionType.values.firstWhere(
        (e) => e.name.toLowerCase() == name.toLowerCase(),
        orElse: () => throw Exception(
          'The RepetitionType "$name" is not allowed and defined',
        ),
      );

  /// Retrieves either the English name (formatted using [DomainStringText.toSentenceCase])
  /// or the Persian name, based on the provided [inPersian] flag.
  static String fromIndex(int index, {bool inPersian = false}) {
    final item = RepetitionType.values.firstWhere(
      (item) => item.index == index,
      orElse: () => throw Exception(
        'The RepetitionType index $index is not allowed and defined',
      ),
    );
    return inPersian ? item._inPersian : item.name.toSentenceCase();
  }

  /// Returns the English name of the [RepetitionType] in sentence case.
  /// It extracts the enum string using [toString()] and then processes it.
  String get name => toString().split('.').last.toSentenceCase();

  /// Returns the Persian name of the [RepetitionType] for VM display.
  String get nameInPersian => _inPersian;
}
