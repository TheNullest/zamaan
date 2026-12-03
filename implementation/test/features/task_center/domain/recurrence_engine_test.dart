import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/services/recurrence_engine.dart';

/// Builds a validated repeating rule with explicit civil grammar. A null
/// [minute] represents a floating date; timed rules retain a wall-clock minute.
RecurrenceRule _rule(
  CivilDate anchor, {
  ScheduleCalendar calendar = ScheduleCalendar.gregorian,
  RecurrenceFrequency frequency = RecurrenceFrequency.daily,
  int interval = 1,
  RecurrenceStepUnit? unit,
  InvalidDatePolicy policy = InvalidDatePolicy.skip,
  Set<int> weekdays = const {},
  int? count,
  CivilDate? end,
  int? minute,
}) => RecurrenceRule(
  calendar: calendar,
  anchor: anchor,
  frequency: frequency,
  interval: interval,
  intervalUnit: unit,
  time: minute == null
      ? const ScheduleTime.date()
      : ScheduleTime.point(minute, ScheduleZoneMode.device),
  invalidDatePolicy: policy,
  weekdays: weekdays,
  occurrenceLimit: count,
  inclusiveEndDate: end,
);

/// Collects the half-open civil window from [from] to [until] using the public
/// paging contract. A pending page must make progress even without slots.
List<OriginalScheduleSlot> _collect(
  RecurrenceRule rule,
  CivilDate from,
  CivilDate until, {
  int budget = RecurrenceEngine.maxBudget,
  int fromMinute = 0,
  int untilMinute = 0,
  void Function(RecurrencePage)? inspect,
}) {
  final slots = <OriginalScheduleSlot>[];
  RecurrenceCursor? cursor;
  var pages = 0;
  do {
    final page = RecurrenceEngine.generate(
      rule: rule,
      originRevision: 7,
      fromDay: from.dayNumber(rule.calendar),
      untilDay: until.dayNumber(rule.calendar),
      fromMinute: fromMinute,
      untilMinute: untilMinute,
      budget: budget,
      after: cursor,
    );
    // Bound the test itself so a broken cursor cannot hang the suite.
    expect(++pages, lessThan(10000));
    expect(page.examined, lessThanOrEqualTo(budget));
    if (page.next != null) expect(page.examined, greaterThan(0));
    inspect?.call(page);
    slots.addAll(page.slots);
    cursor = page.next;
  } while (cursor != null);
  return slots;
}

/// Immutable nominal identifiers, independent of civil clamping.
Iterable<String> _keys(List<OriginalScheduleSlot> slots) =>
    slots.map((slot) => slot.key);

/// Ordered original dates or minutes as compact expected-value assertions.
Iterable<String> _coordinates(List<OriginalScheduleSlot> slots) =>
    slots.map((slot) => slot.coordinate);

