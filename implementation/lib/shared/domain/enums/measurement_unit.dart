import 'package:zamaan/core/utils/domain_text.dart';
import 'package:zamaan/shared/domain/enums/measurement_category.dart';

/// Represents various measurement units with Persian translations.
/// Sorted from **largest to smallest** within each category.
/// Each unit is linked to its category and optional "above" / "below" units.
///
/// Example Usage:
/// ```dart
/// var unit = MeasurementUnit.page;
/// print(unit.name);         // Output: "Page"
/// print(unit.nameInPersian);  // Output: "صفحه"
/// print(unit.nextSmaller?.name); // Output: "Item"
/// ```

enum MeasurementUnit {
  // -------------------
  // Mass Category (Largest to Smallest)
  // -------------------

  ton('تن', MeasurementCategory.mass),

  kilogram('کیلوگرم', MeasurementCategory.mass),

  gram('گرم', MeasurementCategory.mass),

  milligram('میلی‌گرم', MeasurementCategory.mass),

  microgram('میکروگرم', MeasurementCategory.mass),

  ounce('اونس', MeasurementCategory.mass), // Common imperial weight unit.

  // -------------------
  // Length Category (Largest to Smallest)
  // -------------------

  kilometer('کیلومتر', MeasurementCategory.length),

  mile('مایل', MeasurementCategory.length),

  meter('متر', MeasurementCategory.length),

  centimeter('سانتی‌متر', MeasurementCategory.length),

  millimeter('میلی‌متر', MeasurementCategory.length),

  yard('یارد', MeasurementCategory.length),

  foot('فوت', MeasurementCategory.length),

  inch('اینچ', MeasurementCategory.length),

  // -------------------
  // Area Category (Largest to Smallest)
  // -------------------

  hectare('هکتار', MeasurementCategory.area),

  squareMeter('متر مربع', MeasurementCategory.area),

  squareCentimeter('سانتی‌متر مربع', MeasurementCategory.area),

  // -------------------
  // Volume Category (Largest to Smallest)
  // -------------------

  cubicMeter(
    'متر مکعب',
    MeasurementCategory.volume,
  ), // Newly added for volume measurement.

  kiloliter('کیلو لیتر', MeasurementCategory.volume),

  liter('لیتر', MeasurementCategory.volume),

  milliliter('میلی‌لیتر', MeasurementCategory.volume),

  // -------------------
  // Time Category (Largest to Smallest)
  // -------------------

  hour('ساعت', MeasurementCategory.time),

  minute('دقیقه', MeasurementCategory.time),

  second('ثانیه', MeasurementCategory.time),

  millisecond('میلی‌ثانیه', MeasurementCategory.time),

  // -------------------
  // Currency Category (Largest to Smallest)
  // -------------------

  toman('تومان', MeasurementCategory.currency), // Added Persian currency.

  rial('ریال', MeasurementCategory.currency), // Added Persian currency.

  dollar('دلار', MeasurementCategory.currency),

  euro('یورو', MeasurementCategory.currency),

  // -------------------
  // Count Category (Largest to Smallest)
  // -------------------

  book('کتاب', MeasurementCategory.count),

  collection('مجموعه', MeasurementCategory.count),

  page('صفحه', MeasurementCategory.count),

  item('مورد', MeasurementCategory.count),

  number('عدد', MeasurementCategory.count),

  // -------------------
  // Custom Category
  // -------------------

  custom('اختیاری', MeasurementCategory.custom);

  /// Persian equivalent used for VM display.
  const MeasurementUnit(this._inPersian, this.category);
  final String _inPersian;
  final MeasurementCategory category;

  /// Maps measurement units to their "above" and "below" counterparts dynamically.
  static final Map<MeasurementUnit, Map<String, MeasurementUnit?>> _relations =
      {
        ton: {'above': null, 'below': kilogram},
        kilogram: {'above': ton, 'below': gram},
        gram: {'above': kilogram, 'below': milligram},
        milligram: {'above': gram, 'below': microgram},
        microgram: {'above': milligram, 'below': null},
        ounce: {'above': null, 'below': null},
        kilometer: {'above': null, 'below': meter},
        mile: {'above': null, 'below': yard},
        meter: {'above': kilometer, 'below': centimeter},
        centimeter: {'above': meter, 'below': millimeter},
        millimeter: {'above': centimeter, 'below': null},
        yard: {'above': mile, 'below': foot},
        foot: {'above': yard, 'below': inch},
        inch: {'above': foot, 'below': null},
        hectare: {'above': null, 'below': squareMeter},
        squareMeter: {'above': hectare, 'below': squareCentimeter},
        squareCentimeter: {'above': squareMeter, 'below': null},
        cubicMeter: {'above': null, 'below': liter},
        kiloliter: {'above': cubicMeter, 'below': liter},
        liter: {'above': kiloliter, 'below': milliliter},
        milliliter: {'above': liter, 'below': null},
        hour: {'above': null, 'below': minute},
        minute: {'above': hour, 'below': second},
        second: {'above': minute, 'below': millisecond},
        millisecond: {'above': second, 'below': null},
        toman: {'above': null, 'below': rial},
        rial: {'above': toman, 'below': null},
        dollar: {'above': null, 'below': null},
        euro: {'above': null, 'below': null},
        book: {'above': collection, 'below': page},
        collection: {'above': null, 'below': book},
        page: {'above': book, 'below': item},
        item: {'above': page, 'below': number},
        number: {'above': item, 'below': null},
        custom: {'above': null, 'below': null},
      };

  /// Returns the next larger measurement unit, if applicable.
  MeasurementUnit? get nextLarger => _relations[this]?['above'];

  /// Returns the next smaller measurement unit, if applicable.
  MeasurementUnit? get nextSmaller => _relations[this]?['below'];

  /// Retrieves a [MeasurementUnit] by its English name.
  static MeasurementUnit fromName(String name) {
    return MeasurementUnit.values.firstWhere(
      (e) => e.name.toLowerCase() == name.toLowerCase(),
      orElse: () =>
          throw Exception('The CustomeMeasurementUnit "$name" is not defined.'),
    );
  }

  /// Retrieves either the English or Persian name using its index.
  static String fromIndex(int index, {bool inPersian = false}) {
    if (index < 0 || index >= MeasurementUnit.values.length) {
      throw Exception('The CustomeMeasurementUnit index $index is not valid.');
    }
    final item = MeasurementUnit.values[index];
    return inPersian ? item._inPersian : item.name;
  }

  /// Returns the English name with proper capitalization.
  String get name => toString().split('.').last.toSentenceCase();

  /// Returns the Persian name for VM display.
  String get nameInPersian => _inPersian;
}
