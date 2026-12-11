import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:zamaan/features/task_center/data/timezone/iana_schedule_timezones.dart';
import 'package:zamaan/features/task_center/data/timezone/schedule_timezone_extension.g.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_temporal_resolver.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_timezone.dart';

/// UTC scalar used to verify exact inclusive/exclusive period boundaries.
int _ms(DateTime value) => value.millisecondsSinceEpoch;

/// Resolve an original once slot using the same domain path as recurring slots.
SchedulePlacement _place(
  CivilDate date,
  ScheduleTime time, {
  ScheduleCalendar calendar = ScheduleCalendar.gregorian,
}) {
  final rule = RecurrenceRule.once(
    calendar: calendar,
    anchor: date,
    time: time,
  );
  return const ScheduleTemporalResolver(
    timezones: IanaScheduleTimezones(),
    deviceTimezoneId: null,
  ).resolve(
    OriginalScheduleSlot(
      originRevision: 1,
      calendar: calendar,
      date: date,
      minuteOfDay: time.minuteOfDay,
    ),
    rule,
  );
}

/// Fixed named point without relying on the host's current timezone.
ScheduleTime _point(int minute, String name) =>
    ScheduleTime.point(minute, ScheduleZoneMode.fixed, timezoneId: name);

/// Reads the generated table independently of the adapter's binary search.
({int offset, int end}) _linearPeriod(List<int> data, int instant) {
  var offset = data.first * 1000;
  for (var i = 1; i < data.length; i += 2) {
    final transition = data[i] * 1000;
    if (instant < transition) return (offset: offset, end: transition);
    offset = data[i + 1] * 1000;
  }
  return (offset: offset, end: scheduleExtensionEnd * 1000);
}

