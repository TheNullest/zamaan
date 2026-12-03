// Typed measurement units vocabulary/labels. Declaring a value does not execute a workflow
// or establish ordinal persistence.
//
import 'package:zamaan/shared/domain/enums/measurement_unit.dart';

/// Legacy named accessors for built-in measurement enums. Production TaskGoal quantities use
/// independent named-unit identities and fixed precision.
class MeasurementUnits {
  // -------------------
  // Mass Category
  // -------------------
  /// Legacy mass unit accessors; no numeric conversion is executed.
  static final mass = _MassUnits();

  // -------------------
  // Length Category
  // -------------------
  /// Legacy length unit accessors; no numeric conversion is executed.
  static final length = _LengthUnits();

  // -------------------
  // Area Category
  // -------------------
  /// Legacy area unit accessors; no numeric conversion is executed.
  static final area = _AreaUnits();

  // -------------------
  // Volume Category
  // -------------------
  /// Legacy volume unit accessors; no numeric conversion is executed.
  static final volume = _VolumeUnits();

  // -------------------
  // Time Category
  // -------------------
  /// Legacy time unit accessors; no numeric conversion is executed.
  static final time = _TimeUnits();

  // -------------------
  // Currency Category
  // -------------------
  /// Legacy currency unit accessors; no numeric conversion is executed.
  static final currency = _CurrencyUnits();

  // -------------------
  // Count Category
  // -------------------
  /// Built-in count-unit accessors; no numeric conversion is executed.
  static final count = _CountUnits();

  // -------------------
  // Custom Category
  // -------------------
  /// Legacy custom unit accessors; no numeric conversion is executed.
  static final custom = _CustomUnits();
}

/// Represents mass units.
class _MassUnits {
  /// Alias for the built-in ton measurement enum; not a conversion factor.
  final MeasurementUnit ton = MeasurementUnit.ton;

  /// Alias for the built-in kilogram measurement enum; not a conversion factor.
  final MeasurementUnit kilogram = MeasurementUnit.kilogram;

  /// Alias for the built-in gram measurement enum; not a conversion factor.
  final MeasurementUnit gram = MeasurementUnit.gram;

  /// Alias for the built-in milligram measurement enum; not a conversion factor.
  final MeasurementUnit milligram = MeasurementUnit.milligram;

  /// Alias for the built-in microgram measurement enum; not a conversion factor.
  final MeasurementUnit microgram = MeasurementUnit.microgram;

  /// Alias for the built-in ounce measurement enum; not a conversion factor.
  final MeasurementUnit ounce = MeasurementUnit.ounce;
}

/// Represents length units.
class _LengthUnits {
  /// Alias for the built-in kilometer measurement enum; not a conversion factor.
  final MeasurementUnit kilometer = MeasurementUnit.kilometer;

  /// Alias for the built-in mile measurement enum; not a conversion factor.
  final MeasurementUnit mile = MeasurementUnit.mile;

  /// Alias for the built-in meter measurement enum; not a conversion factor.
  final MeasurementUnit meter = MeasurementUnit.meter;

  /// Alias for the built-in centimeter measurement enum; not a conversion factor.
  final MeasurementUnit centimeter = MeasurementUnit.centimeter;

  /// Alias for the built-in millimeter measurement enum; not a conversion factor.
  final MeasurementUnit millimeter = MeasurementUnit.millimeter;

  /// Alias for the built-in yard measurement enum; not a conversion factor.
  final MeasurementUnit yard = MeasurementUnit.yard;

  /// Alias for the built-in foot measurement enum; not a conversion factor.
  final MeasurementUnit foot = MeasurementUnit.foot;

  /// Alias for the built-in inch measurement enum; not a conversion factor.
  final MeasurementUnit inch = MeasurementUnit.inch;
}

/// Represents area units.
class _AreaUnits {
  /// Alias for the built-in hectare measurement enum; not a conversion factor.
  final MeasurementUnit hectare = MeasurementUnit.hectare;

  /// Alias for the built-in square meter measurement enum; not a conversion factor.
  final MeasurementUnit squareMeter = MeasurementUnit.squareMeter;

  /// Alias for the built-in square centimeter measurement enum; not a conversion factor.
  final MeasurementUnit squareCentimeter = MeasurementUnit.squareCentimeter;
}

/// Represents volume units.
class _VolumeUnits {
  /// Alias for the built-in cubic meter measurement enum; not a conversion factor.
  final MeasurementUnit cubicMeter = MeasurementUnit.cubicMeter;

  /// Alias for the built-in kiloliter measurement enum; not a conversion factor.
  final MeasurementUnit kiloliter = MeasurementUnit.kiloliter;

  /// Alias for the built-in liter measurement enum; not a conversion factor.
  final MeasurementUnit liter = MeasurementUnit.liter;

  /// Alias for the built-in milliliter measurement enum; not a conversion factor.
  final MeasurementUnit milliliter = MeasurementUnit.milliliter;
}

/// Represents time units.
class _TimeUnits {
  /// Local hour; bounds are asserted from zero through 23.
  final MeasurementUnit hour = MeasurementUnit.hour;

  /// Local minute; bounds are asserted from zero through 59.
  final MeasurementUnit minute = MeasurementUnit.minute;

  /// Alias for the built-in second measurement enum; not a conversion factor.
  final MeasurementUnit second = MeasurementUnit.second;

  /// Alias for the built-in millisecond measurement enum; not a conversion factor.
  final MeasurementUnit millisecond = MeasurementUnit.millisecond;
}

/// Represents currency units.
class _CurrencyUnits {
  /// Alias for the built-in toman measurement enum; not a conversion factor.
  final Type toman = MeasurementUnit;

  /// Alias for the built-in rial measurement enum; not a conversion factor.
  final MeasurementUnit rial = MeasurementUnit.rial;

  /// Alias for the built-in dollar measurement enum; not a conversion factor.
  final MeasurementUnit dollar = MeasurementUnit.dollar;

  /// Alias for the built-in euro measurement enum; not a conversion factor.
  final MeasurementUnit euro = MeasurementUnit.euro;
}

/// Represents count units.
class _CountUnits {
  /// Alias for the built-in book measurement enum; not a conversion factor.
  final MeasurementUnit book = MeasurementUnit.book;

  /// Alias for the built-in collection measurement enum; not a conversion factor.
  final MeasurementUnit collection = MeasurementUnit.collection;

  /// Alias for the built-in page measurement enum; not a conversion factor.
  final MeasurementUnit page = MeasurementUnit.page;

  /// Alias for the built-in item measurement enum; not a conversion factor.
  final MeasurementUnit item = MeasurementUnit.item;

  /// Alias for the built-in number measurement enum; not a conversion factor.
  final MeasurementUnit number = MeasurementUnit.number;
}

/// Represents custom units.
class _CustomUnits {
  /// Alias for the built-in custom measurement enum; not a conversion factor.
  final MeasurementUnit custom = MeasurementUnit.custom;
}
