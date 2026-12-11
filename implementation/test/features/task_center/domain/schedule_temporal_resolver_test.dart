import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/features/task_center/data/timezone/iana_schedule_timezones.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/services/recurrence_engine.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_temporal_resolver.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_timezone.dart';

/// Projects [date] in [calendar] with [time] as a once-only slot. The injected
/// [resolver] needs no clock, host zone or repository.
SchedulePlacement _place(
  ScheduleTemporalResolver resolver,
  CivilDate date,
  ScheduleTime time, {
  ScheduleCalendar calendar = ScheduleCalendar.gregorian,
}) {
  final rule = RecurrenceRule.once(
    calendar: calendar,
    anchor: date,
    time: time,
  );
  final slot = OriginalScheduleSlot(
    originRevision: 1,
    calendar: calendar,
    date: date,
    minuteOfDay: time.minuteOfDay,
  );
  return resolver.resolve(slot, rule);
}

/// Builds fixed timing at the nominal [minute] in the named [zone].
ScheduleTime _point(int minute, String zone) =>
    ScheduleTime.point(minute, ScheduleZoneMode.fixed, timezoneId: zone);

/// Builds a New York range with wall minutes [from] and [until]. Set
/// [overnight] to place the end on the following civil day.
ScheduleTime _range(int from, int until, {bool overnight = false}) =>
    ScheduleTime.range(
      minuteOfDay: from,
      endMinute: until,
      endsNextDay: overnight,
      zoneMode: ScheduleZoneMode.fixed,
      timezoneId: 'America/New_York',
    );

