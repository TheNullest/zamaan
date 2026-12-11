import 'package:equatable/equatable.dart';

/// Calendar of original coordinates, independent of display locale or zone.
enum ScheduleCalendar {
  /// Gregorian dates use the proleptic Gregorian calendar.
  gregorian,

  /// Jalali dates use the Iranian civil calendar.
  jalali;

  /// Largest supported civil year. The following internal year boundary is
  /// computed only as an exclusive bound, never returned as a civil date.
  int get lastYear => this == gregorian ? 9999 : 3176;

  /// Absolute day ordinal of this calendar's first supported date.
  int get firstDayNumber => _firstDayOfYear(1);

  /// Absolute day ordinal of this calendar's last supported date.
  int get lastDayNumber => _firstDayOfYear(lastYear + 1) - 1;

  /// Human-readable calendar name used in validation failures.
  String get _calendarName => this == gregorian ? 'Gregorian' : 'Jalali';

  /// Reports whether [year] has a leap day, or throws [ArgumentError] if the
  /// year is unsupported. Jalali leap years follow the existing Nowruz model,
  /// not a fixed leap cycle or a Gregorian leap-year test.
  bool isLeapYear(int year) {
    _validateYear(year);
    return _firstDayOfYear(year + 1) - _firstDayOfYear(year) == 366;
  }

  /// Last valid month day for [year] and [month]. Throws [ArgumentError] if
  /// the year is unsupported or the month is not in 1 through 12.
  int daysInMonth(int year, int month) {
    _validateYear(year);
    if (month < 1 || month > 12) throw ArgumentError('Invalid civil month.');
    return _monthLength(year, month);
  }

  /// Converts an absolute [dayNumber] back to an actual civil date in this
  /// calendar. Throws [ArgumentError] outside its supported day range.
  CivilDate dateFromDayNumber(int dayNumber) {
    if (dayNumber < firstDayNumber || dayNumber > lastDayNumber) {
      throw ArgumentError(
        'Day number is outside the supported $_calendarName calendar.',
      );
    }
    // Locate the latest year boundary not after the ordinal. The exclusive
    // high bound always exists, including for the last supported year.
    var low = 1;
    var high = lastYear + 1;
    while (high - low > 1) {
      final mid = (low + high) ~/ 2;
      if (_firstDayOfYear(mid) <= dayNumber) {
        low = mid;
      } else {
        high = mid;
      }
    }

    // Subtract only actual month lengths, so a leap day never rolls into
    // the following month during the inverse conversion.
    var day = dayNumber - _firstDayOfYear(low) + 1;
    var month = 1;
    var length = _monthLength(low, month);
    while (day > length) {
      day -= length;
      month++;
      length = _monthLength(low, month);
    }
    return CivilDate(low, month, day);
  }

  /// Rejects unsupported public years before calculation; internal year
  /// boundary helpers can still compute the exclusive sentinel.
  void _validateYear(int year) {
    if (year < 1 || year > lastYear) {
      throw ArgumentError('Unsupported $_calendarName year.');
    }
  }

  /// First absolute day ordinal of an actual year or exclusive sentinel.
  int _firstDayOfYear(int year) =>
      this == gregorian ? _gregorianDay(year, 1, 1) : _jalaliNewYear(year);

  /// Computes month length from already validated components.
  int _monthLength(int year, int month) {
    if (this == gregorian) return DateTime.utc(year, month + 1, 0).day;
    if (month <= 6) return 31;
    if (month < 12) return 30;
    return _jalaliNewYear(year + 1) - _jalaliNewYear(year) - 336;
  }

  /// Orders actual dates across calendars. If [clamp] is enabled, an invalid
  /// month day contributes its last valid ordinal but the original coordinates
  /// remain unchanged for recurrence identity.
  int _dayNumber(CivilDate date, {required bool clamp}) {
    final last = daysInMonth(date.year, date.month);
    if (date.day > last && !clamp) {
      throw ArgumentError('Invalid $_calendarName date.');
    }
    final day = date.day > last ? last : date.day;
    if (this == gregorian) return _gregorianDay(date.year, date.month, day);
    final month = date.month;
    final beforeMonth = month <= 7 ? (month - 1) * 31 : 186 + (month - 7) * 30;
    return _jalaliNewYear(date.year) + beforeMonth + day - 1;
  }

