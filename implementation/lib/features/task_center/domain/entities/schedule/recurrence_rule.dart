import 'package:equatable/equatable.dart';

enum ScheduleCalendar { gregorian, jalali }

enum RecurrenceFrequency { daily, weekly, monthly, yearly, interval }

enum ScheduleZoneMode { fixed, device }

enum InvalidDatePolicy { skip, clamp }

enum RecurrenceStepUnit { minutes, hours, days, weeks, months, years }

/// A nominal calendar anchor. Invalid month days are resolved by the rule policy.
final class CivilDate extends Equatable {
  CivilDate(this.year, this.month, this.day) {
    if (year < 1 || month < 1 || month > 12 || day < 1 || day > 31) {
      throw ArgumentError('Invalid civil date.');
    }
  }
  final int year, month, day;
  @override
  List<Object?> get props => [year, month, day];
}

final class RecurrenceRule extends Equatable {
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
  final ScheduleCalendar calendar;
  final RecurrenceFrequency frequency;
  final int interval, minuteOfDay;
  final CivilDate anchor;
  final ScheduleZoneMode zoneMode;
  final InvalidDatePolicy invalidDatePolicy;
  final String? timezoneId;
  final Set<int> weekdays;
  final int? occurrenceLimit;
  final RecurrenceStepUnit? intervalUnit;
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