/// Exercises the civil arithmetic and anchored engine without a clock, device
/// timezone, repository or records. Windows and calendar vectors are fixed.
void main() {
  const gregorian = ScheduleCalendar.gregorian;
  const jalali = ScheduleCalendar.jalali;

  test(
    'Gregorian ordinals preserve the epoch, leap centuries and support limits',
    () {
      expect(CivilDate(1970, 1, 1).dayNumber(gregorian), 0);
      expect(CivilDate(1969, 12, 31).dayNumber(gregorian), -1);
      expect(gregorian.isLeapYear(1900), isFalse);
      expect(gregorian.isLeapYear(2000), isTrue);
      expect(gregorian.isLeapYear(2100), isFalse);
      expect(gregorian.daysInMonth(2000, 2), 29);
      expect(gregorian.daysInMonth(2100, 2), 28);
      // Ordinals 0 and -1 straddle the year boundary without any zones.
      expect(gregorian.dateFromDayNumber(-1), CivilDate(1969, 12, 31));
      expect(gregorian.dateFromDayNumber(0), CivilDate(1970, 1, 1));
      expect(
        gregorian.dateFromDayNumber(gregorian.firstDayNumber),
        CivilDate(1, 1, 1),
      );
      expect(
        gregorian.dateFromDayNumber(gregorian.lastDayNumber),
        CivilDate(9999, 12, 31),
      );
      expect(
        () => gregorian.dateFromDayNumber(gregorian.lastDayNumber + 1),
        throwsArgumentError,
      );
      expect(() => gregorian.daysInMonth(2025, 13), throwsArgumentError);
    },
  );

  test(
    'Jalali leap Esfand, Nowruz and month boundaries round-trip by ordinal',
    () {
      expect(jalali.isLeapYear(1399), isTrue);
      expect(jalali.isLeapYear(1400), isFalse);
      expect(jalali.isLeapYear(1403), isTrue);
      expect(jalali.daysInMonth(1403, 12), 30);
      expect(jalali.daysInMonth(1404, 12), 29);
      expect(jalali.daysInMonth(1403, 6), 31);
      expect(jalali.daysInMonth(1403, 7), 30);
      final days = [
        (CivilDate(1399, 12, 30), CivilDate(2021, 3, 20)),
        (CivilDate(1400, 1, 1), CivilDate(2021, 3, 21)),
        (CivilDate(1403, 12, 30), CivilDate(2025, 3, 20)),
        (CivilDate(1404, 1, 1), CivilDate(2025, 3, 21)),
      ];
      // Independently known cross-calendar dates verify more than self-consistency.
      for (final (j, g) in days) {
        final ordinal = g.dayNumber(gregorian);
        expect(j.dayNumber(jalali), ordinal);
        expect(jalali.dateFromDayNumber(ordinal), j);
        expect(gregorian.dateFromDayNumber(ordinal), g);
      }
      final mehr = CivilDate(1403, 7, 1).dayNumber(jalali);
      expect(jalali.dateFromDayNumber(mehr - 1), CivilDate(1403, 6, 31));
      expect(
        jalali.dateFromDayNumber(jalali.firstDayNumber),
        CivilDate(1, 1, 1),
      );
      expect(jalali.dateFromDayNumber(jalali.lastDayNumber).year, 3176);
      expect(() => jalali.isLeapYear(3177), throwsArgumentError);
    },
  );

  test('once-only rule returns one stable floating slot on its actual day', () {
    final anchor = CivilDate(2024, 2, 29);
    final rule = RecurrenceRule.once(
      calendar: gregorian,
      anchor: anchor,
      time: const ScheduleTime.date(),
    );
    final slots = _collect(
      rule,
      CivilDate(2024, 2, 28),
      CivilDate(2024, 3, 2),
      budget: 1,
    );
    expect(_keys(slots), ['v1:7:gregorian:2024-02-29/date']);
    expect(slots.single.minuteOfDay, isNull);
    expect(
      _collect(rule, CivilDate(2024, 3, 1), CivilDate(2024, 3, 2)),
      isEmpty,
    );

    // Query bounds are half-open, even for an otherwise valid once-only slot.
    expect(_collect(rule, CivilDate(2024, 2, 28), anchor), isEmpty);
  });

  test(
    'daily steps and count start at the anchor across Gregorian leap day',
    () {
      final anchor = CivilDate(2024, 2, 27);
      final rule = _rule(anchor, interval: 2, count: 3);
      expect(_coordinates(_collect(rule, anchor, CivilDate(2024, 3, 10))), [
        '2024-02-27/date',
        '2024-02-29/date',
        '2024-03-02/date',
      ]);
      expect(
        _coordinates(
          _collect(rule, CivilDate(2024, 3, 1), CivilDate(2024, 3, 10)),
        ),
        ['2024-03-02/date'],
      );
    },
  );

  for (final day in [29, 30, 31]) {
    test('January $day anchors survive February clamp and skip', () {
      final anchor = CivilDate(2023, 1, day);
      final until = CivilDate(2023, 4, 1);
      final clamped = _collect(
        _rule(
          anchor,
          frequency: RecurrenceFrequency.monthly,
          policy: InvalidDatePolicy.clamp,
        ),
        anchor,
        until,
      );
      expect(_coordinates(clamped), [
        '2023-01-$day/date',
        '2023-02-$day/date',
        '2023-03-$day/date',
      ]);
      // Effective February is the same last valid day, not the next anchor.
      expect(
        clamped[1].date.dayNumber(gregorian, clamp: true),
        CivilDate(2023, 2, 28).dayNumber(gregorian),
      );
      expect(
        _coordinates(
          _collect(
            _rule(anchor, frequency: RecurrenceFrequency.monthly),
            anchor,
            until,
          ),
        ),
        ['2023-01-$day/date', '2023-03-$day/date'],
      );
    });
  }

  test(
    'yearly SKIP respects Gregorian leap centuries and uses valid-slot count',
    () {
      final anchor = CivilDate(2096, 2, 29);
      final skip = _rule(
        anchor,
        frequency: RecurrenceFrequency.yearly,
        count: 2,
      );
      expect(
        _coordinates(_collect(skip, anchor, CivilDate(2110, 1, 1), budget: 2)),
        ['2096-02-29/date', '2104-02-29/date'],
      );
      final clamp = _rule(
        anchor,
        frequency: RecurrenceFrequency.yearly,
        policy: InvalidDatePolicy.clamp,
        count: 3,
      );
      expect(_coordinates(_collect(clamp, anchor, CivilDate(2110, 1, 1))), [
        '2096-02-29/date',
        '2097-02-29/date',
        '2098-02-29/date',
      ]);
    },
  );

  test('Jalali yearly interval and monthly clamp retain Esfand and month-day intent', () {
    final leapEsfand = CivilDate(1399, 12, 30);
    final skip = _rule(
      leapEsfand,
      calendar: jalali,
      frequency: RecurrenceFrequency.interval,
      unit: RecurrenceStepUnit.years,
      interval: 2,
      count: 2,
    );
    // 1401 Esfand 30 does not exist and does not consume one of two slots.
    expect(_coordinates(_collect(skip, leapEsfand, CivilDate(1405, 1, 1))), [
      '1399-12-30/date',
      '1403-12-30/date',
    ]);
    final anchor = CivilDate(1403, 6, 31);
    final monthly = _rule(
      anchor,
      calendar: jalali,
      frequency: RecurrenceFrequency.monthly,
      policy: InvalidDatePolicy.clamp,
    );
    final autumn = _collect(monthly, anchor, CivilDate(1403, 9, 1));
    expect(_coordinates(autumn), [
      '1403-06-31/date',
      '1403-07-31/date',
      '1403-08-31/date',
    ]);
    expect(
      jalali.dateFromDayNumber(autumn[1].date.dayNumber(jalali, clamp: true)),
      CivilDate(1403, 7, 30),
    );
    expect(
      _coordinates(
        _collect(
          _rule(CivilDate(1403, 12, 29), calendar: jalali),
          CivilDate(1403, 12, 29),
          CivilDate(1404, 1, 3),
        ),
      ),
      [
        '1403-12-29/date',
        '1403-12-30/date',
        '1404-01-01/date',
        '1404-01-02/date',
      ],
    );
  });

  test('ISO weekday selectors honor anchor weeks across Gregorian and Jalali years', () {
    final anchor = CivilDate(2024, 12, 31);
    final weekly = _rule(
      anchor,
      frequency: RecurrenceFrequency.weekly,
      interval: 2,
      weekdays: {7, 1, 3},
      count: 4,
      minute: 480,
    );
    expect(
      _coordinates(
        _collect(weekly, CivilDate(2024, 12, 30), CivilDate(2025, 2, 1)),
      ),
      [
        '2025-01-01/0480',
        '2025-01-05/0480',
        '2025-01-13/0480',
        '2025-01-15/0480',
      ],
    );
    final esfand = CivilDate(1403, 12, 29);
    final jalaliWeekly = _rule(
      esfand,
      calendar: jalali,
      frequency: RecurrenceFrequency.weekly,
      weekdays: {1, 5},
      count: 3,
    );
    expect(
      _coordinates(_collect(jalaliWeekly, esfand, CivilDate(1404, 1, 10))),
      ['1404-01-01/date', '1404-01-04/date', '1404-01-08/date'],
    );
    // If all selected days precede the anchor's weekday, the whole first
    // period is omitted, not shifted to this week's anchor or next inactive week.
    final saturday = CivilDate(2026, 1, 3);
    final mondayOnly = _rule(
      saturday,
      frequency: RecurrenceFrequency.weekly,
      weekdays: {1},
      interval: 2,
    );
    expect(
      _coordinates(_collect(mondayOnly, saturday, CivilDate(2026, 1, 15))),
      ['2026-01-12/date'],
    );
  });

  test('minute and hour intervals cross midnight nominally and respect minute bounds', () {
    final anchor = CivilDate(1969, 12, 31);
    final next = CivilDate(1970, 1, 1);
    final byMinute = _rule(
      anchor,
      frequency: RecurrenceFrequency.interval,
      unit: RecurrenceStepUnit.minutes,
      interval: 20,
      minute: 1430,
    );
    // Excludes 00:50 at the upper boundary, without treating negative wall
    // coordinates as if integer division rounded towards negative infinity.
    expect(
      _coordinates(
        _collect(
          byMinute,
          anchor,
          next,
          fromMinute: 1400,
          untilMinute: 50,
          budget: 1,
        ),
      ),
      ['1969-12-31/1430', '1970-01-01/0010', '1970-01-01/0030'],
    );

    final byHour = _rule(
      anchor,
      frequency: RecurrenceFrequency.interval,
      unit: RecurrenceStepUnit.hours,
      interval: 2,
      minute: 1380,
      end: next,
    );
    expect(
      _coordinates(
        _collect(byHour, next, CivilDate(1970, 1, 2), fromMinute: 1270),
      ),
      ['1970-01-01/1380'],
    );
  });

  test(
    'single-unit day, week and month intervals keep their original stepping',
    () {
      final anchor = CivilDate(2025, 1, 31);
      final until = CivilDate(2025, 5, 1);
      for (final (unit, dates) in [
        (
          RecurrenceStepUnit.days,
          ['2025-01-31/date', '2025-02-02/date', '2025-02-04/date'],
        ),
        (
          RecurrenceStepUnit.weeks,
          ['2025-01-31/date', '2025-02-14/date', '2025-02-28/date'],
        ),
      ]) {
        final rule = _rule(
          anchor,
          frequency: RecurrenceFrequency.interval,
          interval: 2,
          unit: unit,
          count: 3,
        );
        expect(_coordinates(_collect(rule, anchor, until)), dates);
      }
      final months = _rule(
        anchor,
        frequency: RecurrenceFrequency.interval,
        interval: 3,
        unit: RecurrenceStepUnit.months,
        policy: InvalidDatePolicy.clamp,
      );
      expect(_coordinates(_collect(months, anchor, CivilDate(2025, 8, 1))), [
        '2025-01-31/date',
        '2025-04-31/date',
        '2025-07-31/date',
      ]);
    },
  );

  test(
    'inclusive civil end admits a clamped slot without replacing its key',
    () {
      final anchor = CivilDate(2023, 1, 31);
      final end = CivilDate(2023, 2, 28);
      final rule = _rule(
        anchor,
        frequency: RecurrenceFrequency.monthly,
        minute: 1439,
        end: end,
        policy: InvalidDatePolicy.clamp,
      );
      final slots = _collect(rule, end, CivilDate(2023, 3, 2));
      expect(_keys(slots), ['v1:7:gregorian:2023-02-31/1439']);
      expect(
        _collect(rule, CivilDate(2023, 3, 1), CivilDate(2023, 4, 1)),
        isEmpty,
      );
    },
  );

  test('counted monthly SKIP advances through empty prefix pages and overlapping windows agree', () {
    final anchor = CivilDate(2024, 1, 31);
    final rule = _rule(
      anchor,
      frequency: RecurrenceFrequency.monthly,
      count: 5,
    );
    var emptyPages = 0;
    final late = _collect(
      rule,
      CivilDate(2024, 5, 1),
      CivilDate(2024, 12, 1),
      budget: 1,
      inspect: (page) {
        if (page.slots.isEmpty && page.next != null) emptyPages++;
      },
    );
    expect(emptyPages, greaterThan(1));
    expect(_coordinates(late), [
      '2024-05-31/date',
      '2024-07-31/date',
      '2024-08-31/date',
    ]);
    final whole = _collect(rule, anchor, CivilDate(2024, 12, 1));
    expect(_keys(late), _keys(whole.skip(2).toList()));
    expect(_keys(whole).toSet().length, whole.length);
    // Under an unlimited clamp, differently aligned overlapping day windows
    // compose on the effective boundary but share the same unclamped key.
    final clamp = _rule(
      anchor,
      frequency: RecurrenceFrequency.monthly,
      policy: InvalidDatePolicy.clamp,
    );
    final broad = _collect(clamp, anchor, CivilDate(2024, 5, 1), budget: 2);
    final overlap = _collect(
      clamp,
      CivilDate(2024, 2, 29),
      CivilDate(2024, 5, 1),
      budget: 1,
    );
    expect(_keys(overlap), _keys(broad.skip(1).toList()));
    expect(overlap.first.coordinate, '2024-02-31/date');
  });

  test(
    'dense distant windows seek without replay and pages never duplicate',
    () {
      final rule = _rule(
        CivilDate(1, 1, 1),
        frequency: RecurrenceFrequency.interval,
        unit: RecurrenceStepUnit.minutes,
        minute: 0,
      );
      final day = CivilDate(9000, 10, 4);
      final next = CivilDate(9000, 10, 5);
      final sizes = <int>[];
      final slots = _collect(
        rule,
        day,
        next,
        inspect: (page) => sizes.add(page.examined),
      );
      expect(sizes, [512, 512, 416]);
      expect(slots.length, 1440);
      expect(_keys(slots).toSet().length, 1440);
      expect(
        _keys(_collect(rule, day, day, fromMinute: 511, untilMinute: 514)),
        _keys(slots.sublist(511, 514)),
      );
    },
  );

  test('invalid bounds, opaque rules and reused cursors fail visibly', () {
    final anchor = CivilDate(2026, 1, 1);
    final day = anchor.dayNumber(gregorian);
    final rule = _rule(anchor);
    final page = RecurrenceEngine.generate(
      rule: rule,
      originRevision: 1,
      fromDay: day,
      untilDay: day + 3,
      budget: 1,
    );
    expect(page.next, isNotNull);
    expect(
      () => RecurrenceEngine.generate(
        rule: rule,
        originRevision: 2,
        fromDay: day,
        untilDay: day + 3,
        after: page.next,
      ),
      throwsArgumentError,
    );
    for (final budget in [0, -1, 513]) {
      expect(
        () => RecurrenceEngine.generate(
          rule: rule,
          originRevision: 1,
          fromDay: day,
          untilDay: day + 1,
          budget: budget,
        ),
        throwsArgumentError,
      );
    }
    expect(
      () => RecurrenceEngine.generate(
        rule: rule,
        originRevision: 0,
        fromDay: day,
        untilDay: day + 1,
      ),
      throwsArgumentError,
    );
    expect(
      () => RecurrenceEngine.generate(
        rule: rule,
        originRevision: 1,
        fromDay: day,
        untilDay: day,
      ),
      throwsArgumentError,
    );
    expect(
      () => RecurrenceEngine.generate(
        rule: rule,
        originRevision: 1,
        fromDay: day,
        fromMinute: 1,
        untilDay: day + 1,
      ),
      throwsArgumentError,
    );
    expect(() => _rule(anchor, interval: 0), throwsArgumentError);
    expect(
      () => _rule(
        anchor,
        frequency: RecurrenceFrequency.interval,
        unit: RecurrenceStepUnit.hours,
      ),
      throwsArgumentError,
    );
    final opaque = RecurrenceRule.fromLegacy(
      calendar: gregorian,
      frequency: RecurrenceFrequency.daily,
      interval: 1,
      anchor: anchor,
      time: const ScheduleTime.fromLegacy(0, ScheduleZoneMode.device, null),
      invalidDatePolicy: InvalidDatePolicy.skip,
      weekdays: {},
      occurrenceLimit: null,
      intervalUnit: null,
    );
    expect(
      () => _collect(opaque, anchor, CivilDate(2026, 1, 2)),
      throwsArgumentError,
    );
  });

  test('huge intervals cannot overflow into a non-progressing recurrence', () {
    final anchor = CivilDate(9999, 12, 31);
    final day = anchor.dayNumber(gregorian);
    for (final unit in RecurrenceStepUnit.values) {
      final rule = _rule(
        anchor,
        frequency: RecurrenceFrequency.interval,
        unit: unit,
        interval: 9007199254740991,
        minute: 1439,
      );
      // The final calendar day remains queryable without constructing an
      // invalid civil date for its exclusive upper bound.
      final page = RecurrenceEngine.generate(
        rule: rule,
        originRevision: 1,
        fromDay: day,
        untilDay: day + 1,
        budget: 1,
      );
      expect(_keys(page.slots), ['v1:1:gregorian:9999-12-31/1439']);
      expect(page.next, isNull);
    }
  });
}