  /// Computes an ordinal using UTC only as Gregorian arithmetic, never as the
  /// stored placement of a date-only schedule.
  static int _gregorianDay(int year, int month, int day) =>
      DateTime.utc(year, month, day).difference(DateTime.utc(1970)).inDays;

  /// Borkowski's break-year algorithm for the Gregorian March day of Nowruz.
  /// Counts Jalali leap years across completed intervals and the current
  /// interval, then subtracts the Gregorian leap count. The final break is a
  /// sentinel; it is not itself a supported Jalali year.
  static int _jalaliNewYear(int year) {
    const breaks = [
      -61,
      9,
      38,
      199,
      426,
      686,
      756,
      818,
      1111,
      1181,
      1210,
      1635,
      2060,
      2097,
      2192,
      2262,
      2324,
      2394,
      2456,
      3178,
    ];
    // Reserve the last computable New Year for Esfand length calculations.
    if (year >= breaks.last) throw ArgumentError('Unsupported Jalali year.');
    var previous = breaks.first;
    var leapJalali = -14;
    var jump = 0;
    // Count complete break-year intervals, then stop in the interval that
    // contains the requested year. A single fixed cycle does not span breaks.
    for (final boundary in breaks.skip(1)) {
      jump = boundary - previous;
      if (year < boundary) break;
      leapJalali += (jump ~/ 33) * 8 + (jump % 33) ~/ 4;
      previous = boundary;
    }
    final offset = year - previous;
    leapJalali += (offset ~/ 33) * 8 + ((offset % 33) + 3) ~/ 4;
    // Borkowski's break-edge correction handles the short partial cycle.
    if (jump % 33 == 4 && jump - offset == 4) leapJalali++;
    final gregorianYear = year + 621;
    final leapGregorian =
        gregorianYear ~/ 4 - ((gregorianYear ~/ 100 + 1) * 3) ~/ 4 - 150;
    return _gregorianDay(gregorianYear, 3, 20 + leapJalali - leapGregorian);
  }
}

/// Supported recurrence grammars. A once-only schedule has no grammar.
enum RecurrenceFrequency {
  /// Count civil days from the original anchor.
  daily,

  /// Count ISO Monday-based weeks and select explicit ISO weekdays.
  weekly,

  /// Count months from the original anchor, retaining its intended day.
  monthly,

  /// Count years from the original anchor, retaining its month and day.
  yearly,

  /// Count a positive step in one explicitly selected unit.
  interval,
}

/// How a wall time is interpreted when a projection is requested.
enum ScheduleZoneMode {
  /// Resolve using a specific named timezone.
  fixed,

  /// Use the named device zone captured for the projection batch.
  device,
}

/// Strategy for invalid dates encountered after the original anchor.
enum InvalidDatePolicy {
  /// Omit the invalid date without consuming a recurrence slot.
  skip,

  /// Place the slot on the last valid day without changing its original key.
  clamp,
}

/// One unit per interval; sub-day steps advance nominal wall time.
enum RecurrenceStepUnit {
  /// Nominal wall minutes.
  minutes,

  /// Nominal wall hours.
  hours,

  /// Civil calendar days.
  days,

  /// Civil weeks on the anchor weekday.
  weeks,

  /// Calendar months, retaining the anchor day.
  months,

  /// Calendar years, retaining the anchor month and day.
  years,
}

/// A floating day coordinate. Nominal candidates may have an invalid month day;
/// call [dayNumber] to require an actual date.
final class CivilDate extends Equatable implements Comparable<CivilDate> {
  /// Retains [year], [month] and [day] without normalizing an invalid candidate.
  /// Throws [ArgumentError] for coordinates outside basic year/month/day bounds.
  CivilDate(this.year, this.month, this.day) {
    if (year < 1 || month < 1 || month > 12 || day < 1 || day > 31) {
      throw ArgumentError('Invalid civil date.');
    }
  }

  /// Positive nominal year; supported actual years depend on the calendar.
  final int year;

  /// Nominal month, from one to twelve.
  final int month;

  /// Nominal day, from one to thirty-one.
  final int day;

  /// Sortable zero-padded coordinate for supported actual years.
  String get coordinate =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';

  /// Orders coordinates in the same calendar without normalizing invalid days.
  @override
  int compareTo(CivilDate other) {
    final byYear = year.compareTo(other.year);
    if (byYear != 0) return byYear;
    final byMonth = month.compareTo(other.month);
    return byMonth == 0 ? day.compareTo(other.day) : byMonth;
  }

