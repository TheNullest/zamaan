// Validated nominal calendar/zone/rule inputs; recurrence expansion and DST projection are
// not implemented here.
//
import 'package:equatable/equatable.dart';

/// Calendar interpreting nominal rule anchors; display locale and execution timestamps remain
/// separate.
enum ScheduleCalendar {
  /// Nominal dates use the Gregorian calendar.
  gregorian,

  /// Nominal dates use the Jalali calendar; expansion is separate.
  jalali,
}

/// Stored recurrence family; choosing a case does not expand occurrences.
enum RecurrenceFrequency {
  /// Daily variant of RecurrenceFrequency.
  daily,

  /// Weekly variant of RecurrenceFrequency.
  weekly,

  /// Monthly variant of RecurrenceFrequency.
  monthly,

  /// Yearly variant of RecurrenceFrequency.
  yearly,

  /// Interval variant of RecurrenceFrequency.
  interval,
}

/// Named-zone versus follow-device interpretation of nominal wall time.
enum ScheduleZoneMode {
  /// Wall time resolves against a named timezone.
  fixed,

  /// Wall time follows the device timezone.
  device,
}

/// Explicit SKIP/CLAMP choice for invalid nominal month days; no default policy is inferred.
enum InvalidDatePolicy {
  /// Omit an invalid nominal date.
  skip,

  /// Resolve an invalid month day to a valid boundary.
  clamp,
}

/// Explicit step unit for interval recurrence, distinct from display calendar choice.
enum RecurrenceStepUnit {
  /// Minutes variant of RecurrenceStepUnit.
  minutes,

  /// Hours variant of RecurrenceStepUnit.
  hours,

  /// Days variant of RecurrenceStepUnit.
  days,

  /// Weeks variant of RecurrenceStepUnit.
  weeks,

  /// Months variant of RecurrenceStepUnit.
  months,

  /// Years variant of RecurrenceStepUnit.
  years,
}

/// A nominal calendar anchor. Invalid month days are resolved by the rule policy.
final class CivilDate extends Equatable {
  /// Constructs CivilDate from supplied fields, rejecting the invariant violations below
  /// with ArgumentError before the value is used.
  ///
  /// [year]: Nominal calendar year, interpreted by the owning rule.
  /// [month]: Nominal month from one through twelve.
  /// [day]: Nominal month day; actual invalid dates need the rule policy.
  CivilDate(this.year, this.month, this.day) {
    if (year < 1 || month < 1 || month > 12 || day < 1 || day > 31) {
      throw ArgumentError('Invalid civil date.');
    }
  }

  /// [year]: Nominal calendar year, interpreted by the owning rule.
  /// [month]: Nominal month from one through twelve.
  /// [day]: Nominal month day; actual invalid dates need the rule policy.
  final int year, month, day;

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [year, month, day];
}

/// Validated nominal recurrence intent. Enforces positive steps/counts, wall-time/weekday
/// bounds and consistent zone/interval fields. Does not validate IANA zone existence or
/// expand a series.
final class RecurrenceRule extends Equatable {
  /// Constructs RecurrenceRule from supplied fields, rejecting the invariant violations
  /// below with ArgumentError before the value is used.
  ///
  /// [calendar]: Calendar interpreting nominal rule dates, independent of display locale.
  /// [frequency]: Recurrence family; expansion is a separate workflow.
  /// [anchor]: Nominal civil starting date, not a resolved UTC instant.
  /// [minuteOfDay]: Nominal minute of day from zero through 1439, not elapsed UTC time.
  /// [zoneMode]: Fixed named-zone or follow-device wall-clock interpretation.
  /// [invalidDatePolicy]: Explicit invalid-month-day policy; no default is inferred.
  /// [timezoneId]: Named zone required by fixed mode, absent in device mode.
  /// [weekdays]: Immutable weekday selection with values one through seven.
  /// [occurrenceLimit]: Optional positive recurrence count carried as rule intent.
  /// [intervalUnit]: Explicit step unit present only for interval recurrence.
  RecurrenceRule({
    required this.calendar,
    required this.frequency,
    required this.interval,
    required this.anchor,
    required this.minuteOfDay,
    required this.zoneMode,
    required this.invalidDatePolicy,
    this.timezoneId,
    Set<int> weekdays = const {},
    this.occurrenceLimit,
    this.intervalUnit,
  }) : weekdays = Set.unmodifiable(weekdays) {
    if (interval < 1 ||
        minuteOfDay < 0 ||
        minuteOfDay > 1439 ||
        weekdays.any((d) => d < 1 || d > 7) ||
        (occurrenceLimit != null && occurrenceLimit! <= 0)) {
      throw ArgumentError('Invalid recurrence rule.');
    }
    if ((zoneMode == ScheduleZoneMode.fixed &&
            (timezoneId == null || timezoneId!.trim().isEmpty)) ||
        (zoneMode == ScheduleZoneMode.device && timezoneId != null)) {
      throw ArgumentError('Timezone does not match the selected mode.');
    }
    if ((frequency == RecurrenceFrequency.interval) != (intervalUnit != null)) {
      throw ArgumentError('Interval recurrence requires an explicit unit.');
    }
  }

  /// Calendar interpreting nominal rule dates, independent of display locale.
  final ScheduleCalendar calendar;

  /// Recurrence family; expansion is a separate workflow.
  final RecurrenceFrequency frequency;

  /// [interval]: Retained interval component of this value.
  /// [minuteOfDay]: Nominal minute of day from zero through 1439, not elapsed UTC time.
  final int interval, minuteOfDay;

  /// Nominal civil starting date, not a resolved UTC instant.
  final CivilDate anchor;

  /// Fixed named-zone or follow-device wall-clock interpretation.
  final ScheduleZoneMode zoneMode;

  /// Explicit invalid-month-day policy; no default is inferred.
  final InvalidDatePolicy invalidDatePolicy;

  /// Named zone required by fixed mode, absent in device mode.
  final String? timezoneId;

  /// Immutable weekday selection with values one through seven.
  final Set<int> weekdays;

  /// Optional positive recurrence count carried as rule intent.
  final int? occurrenceLimit;

  /// Explicit step unit present only for interval recurrence.
  final RecurrenceStepUnit? intervalUnit;

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [
    calendar,
    frequency,
    interval,
    anchor,
    minuteOfDay,
    zoneMode,
    invalidDatePolicy,
    timezoneId,
    weekdays,
    occurrenceLimit,
    intervalUnit,
  ];
}