/// Full-dataset structural/seam tests and independently specified UTC vectors.
/// Production data is generated from the hash-pinned wheel before this suite.
void main() {
  const database = IanaScheduleTimezones();
  final seam = _ms(DateTime.utc(2038));
  final start = scheduleExtensionStart * 1000;
  final end = scheduleExtensionEnd * 1000;

  test(
    'all bundled names have verified coverage and agree over the seam year',
    () {
      expect(database.lookup('Etc/UTC'), isNotNull); // initialize pinned bundle
      expect(scheduleExtensionVersion, IanaScheduleTimezones.dataVersion);
      expect(start, _ms(DateTime.utc(2037)));
      expect(end, _ms(DateTime.utc(2500)));
      expect(
        scheduleExtensionNames.keys,
        containsAll(tz.timeZoneDatabase.locations.keys),
      );
      for (final entry in tz.timeZoneDatabase.locations.entries) {
        final name = entry.key;
        final index = scheduleExtensionNames[name]!;
        expect(index, inInclusiveRange(0, scheduleExtensionPeriods.length - 1));
        final data = scheduleExtensionPeriods[index];
        final rules = database.lookup(name)!;
        var cursor = start;
        // Traverse the union of both period boundaries, not only Jan 1 samples.
        while (cursor < seam) {
          final historical = entry.value.lookupTimeZone(cursor);
          final extension = _linearPeriod(data, cursor);
          expect(
            extension.offset,
            historical.timeZone.offset.inMilliseconds,
            reason: '$name at $cursor',
          );
          final next = [
            historical.end,
            extension.end,
            seam,
          ].reduce((a, b) => a < b ? a : b);
          expect(next, greaterThan(cursor), reason: name);
          cursor = next;
        }
        final expected = _linearPeriod(data, seam);
        expect(
          rules.periodAt(seam).offsetMillis,
          expected.offset,
          reason: name,
        );
      }
    },
  );

  test('generated tables are ordered, bounded, and exact at every offset transition', () {
    // Every deduplicated series gets a representative packaged name.
    // Future-only names, if any, are not exposed by the historical bundle.
    database.lookup('Etc/UTC');
    final representatives = <int, String>{};
    for (final name in tz.timeZoneDatabase.locations.keys) {
      representatives.putIfAbsent(scheduleExtensionNames[name]!, () => name);
    }
    for (var index = 0; index < scheduleExtensionPeriods.length; index++) {
      final data = scheduleExtensionPeriods[index];
      expect(data.isNotEmpty && data.length.isOdd, isTrue);
      var previous = start;
      final name = representatives[index];
      final rules = name == null ? null : database.lookup(name)!;
      for (var i = 0; i < data.length; i += 2) {
        expect(data[i].abs(), lessThanOrEqualTo(26 * 3600));
        if (rules != null) {
          expect(
            data[i] * 1000,
            inInclusiveRange(rules.minOffsetMillis, rules.maxOffsetMillis),
          );
        }
        if (i == 0) continue;
        final at = data[i - 1] * 1000;
        expect(at, greaterThan(previous));
        expect(at, lessThan(end));
        expect(data[i], isNot(data[i - 2]));
        if (at > seam && rules != null) {
          expect(rules.periodAt(at - 1), (
            offsetMillis: data[i - 2] * 1000,
            untilMillis: at,
          ));
          expect(rules.periodAt(at).offsetMillis, data[i] * 1000);
        }
        previous = at;
      }
    }
  });

  test('future ordinary seasons, aliases, negative DST and constant tails', () {
    // IANA rules projected to 2040; the generator also checks exact TZif
    // offsets via the public CPython C ZoneInfo implementation.
    for (final (name, winter, summer) in [
      ('America/New_York', -300, -240),
      ('US/Eastern', -300, -240),
      ('Europe/Berlin', 60, 120),
      ('Australia/Sydney', 660, 600),
      ('Australia/Lord_Howe', 660, 630),
      ('Europe/Dublin', 0, 60),
      ('Asia/Tehran', 210, 210),
    ]) {
      final rules = database.lookup(name)!;
      expect(
        rules.periodAt(_ms(DateTime.utc(2040, 1, 1))).offsetMillis,
        winter * 60000,
        reason: name,
      );
      expect(
        rules.periodAt(_ms(DateTime.utc(2040, 7, 1))).offsetMillis,
        summer * 60000,
        reason: name,
      );
    }
    // IANA 2026c removed Morocco's predicted Ramadan transitions after
    // the 2026-09-20 move to permanent UTC. The pinned 2026e wheel is
    // independently checked for these exact historical and future instants.
    for (final name in ['Africa/Casablanca', 'Africa/El_Aaiun']) {
      final rules = database.lookup(name)!;
      expect(
        rules.periodAt(_ms(DateTime.utc(2026, 9, 20, 0, 59, 59))).offsetMillis,
        3600000,
        reason: name,
      );
      expect(
        rules.periodAt(_ms(DateTime.utc(2026, 9, 20, 1))).offsetMillis,
        0,
        reason: name,
      );
      expect(
        rules.periodAt(_ms(DateTime.utc(2040, 9, 2, 1, 59, 59))).offsetMillis,
        0,
        reason: name,
      );
      expect(
        rules.periodAt(_ms(DateTime.utc(2040, 9, 2, 2))).offsetMillis,
        0,
        reason: name,
      );
      expect(
        rules.periodAt(_ms(DateTime.utc(2040, 10, 14, 2))).offsetMillis,
        0,
        reason: name,
      );
      expect(
        rules.periodAt(_ms(DateTime.utc(2499, 12, 31))).offsetMillis,
        0,
        reason: name,
      );
    }
  });

  test('future New York gap and overlap keep the approved domain policy', () {
    expect(
      _place(CivilDate(2040, 3, 11), _point(150, 'America/New_York')).startsAt,
      DateTime.utc(2040, 3, 11, 7, 30),
    );
    expect(
      _place(CivilDate(2040, 11, 4), _point(90, 'US/Eastern')).startsAt,
      DateTime.utc(2040, 11, 4, 5, 30),
    );
    expect(
      _place(
        CivilDate(2040, 3, 10),
        ScheduleTime.range(
          minuteOfDay: 23 * 60,
          endMinute: 4 * 60,
          endsNextDay: true,
          zoneMode: ScheduleZoneMode.fixed,
          timezoneId: 'America/New_York',
        ),
      ).endsAt,
      DateTime.utc(2040, 3, 11, 8),
    );
  });

  test('Lord Howe half-hour gap and overlap in the southern hemisphere', () {
    expect(
      _place(
        CivilDate(2040, 10, 7),
        _point(135, 'Australia/Lord_Howe'),
      ).startsAt,
      DateTime.utc(2040, 10, 6, 15, 45),
    );
    expect(
      _place(
        CivilDate(2040, 4, 1),
        _point(105, 'Australia/Lord_Howe'),
      ).startsAt,
      DateTime.utc(2040, 3, 31, 14, 45),
    );
  });

  test('leap century and explicit upper boundary, without UTC fallback', () {
    expect(
      _place(CivilDate(2400, 2, 29), _point(540, 'Europe/Berlin')).startsAt,
      DateTime.utc(2400, 2, 29, 8),
    );
    final rules = database.lookup('America/New_York')!;
    expect(rules.periodAt(end - 1).untilMillis, end);
    expect(
      () => rules.periodAt(end),
      throwsA(isA<ScheduleTimezoneException>()),
    );
    expect(
      () => database.lookup('Asia/Tehran')!.periodAt(end),
      throwsA(isA<ScheduleTimezoneException>()),
    );
    expect(
      database
          .lookup('Etc/UTC')!
          .periodAt(_ms(DateTime.utc(9999)))
          .offsetMillis,
      0,
    );
    expect(database.lookup('Not/AZone'), isNull);
  });
}