  /// Returns a calendar-independent day ordinal for a real civil date.
  /// Throws [ArgumentError] for invalid dates or unsupported years (Gregorian
  /// 1?9999, Jalali 1?3176). The integer
  /// is a civil sort key, not an instant in any zone. [clamp] is for original
  /// recurrence candidates only and never modifies this coordinate.
  int dayNumber(ScheduleCalendar calendar, {bool clamp = false}) =>
      calendar._dayNumber(this, clamp: clamp);

  /// The original coordinate components, not the clamped placement.
  @override
  List<Object?> get props => [year, month, day];
}

/// Temporal intent or placement discriminator.
enum ScheduleShape {
  /// Floating civil date with neither a wall time nor a resolved instant.
  date,

  /// A single wall-clock minute.
  point,

  /// A pair of wall minutes with an explicit same-day or following-day end.
  range,

  /// Opaque pre-v4 timing; historical ends do not imply a range rule.
  legacy,
}

/// Validated wall-clock intent. Projection with offline zone rules happens
/// outside this value; only the projected range can establish DST positivity.
final class ScheduleTime extends Equatable {
  /// A floating day, with no synthetic midnight instant or zone.
  const ScheduleTime.date()
    : shape = ScheduleShape.date,
      minuteOfDay = null,
      endMinute = null,
      endsNextDay = null,
      zoneMode = null,
      timezoneId = null;

  /// A point at [minuteOfDay] in [zoneMode], with a [timezoneId] only for fixed
  /// mode. Invalid wall minutes or zone intent throw [ArgumentError].
  ScheduleTime.point(
    int this.minuteOfDay,
    ScheduleZoneMode this.zoneMode, {
    this.timezoneId,
  }) : shape = ScheduleShape.point,
       endMinute = null,
       endsNextDay = null {
    _validate();
  }

  /// A positive range from [minuteOfDay] to [endMinute]. [endsNextDay] is
  /// explicit even when the end minute is later than the start minute.
  /// Invalid minutes, zone intent or a nonpositive range throw [ArgumentError].
  ScheduleTime.range({
    required int this.minuteOfDay,
    required int this.endMinute,
    required bool this.endsNextDay,
    required ScheduleZoneMode this.zoneMode,
    this.timezoneId,
  }) : shape = ScheduleShape.range {
    _validate();
    if (endMinute! + (endsNextDay! ? 1440 : 0) <= minuteOfDay!) {
      throw ArgumentError('The wall-clock range must have positive length.');
    }
  }

  /// Restores a previously stored timed start without imposing new-write rules.
  /// Only the repository uses this for migrated definitions.
  const ScheduleTime.fromLegacy(
    this.minuteOfDay,
    this.zoneMode,
    this.timezoneId,
  ) : shape = ScheduleShape.legacy,
      endMinute = null,
      endsNextDay = null;

  /// Distinguishes floating days, timed points and timed ranges.
  final ScheduleShape shape;

  /// Start wall minute (0–1439), absent for floating days.
  final int? minuteOfDay;

  /// End wall minute (0–1439), present only for a range.
  final int? endMinute;

  /// True for a following-day end; false for a same-day end; null otherwise.
  final bool? endsNextDay;

  /// Fixed/device intent for timed values; null for a floating date.
  final ScheduleZoneMode? zoneMode;

  /// Named zone in fixed mode; existence is checked by the projection resolver.
  final String? timezoneId;

  /// Rejects invalid minutes and non-name offsets without consulting a device.
  void _validate() {
    if (minuteOfDay! < 0 ||
        minuteOfDay! > 1439 ||
        (endMinute != null && (endMinute! < 0 || endMinute! > 1439))) {
      throw ArgumentError('Wall minutes must be between 0 and 1439.');
    }
    if (zoneMode == ScheduleZoneMode.fixed
        ? !isNamedScheduleZone(timezoneId)
        : timezoneId != null) {
      throw ArgumentError('Timezone does not match the selected mode.');
    }
  }

  /// Timing intent, including the distinction between same-day and overnight.
  @override
  List<Object?> get props => [
    shape,
    minuteOfDay,
    endMinute,
    endsNextDay,
    zoneMode,
    timezoneId,
  ];
}