/// Exercises the bundled rules with fixed civil/UTC vectors from IANA region
/// rules, plus known Nowruz and calendar bounds. No platform, clock, files
/// or network supply the timezone context for these tests.
void main() {
  final timezones = IanaScheduleTimezones();
  final resolver = ScheduleTemporalResolver(
    timezones: timezones,
    deviceTimezoneId: null,
  );

  test('ordinary wall time and exact named aliases produce UTC', () {
    // New York uses EST (UTC−05:00) in January. Keep the requested alias as
    // the zone snapshot; neither the alias nor the canonical name needs a device.
    final date = CivilDate(2024, 1, 15);
    for (final name in ['America/New_York', 'US/Eastern']) {
      final result = _place(resolver, date, _point(9 * 60 + 15, name));
      expect(result.startsAt, DateTime.utc(2024, 1, 15, 14, 15));
      expect(result.startsAt!.isUtc, isTrue);
      expect(result.resolvedTimezone, name);
      expect(result.endsAt, isNull);
    }
  });

  test('Jalali Nowruz and its Gregorian equivalent resolve identically', () {
    // 1403-01-01 began on 2024-03-20; Iran was on UTC+03:30 year-round.
    final jalali = CivilDate(1403, 1, 1);
    final gregorian = CivilDate(2024, 3, 20);
    final timing = _point(8 * 60, 'Asia/Tehran');
    final a = _place(
      resolver,
      jalali,
      timing,
      calendar: ScheduleCalendar.jalali,
    );
    final b = _place(resolver, gregorian, timing);
    expect(a, b);
    expect(a.startsAt, DateTime.utc(2024, 3, 20, 4, 30));
  });

  test('floating dates need no zone or fabricated midnight', () {
    // Apia skipped this Gregorian date, but a floating day is not an Apia
    // wall time. It exists as the same civil sort key regardless of context.
    final date = CivilDate(2011, 12, 30);
    final placement = _place(resolver, date, const ScheduleTime.date());
    expect(placement.civilDay, 15338);
    expect(placement.startsAt, isNull);
    expect(placement.endsAt, isNull);
    expect(placement.resolvedTimezone, isNull);
  });

  test(
    'follow-device uses only the injected snapshot and preserves identity',
    () {
      final date = CivilDate(2024, 6, 15);
      final rule = RecurrenceRule.once(
        calendar: ScheduleCalendar.gregorian,
        anchor: date,
        time: ScheduleTime.point(9 * 60, ScheduleZoneMode.device),
      );
      final day = date.dayNumber(rule.calendar);
      final slot = RecurrenceEngine.generate(
        rule: rule,
        originRevision: 9,
        fromDay: day,
        untilDay: day + 1,
      ).slots.single;
      final newYork = ScheduleTemporalResolver(
        timezones: timezones,
        deviceTimezoneId: 'America/New_York',
      );
      final kathmandu = ScheduleTemporalResolver(
        timezones: timezones,
        deviceTimezoneId: 'Asia/Kathmandu',
      );
      final here = newYork.resolve(slot, rule);
      final away = kathmandu.resolve(slot, rule);
      expect(here.startsAt, DateTime.utc(2024, 6, 15, 13));
      expect(away.startsAt, DateTime.utc(2024, 6, 15, 3, 15));
      expect(away.resolvedTimezone, 'Asia/Kathmandu');
      expect(newYork.resolve(slot, rule), here);
      expect(kathmandu.resolve(slot, rule), away);

      // Reprojection replaces only placement; the caller owns the opaque ID
      // and may reuse it with the unchanged original slot and its stable key.
      final occurrence = ScheduleOccurrence(
        id: 'existing-id',
        scheduleId: 'schedule',
        scheduleRevision: 10,
        original: slot,
        placement: away,
      );
      expect(occurrence.id, 'existing-id');
      expect(occurrence.original, same(slot));
      expect(occurrence.nominalKey, 'v1:9:gregorian:2024-06-15/0540');
      expect(_place(kathmandu, date, _point(9 * 60, 'America/New_York')), here);
    },
  );

  test(
    'spring gap keeps each slot position, even when placements coincide',
    () {
      // US rules skip 02:00−02:59 on 2024-03-10. An hourly wall sequence has
      // distinct 02:30 and 03:30 originals that both land at 07:30 UTC.
      final rule = RecurrenceRule(
        calendar: ScheduleCalendar.gregorian,
        frequency: RecurrenceFrequency.interval,
        interval: 1,
        intervalUnit: RecurrenceStepUnit.hours,
        anchor: CivilDate(2024, 3, 10),
        time: _point(150, 'America/New_York'),
        invalidDatePolicy: InvalidDatePolicy.skip,
        occurrenceLimit: 2,
      );
      final day = rule.anchor.dayNumber(rule.calendar);
      final slots = RecurrenceEngine.generate(
        rule: rule,
        originRevision: 3,
        fromDay: day,
        untilDay: day + 1,
      ).slots;
      expect(slots.map((slot) => slot.minuteOfDay), [150, 210]);
      expect(slots.map((slot) => slot.key).toSet().length, 2);
      for (final slot in slots) {
        expect(
          resolver.resolve(slot, rule).startsAt,
          DateTime.utc(2024, 3, 10, 7, 30),
        );
      }
    },
  );

  test('autumn overlap chooses the earlier instant', () {
    // 01:30 occurs under both EDT and EST. The EDT instant is one hour earlier.
    final placement = _place(
      resolver,
      CivilDate(2024, 11, 3),
      _point(90, 'America/New_York'),
    );
    expect(placement.startsAt, DateTime.utc(2024, 11, 3, 5, 30));
  });

  test(
    'Lord Howe shifts a half-hour gap and picks the earlier half-hour overlap',
    () {
      // 02:10 → 02:40 local in October (+11); 01:45 in April first uses +11.
      const zone = 'Australia/Lord_Howe';
      final gap = _place(resolver, CivilDate(2024, 10, 6), _point(130, zone));
      final fold = _place(resolver, CivilDate(2024, 4, 7), _point(105, zone));
      expect(gap.startsAt, DateTime.utc(2024, 10, 5, 15, 40));
      expect(fold.startsAt, DateTime.utc(2024, 4, 6, 14, 45));
    },
  );

  test('historical offsets retain second precision where bundled', () {
    // Paris Mean Time was UTC+00:09:21 before standardization in 1911.
    final date = CivilDate(1900, 1, 1);
    final placement = _place(resolver, date, _point(0, 'Europe/Paris'));
    expect(placement.startsAt, DateTime.utc(1899, 12, 31, 23, 50, 39));
    expect(placement.civilDay, date.dayNumber(ScheduleCalendar.gregorian));
  });

  test(
    'Apia dateline gap moves by a full day, including effective civil day',
    () {
      // 2011-12-30 12:45 did not exist; +24h yields 2011-12-31 12:45 (+14).
      final placement = _place(
        resolver,
        CivilDate(2011, 12, 30),
        _point(12 * 60 + 45, 'Pacific/Apia'),
      );
      expect(placement.startsAt, DateTime.utc(2011, 12, 30, 22, 45));
      expect(placement.civilDay, 15339);
    },
  );

  test('explicit next-day end is used even when the end minute is later', () {
    // 21:00 → 23:00 the following day is a 26-hour wall range, not two hours.
    final result = _place(
      resolver,
      CivilDate(2024, 1, 15),
      _range(21 * 60, 23 * 60, overnight: true),
    );
    expect(result.startsAt, DateTime.utc(2024, 1, 16, 2));
    expect(result.endsAt, DateTime.utc(2024, 1, 17, 4));
  });

  test('an overnight range crossing spring DST loses one elapsed hour', () {
    // 23:30 EST → 03:30 EDT crosses both midnight and the 02:00 gap.
    final result = _place(
      resolver,
      CivilDate(2024, 3, 9),
      _range(23 * 60 + 30, 3 * 60 + 30, overnight: true),
    );
    expect(result.startsAt, DateTime.utc(2024, 3, 10, 4, 30));
    expect(result.endsAt, DateTime.utc(2024, 3, 10, 7, 30));
  });

  test('an overnight range resolves its skipped end day independently', () {
    // Apia's 29 December 23:30 (−10) to the nominal 30 December 00:30
    // resolves to 31 December 00:30 (+14), one real hour after the start.
    final timing = ScheduleTime.range(
      minuteOfDay: 23 * 60 + 30,
      endMinute: 30,
      endsNextDay: true,
      zoneMode: ScheduleZoneMode.fixed,
      timezoneId: 'Pacific/Apia',
    );
    final result = _place(resolver, CivilDate(2011, 12, 29), timing);
    expect(result.startsAt, DateTime.utc(2011, 12, 30, 9, 30));
    expect(result.endsAt, DateTime.utc(2011, 12, 30, 10, 30));
  });

  test('each endpoint independently uses its own gap or overlap rule', () {
    final spring = CivilDate(2024, 3, 10);
    // Adjust only the endpoint in the gap; the other retains its wall time.
    final gapAtStart = _place(resolver, spring, _range(135, 240));
    expect(gapAtStart.startsAt, DateTime.utc(2024, 3, 10, 7, 15));
    expect(gapAtStart.endsAt, DateTime.utc(2024, 3, 10, 8));
    final gapAtEnd = _place(resolver, spring, _range(105, 135));
    expect(gapAtEnd.startsAt, DateTime.utc(2024, 3, 10, 6, 45));
    expect(gapAtEnd.endsAt, DateTime.utc(2024, 3, 10, 7, 15));

    // In autumn, 01:45 uses EDT but the unambiguous end, 02:15, uses EST.
    final overlap = _place(resolver, CivilDate(2024, 11, 3), _range(105, 135));
    expect(overlap.startsAt, DateTime.utc(2024, 11, 3, 5, 45));
    expect(overlap.endsAt, DateTime.utc(2024, 11, 3, 7, 15));
  });

  test('rejects both collapsed and reversed resolved ranges', () {
    // 02:30 projects to 03:30. An end at 03:30 collapses; 03:00 reverses.
    for (final end in [210, 180]) {
      expect(
        () => _place(resolver, CivilDate(2024, 3, 10), _range(150, end)),
        throwsArgumentError,
      );
    }
  });

  test(
    'rejects unknown fixed, missing device, and unsupported device identities',
    () {
      final date = CivilDate(2024, 1, 1);
      final deviceTime = ScheduleTime.point(0, ScheduleZoneMode.device);
      expect(
        () => _place(resolver, date, _point(0, 'Region/Missing')),
        throwsA(
          isA<ScheduleTimezoneException>().having(
            (error) => error.zoneId,
            'zoneId',
            'Region/Missing',
          ),
        ),
      );
      expect(
        () => _place(resolver, date, deviceTime),
        throwsA(
          isA<ScheduleTimezoneException>().having(
            (error) => error.zoneId,
            'zoneId',
            isNull,
          ),
        ),
      );
      for (final id in ['Eastern Standard Time', 'Region/Missing', '+05:30']) {
        final unsupported = ScheduleTemporalResolver(
          timezones: timezones,
          deviceTimezoneId: id,
        );
        expect(
          () => _place(unsupported, date, deviceTime),
          throwsA(
            isA<ScheduleTimezoneException>().having(
              (error) => error.zoneId,
              'zoneId',
              id,
            ),
          ),
        );
      }
    },
  );

  test(
    'clamped recurrence projects the last real date without changing its key',
    () {
      final rule = RecurrenceRule(
        calendar: ScheduleCalendar.gregorian,
        frequency: RecurrenceFrequency.monthly,
        interval: 1,
        anchor: CivilDate(2024, 1, 31),
        time: _point(60, 'UTC'),
        invalidDatePolicy: InvalidDatePolicy.clamp,
      );
      final slot = RecurrenceEngine.generate(
        rule: rule,
        originRevision: 1,
        fromDay: 19754, // 2024-02-01.
        untilDay: 19783, // 2024-03-01.
      ).slots.single;
      expect(
        resolver.resolve(slot, rule).startsAt,
        DateTime.utc(2024, 2, 29, 1),
      );
      expect(slot.key, 'v1:1:gregorian:2024-02-31/0060');
    },
  );

  test('calendar boundaries are separate from named transition coverage', () {
    final min = CivilDate(1, 1, 1);
    final max = CivilDate(9999, 12, 31);
    expect(_place(resolver, min, _point(0, 'UTC')).startsAt, DateTime.utc(1));
    expect(
      _place(resolver, max, _point(1439, 'Etc/UTC')).startsAt,
      DateTime.utc(9999, 12, 31, 23, 59),
    );
    expect(
      () => _place(resolver, CivilDate(10000, 1, 1), const ScheduleTime.date()),
      throwsArgumentError,
    );
    expect(
      () => _place(resolver, max, _range(23 * 60, 60, overnight: true)),
      throwsArgumentError,
    );

    const jalali = ScheduleCalendar.jalali;
    final lastJalali = CivilDate(3176, 12, jalali.daysInMonth(3176, 12));
    expect(
      _place(
        resolver,
        lastJalali,
        const ScheduleTime.date(),
        calendar: jalali,
      ).civilDay,
      jalali.lastDayNumber,
    );
    expect(
      () => _place(
        resolver,
        CivilDate(3177, 1, 1),
        const ScheduleTime.date(),
        calendar: jalali,
      ),
      throwsArgumentError,
    );

    // The historical cutoff is now a seamless data join. The new exclusive
    // horizon must still reject unsupported UTC placement instead of freezing.
    final seamDay = CivilDate(2037, 12, 31);
    expect(
      _place(
        resolver,
        seamDay,
        _point(18 * 60 + 59, 'America/New_York'),
      ).startsAt,
      DateTime.utc(2037, 12, 31, 23, 59),
    );
    expect(
      _place(resolver, seamDay, _point(19 * 60, 'America/New_York')).startsAt,
      DateTime.utc(2038),
    );
    expect(
      () => _place(
        resolver,
        CivilDate(2499, 12, 31),
        _point(19 * 60, 'America/New_York'),
      ),
      throwsA(isA<ScheduleTimezoneException>()),
    );
  });
}