/// Checks zone identifier syntax, not membership in an IANA rules database.
/// Rejects raw offsets and accepts named aliases and regions such as Etc/GMT+3.
bool isNamedScheduleZone(String? value) =>
    value != null &&
    RegExp(r'^[A-Za-z][A-Za-z0-9_+-]*(/[A-Za-z0-9_+-]+)*$').hasMatch(value);

/// Immutable schedule intent. Once has no recurrence grammar or termination.
final class RecurrenceRule extends Equatable {
  /// Creates once-only intent at a real [anchor] in [calendar], with [time].
  /// An invalid civil date or legacy timing throws [ArgumentError].
  RecurrenceRule.once({
    required this.calendar,
    required this.anchor,
    required this.time,
  }) : frequency = null,
       interval = null,
       intervalUnit = null,
       weekdays = const {},
       invalidDatePolicy = null,
       occurrenceLimit = null,
       inclusiveEndDate = null {
    _validateAnchor();
  }

  /// Creates repeating intent from the original [anchor] in [calendar].
  /// [frequency], [interval] and optional [intervalUnit] select one grammar;
  /// only weekly accepts [weekdays]. [invalidDatePolicy] never changes the
  /// anchor. [occurrenceLimit] counts valid slots (including manual skips);
  /// [inclusiveEndDate] includes the entire last civil date. Omit both for
  /// unlimited recurrence. Invalid combinations throw [ArgumentError].
  RecurrenceRule({
    required this.calendar,
    required RecurrenceFrequency this.frequency,
    required int this.interval,
    required this.anchor,
    required this.time,
    required InvalidDatePolicy this.invalidDatePolicy,
    Set<int> weekdays = const {},
    this.occurrenceLimit,
    this.inclusiveEndDate,
    this.intervalUnit,
  }) : weekdays = Set.unmodifiable(weekdays) {
    _validateAnchor();
    if (interval! < 1 ||
        (frequency == RecurrenceFrequency.interval) != (intervalUnit != null) ||
        (frequency == RecurrenceFrequency.weekly) != weekdays.isNotEmpty ||
        weekdays.any((day) => day < 1 || day > 7) ||
        (occurrenceLimit != null && occurrenceLimit! < 1) ||
        (occurrenceLimit != null && inclusiveEndDate != null) ||
        (time.shape == ScheduleShape.date &&
            (intervalUnit == RecurrenceStepUnit.minutes ||
                intervalUnit == RecurrenceStepUnit.hours))) {
      throw ArgumentError('Invalid recurrence grammar or termination.');
    }
    if (inclusiveEndDate case final end?) {
      end.dayNumber(calendar);
      if (end.compareTo(anchor) < 0) {
        throw ArgumentError('The inclusive end cannot precede the anchor.');
      }
    }
  }

  /// Rehydrates old readable selectors and timing unchanged. Such a revision
  /// has no trustworthy segment, and cannot edit or expand a legacy series.
  RecurrenceRule.fromLegacy({
    required this.calendar,
    required RecurrenceFrequency this.frequency,
    required int this.interval,
    required this.anchor,
    required this.time,
    required InvalidDatePolicy this.invalidDatePolicy,
    required Set<int> weekdays,
    required this.occurrenceLimit,
    required this.intervalUnit,
  }) : weekdays = Set.unmodifiable(weekdays),
       inclusiveEndDate = null {
    if (time.shape != ScheduleShape.legacy) {
      throw ArgumentError('Legacy rules require legacy timing.');
    }
  }

  /// Calendar interpreting the original coordinates and inclusive end.
  final ScheduleCalendar calendar;

  /// Once when null, otherwise one supported recurrence family.
  final RecurrenceFrequency? frequency;

  /// Positive step from the original anchor; absent for once.
  final int? interval;

  /// Original civil anchor, never advanced by a clamp or a revision read.
  final CivilDate anchor;

  /// Floating civil date, point or range timing.
  final ScheduleTime time;

  /// Policy for invalid recurrence candidates, absent for once.
  final InvalidDatePolicy? invalidDatePolicy;

  /// Immutable ISO weekday set for weekly recurrence.
  final Set<int> weekdays;

  /// Optional count of valid slots, before applying manual exceptions.
  final int? occurrenceLimit;

  /// Optional last civil date, inclusive in [calendar].
  final CivilDate? inclusiveEndDate;

  /// Single explicit unit for interval recurrence only.
  final RecurrenceStepUnit? intervalUnit;

  /// Whether this rule advances starts in nominal wall minutes or hours.
  bool get _hasSubDayStep =>
      frequency == RecurrenceFrequency.interval &&
      (intervalUnit == RecurrenceStepUnit.minutes ||
          intervalUnit == RecurrenceStepUnit.hours);

  /// Returns the nominal range end relative to a generated start day and
  /// [startMinute]. Points, dates and legacy timing have no range end.
  ///
  /// For minute/hour intervals, translate both anchor endpoints together:
  /// preserve their wall-minute difference before independently resolving DST.
  /// A translated range can end two civil dates after its start even though
  /// the stored anchor end is only same-day or next-day. Other grammars keep
  /// the rule's explicit end. This is not an elapsed UTC duration or identity.
  /// Throws [ArgumentError] for an invalid start minute.
  ({int dayOffset, int minute})? nominalRangeEnd(int startMinute) {
    const minutesPerDay = 1440;
    if (startMinute < 0 || startMinute >= minutesPerDay) {
      throw ArgumentError.value(startMinute, 'startMinute');
    }
    if (time.shape != ScheduleShape.range) return null;
    final anchorEnd = time.endMinute! + (time.endsNextDay! ? minutesPerDay : 0);
    // Shift the endpoint by the same nominal delta as the start. Only the
    // arithmetic end coordinate may cross a second midnight; no new slot
    // or change to the original recurrence key follows from this carry.
    final end = _hasSubDayStep
        ? startMinute + anchorEnd - time.minuteOfDay!
        : anchorEnd;
    return (dayOffset: end ~/ minutesPerDay, minute: end % minutesPerDay);
  }

  /// Conservative maximum number of civil days from any generated range
  /// start day to its end day. Used to bound overlap queries without pruning
  /// long translated ranges. Does not extend recurrence termination.
  int get maximumRangeEndDayOffset =>
      nominalRangeEnd(_hasSubDayStep ? 1439 : (time.minuteOfDay ?? 0))
          ?.dayOffset ??
      0;

  /// Rejects legacy or out-of-range anchors in new definitions.
  void _validateAnchor() {
    if (time.shape == ScheduleShape.legacy) {
      throw ArgumentError('Legacy timing cannot be used for a new revision.');
    }
    anchor.dayNumber(calendar);
  }

  /// Compares the original sequence independently of its termination and zone.
  /// A different anchor, selector or wall start requires a different origin.
  bool hasSameSequence(RecurrenceRule other) =>
      calendar == other.calendar &&
      anchor == other.anchor &&
      frequency == other.frequency &&
      interval == other.interval &&
      intervalUnit == other.intervalUnit &&
      invalidDatePolicy == other.invalidDatePolicy &&
      weekdays.length == other.weekdays.length &&
      weekdays.containsAll(other.weekdays) &&
      time.minuteOfDay == other.time.minuteOfDay;

  /// Whether this rule's termination provably admits a known valid date from
  /// [oldRule] in the same sequence. A new or reduced slot count needs its rank,
  /// which the persistence layer deliberately does not calculate.
  bool admitsKnownSlot(CivilDate date, RecurrenceRule oldRule) {
    final count = occurrenceLimit;
    final oldCount = oldRule.occurrenceLimit;
    if (count != null && (oldCount == null || count < oldCount)) return false;
    final end = inclusiveEndDate;
    return end == null ||
        date.dayNumber(calendar, clamp: true) <= end.dayNumber(calendar);
  }

  /// Returns this repeating sequence with a different validated termination.
  /// Pass [count], [end], or neither for an unlimited rule; a once-only rule
  /// has no recurrence termination and rejects this operation.
  RecurrenceRule withTermination({int? count, CivilDate? end}) {
    if (frequency == null) {
      throw ArgumentError(
        'A once-only schedule has no recurrence termination.',
      );
    }
    return RecurrenceRule(
      calendar: calendar,
      frequency: frequency!,
      interval: interval!,
      anchor: anchor,
      time: time,
      invalidDatePolicy: invalidDatePolicy!,
      weekdays: weekdays,
      occurrenceLimit: count,
      inclusiveEndDate: end,
      intervalUnit: intervalUnit,
    );
  }

  /// Full persisted intent used for value equality.
  @override
  List<Object?> get props => [
    calendar,
    frequency,
    interval,
    anchor,
    time,
    invalidDatePolicy,
    weekdays,
    occurrenceLimit,
    inclusiveEndDate,
    intervalUnit,
  ];
}
