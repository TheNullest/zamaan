import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_schedule_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/work_record_access.dart';
import 'package:zamaan/features/task_center/data/timezone/iana_schedule_timezones.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/materialization_window.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_edit.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/services/recurrence_engine.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_temporal_resolver.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_timezone.dart';
import 'package:zamaan/features/task_center/domain/usecases/schedule/schedule_edits.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/occurrence_destination_draft.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';

/// Unwraps a successful operation; unexpected repository failures fail the regression.
T _success<T>(EResult<T> result) => result.fold(
  (failure) => throw StateError(failure.message),
  (value) => value,
);

/// Creates independent half-open instant and civil bounds for an audit query.
MaterializationWindow _window(DateTime start, DateTime end) {
  final epoch = DateTime.utc(1970);
  return MaterializationWindow(
    from: start,
    until: end,
    civilFrom: start.difference(epoch).inDays,
    civilUntil: end.difference(epoch).inDays + 1,
  );
}

/// A controllable named-zone snapshot for offline follow-device regression tests.
final class _DeviceZone implements DeviceScheduleZoneProvider {
  /// Current simulated IANA identity; changing it does not touch the OS.
  String id = 'Etc/UTC';

  /// Returns the captured named zone, never a numeric offset.
  @override
  Future<String> capture() async => id;
}

/// Builds a bounded minute/hour rule using the approved nominal range policy.
RecurrenceRule _range({
  required CivilDate anchor,
  required int start,
  required int end,
  bool nextDay = false,
  int step = 1,
  RecurrenceStepUnit unit = RecurrenceStepUnit.hours,
  int? count = 3,
  CivilDate? until,
  ScheduleCalendar calendar = ScheduleCalendar.gregorian,
  String? zone = 'Etc/UTC',
}) => RecurrenceRule(
  calendar: calendar,
  anchor: anchor,
  time: ScheduleTime.range(
    minuteOfDay: start,
    endMinute: end,
    endsNextDay: nextDay,
    zoneMode: zone == null ? ScheduleZoneMode.device : ScheduleZoneMode.fixed,
    timezoneId: zone,
  ),
  frequency: RecurrenceFrequency.interval,
  interval: step,
  intervalUnit: unit,
  invalidDatePolicy: InvalidDatePolicy.skip,
  occurrenceLimit: count,
  inclusiveEndDate: until,
);

/// Uses real in-memory SQLite, pure domain calculation and public repository
/// and application APIs; no platform or native-durability acceptance is implied.
/// Retains the five accepted diagnostic assertions and replaces the F-01
/// expected-bug diagnostic with the approved success contract.
void main() {
  const gregorian = ScheduleCalendar.gregorian;
  const jalali = ScheduleCalendar.jalali;
  late ZamaanDatabase database;
  late SqlStore sql;
  late DriftLocalIdentity identity;
  late DriftScheduleRepository schedules;
  late DateTime clock;
  late _DeviceZone device;

  setUp(() async {
    clock = DateTime.utc(2029);
    device = _DeviceZone();
    database = ZamaanDatabase(NativeDatabase.memory());
    await database.initialize();
    sql = SqlStore(database);
    identity = DriftLocalIdentity(sql);
    await identity.load();
    await identity.setCurrentUser(UserEntity.createLocal(displayName: 'Audit'));
    await database.customStatement(
      "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Audit',0,1,'medium','pending',0)",
      [identity.userId],
    );
    schedules = DriftScheduleRepository(
      WorkRecordAccess(sql, identity, clock: () => clock),
      deviceZone: device,
    );
  });

  tearDown(() async {
    await identity.dispose();
    await database.close();
  });

  /// Persists an ordinary schedule definition through the application adapter.
  Future<ScheduleDefinition> create(String id, RecurrenceRule rule) async =>
      _success(
        await schedules.create(
          id: id,
          target: WorkTarget.task('task'),
          rule: rule,
        ),
      );

  /// Reads every persisted occurrence for a series, not just visible rows.
  Future<List<Map<String, Object?>>> stored(String id) async =>
      (await sql.select(
        'SELECT * FROM scheduled_occurrences WHERE schedule_id=? ORDER BY id',
        [id],
      ).get()).map((row) => row.data).toList();

  // The original defect used the anchor's end for every generated slot.
  // Start cold in the later narrow window, then expand and replay to prove
  // the pruning and resolver use precisely the same nominal endpoints.
  test('F-01 hourly range projects every slot and partitions agree', () async {
    final rule = _range(anchor: CivilDate(2030, 1, 2), start: 540, end: 570);
    final series = await create('range-hourly', rule);
    final day = rule.anchor.dayNumber(gregorian);
    final page = RecurrenceEngine.generate(
      rule: rule,
      originRevision: 1,
      fromDay: day,
      untilDay: day + 1,
    );
    final resolver = ScheduleTemporalResolver(
      timezones: const IanaScheduleTimezones(),
      deviceTimezoneId: null,
    );
    expect(page.slots.map((slot) => slot.minuteOfDay), [540, 600, 660]);
    for (var i = 0; i < 3; i++) {
      final resolved = resolver.resolve(page.slots[i], rule);
      expect(resolved.startsAt, DateTime.utc(2030, 1, 2, 9 + i));
      expect(resolved.endsAt, DateTime.utc(2030, 1, 2, 9 + i, 30));
    }
    final laterWindow = _window(
      DateTime.utc(2030, 1, 2, 10),
      DateTime.utc(2030, 1, 2, 12),
    );
    final later = _success(await schedules.materialize(series, laterWindow));
    expect(later, hasLength(2));
    final first = _success(
      await schedules.materialize(
        series,
        _window(DateTime.utc(2030, 1, 2, 9), DateTime.utc(2030, 1, 2, 9, 30)),
      ),
    );
    expect(first, hasLength(1));
    final all = _window(
      DateTime.utc(2030, 1, 2, 9),
      DateTime.utc(2030, 1, 2, 12),
    );
    final snapshot = await stored(series.id);
    final warm = _success(await schedules.materialize(series, all));
    expect(
      warm.map((row) => row.id).toSet(),
      [...first, ...later].map((row) => row.id).toSet(),
    );
    expect(
      warm.map((row) => row.nominalKey).toSet(),
      page.slots.map((slot) => slot.key).toSet(),
    );
    expect(await stored(series.id), snapshot);
    final watched = await schedules
        .watchPlacements(
          laterWindow.from,
          laterWindow.until,
          civilFrom: laterWindow.civilFrom,
          civilUntil: laterWindow.civilUntil,
        )
        .first;
    expect(
      watched.map((row) => row.id).toSet(),
      later.map((row) => row.id).toSet(),
    );
    final boundary = _success(
      await schedules.materialize(
        series,
        _window(DateTime.utc(2030, 1, 2, 10, 30), DateTime.utc(2030, 1, 2, 11)),
      ),
    );
    expect(boundary, isEmpty);
  });

  // A minute step can carry an endpoint and then the start across midnight.
  // Termination is based on the original start, not the carried end day.
  test(
    'F-01 minute interval crosses midnight and respects inclusive start date',
    () async {
      final rule = _range(
        anchor: CivilDate(2030, 1, 2),
        start: 1410,
        end: 15,
        nextDay: true,
        step: 20,
        unit: RecurrenceStepUnit.minutes,
        count: null,
        until: CivilDate(2030, 1, 2),
      );
      final series = await create('minute-range', rule);
      final rows = _success(
        await schedules.materialize(
          series,
          _window(DateTime.utc(2030, 1, 3, 0, 10), DateTime.utc(2030, 1, 3, 1)),
        ),
      );
      expect(rows, hasLength(2));
      expect(rows.map((row) => row.startsAt).toSet(), {
        DateTime.utc(2030, 1, 2, 23, 30),
        DateTime.utc(2030, 1, 2, 23, 50),
      });
      expect(rows.map((row) => row.placement.endsAt).toSet(), {
        DateTime.utc(2030, 1, 3, 0, 15),
        DateTime.utc(2030, 1, 3, 0, 35),
      });
      expect(rows.map((row) => row.original!.date), everyElement(rule.anchor));
      final countRule = _range(
        anchor: rule.anchor,
        start: 1410,
        end: 15,
        nextDay: true,
        step: 20,
        unit: RecurrenceStepUnit.minutes,
      );
      final countSeries = await create('minute-count', countRule);
      final countRows = _success(
        await schedules.materialize(
          countSeries,
          _window(DateTime.utc(2030, 1, 3, 0, 10), DateTime.utc(2030, 1, 3, 1)),
        ),
      );
      expect(countRows, hasLength(3));
      final next = countRows.singleWhere(
        (row) => row.original!.minuteOfDay == 10,
      );
      expect(next.startsAt, DateTime.utc(2030, 1, 3, 0, 10));
      expect(next.placement.endsAt, DateTime.utc(2030, 1, 3, 0, 55));
    },
  );

  // Existing rules permit an anchor duration almost 48 hours. A late start
  // plus a negative UTC offset makes the old one-day scan bound insufficient.
  test(
    'F-01 long translated range is found cold on its second end day',
    () async {
      final rule = _range(
        anchor: CivilDate(2030, 1, 2),
        start: 0,
        end: 1439,
        nextDay: true,
        step: 23,
        count: 2,
        zone: 'Etc/GMT+12',
      );
      expect(rule.maximumRangeEndDayOffset, 2);
      expect(rule.nominalRangeEnd(1380), (dayOffset: 2, minute: 1379));
      final series = await create('long-range', rule);
      final narrow = _window(
        DateTime.utc(2030, 1, 5, 10, 58),
        DateTime.utc(2030, 1, 5, 10, 59),
      );
      final rows = _success(await schedules.materialize(series, narrow));
      final item = rows.single;
      expect(item.original!.minuteOfDay, 1380);
      expect(item.startsAt, DateTime.utc(2030, 1, 3, 11));
      expect(item.placement.endsAt, DateTime.utc(2030, 1, 5, 10, 59));
      final after = _success(
        await schedules.materialize(
          series,
          _window(narrow.until, narrow.until.add(const Duration(minutes: 1))),
        ),
      );
      expect(after, isEmpty);
      final observed = _success(
        await ScheduleEdits(schedules).observe(series, item.id),
      );
      final segments = _success(await schedules.segmentsFor(series));
      expect(
        () => seedOccurrenceDestination(observed, segments),
        throwsA(
          isA<ScheduleEditFailure>().having(
            (error) => error.reason,
            'reason',
            ScheduleEditError.invalid,
          ),
        ),
      );
      // A move seed is limited, but skipping and restoring the original remain
      // repository commands. The restore derives the full corrected range.
      final edits = ScheduleEdits(schedules);
      final skipped = _success(await edits.skip(observed));
      final restored = _success(await edits.restore(skipped));
      expect(restored.occurrence.id, item.id);
      expect(restored.occurrence.original, item.original);
      expect(restored.occurrence.placement, item.placement);
    },
  );

  // Calendar conversion must not replace the nominal slot or use Gregorian
  // month components for Jalali coordinates. Device and fixed mode use the
  // same range math with different independently captured zone identities.
  test(
    'F-01 Jalali and follow-device range reprojection preserve keys',
    () async {
      final anchor = CivilDate(1409, 1, 1);
      final rule = _range(
        anchor: anchor,
        start: 600,
        end: 630,
        calendar: jalali,
        zone: null,
      );
      final series = await create('jalali-device', rule);
      final epoch = DateTime.utc(1970);
      final day = epoch.add(Duration(days: anchor.dayNumber(jalali)));
      final window = _window(day, day.add(const Duration(days: 1)));
      final first = _success(await schedules.materialize(series, window));
      expect(first, hasLength(3));
      final byKey = {for (final row in first) row.nominalKey: row};
      device.id = 'Etc/GMT-2';
      final updated = _success(await schedules.materialize(series, window));
      expect(updated, hasLength(3));
      for (final row in updated) {
        final old = byKey[row.nominalKey]!;
        expect(row.id, old.id);
        expect(row.original, old.original);
        expect(row.startsAt, old.startsAt!.subtract(const Duration(hours: 2)));
        expect(
          row.placement.endsAt,
          old.placement.endsAt!.subtract(const Duration(hours: 2)),
        );
      }
    },
  );

  // Gap shifts apply to endpoints independently; the nominal 90 minutes
  // therefore may resolve to 30 elapsed minutes, not a forced 90 UTC minutes.
  test(
    'F-01 spring DST gap preserves nominal endpoints, not elapsed duration',
    () async {
      final rule = _range(
        anchor: CivilDate(2040, 3, 11),
        start: 90,
        end: 180,
        zone: 'America/New_York',
      );
      final series = await create('gap-range', rule);
      final rows = _success(
        await schedules.materialize(
          series,
          _window(DateTime.utc(2040, 3, 11, 6), DateTime.utc(2040, 3, 11, 10)),
        ),
      );
      final byMinute = {for (final row in rows) row.original!.minuteOfDay: row};
      expect(rows, hasLength(3));
      expect(byMinute[90]!.startsAt, DateTime.utc(2040, 3, 11, 6, 30));
      expect(byMinute[90]!.placement.endsAt, DateTime.utc(2040, 3, 11, 7));
      expect(byMinute[150]!.startsAt, DateTime.utc(2040, 3, 11, 7, 30));
      expect(byMinute[150]!.placement.endsAt, DateTime.utc(2040, 3, 11, 8));
      expect(byMinute[210]!.startsAt, byMinute[150]!.startsAt);
      expect(byMinute[210]!.placement.endsAt, DateTime.utc(2040, 3, 11, 9));
      expect(rows.map((row) => row.id).toSet(), hasLength(3));
    },
  );

  // A genuinely collapsed DST range is still invalid after the fix. Cold
  // and partially cached calls must never leave a partial publication behind.
  test('F-01 real DST collapse remains an atomic projection failure', () async {
    final rule = _range(
      anchor: CivilDate(2040, 3, 11),
      start: 90,
      end: 150,
      zone: 'America/New_York',
      count: 2,
    );
    final series = await create('collapsed-range', rule);
    final wide = _window(
      DateTime.utc(2040, 3, 11, 6),
      DateTime.utc(2040, 3, 11, 9),
    );
    final cold = await schedules.materialize(series, wide);
    expect(cold.fold((failure) => failure.message, (_) => null), isNotNull);
    expect(await stored(series.id), isEmpty);
    final resolver = ScheduleTemporalResolver(
      timezones: const IanaScheduleTimezones(),
      deviceTimezoneId: null,
    );
    final slot = OriginalScheduleSlot(
      originRevision: 1,
      calendar: gregorian,
      date: rule.anchor,
      minuteOfDay: 150,
    );
    expect(() => resolver.resolve(slot, rule), throwsArgumentError);
    // Seed the independently resolved first slot through the public known-slot
    // API. This establishes a deterministic partially materialized state even
    // when the conservative offset envelope includes the invalid second slot.
    final firstSlot = OriginalScheduleSlot(
      originRevision: 1,
      calendar: gregorian,
      date: rule.anchor,
      minuteOfDay: 90,
    );
    final first = _success(
      await schedules.saveOccurrence(
        ScheduleOccurrence(
          id: 'existing-valid-range',
          scheduleId: series.id,
          scheduleRevision: series.revision,
          original: firstSlot,
          placement: resolver.resolve(firstSlot, rule),
        ),
      ),
    );
    final snapshot = await stored(series.id);
    expect(snapshot, hasLength(1));
    expect(first.startsAt, DateTime.utc(2040, 3, 11, 6, 30));
    final retry = await schedules.materialize(series, wide);
    expect(retry.fold((failure) => failure.message, (_) => null), isNotNull);
    expect(await stored(series.id), snapshot);
  });

  // In the fall overlap the earlier start instant is selected; an independently
  // resolved later end can make a nominal one-hour range two elapsed hours.
  test(
    'F-01 fall DST overlap uses earlier instant and independent end',
    () async {
      final rule = _range(
        anchor: CivilDate(2040, 11, 4),
        start: 30,
        end: 90,
        zone: 'America/New_York',
        count: 2,
      );
      final series = await create('overlap-range', rule);
      final rows = _success(
        await schedules.materialize(
          series,
          _window(DateTime.utc(2040, 11, 4, 4), DateTime.utc(2040, 11, 4, 8)),
        ),
      );
      final later = rows.singleWhere((row) => row.original!.minuteOfDay == 90);
      expect(later.startsAt, DateTime.utc(2040, 11, 4, 5, 30));
      expect(later.placement.endsAt, DateTime.utc(2040, 11, 4, 7, 30));
      expect(rows, hasLength(2));
    },
  );

  // A future duration-only revision keeps the sequence origin and IDs. Move
  // seeding, explicit move and restoration must use the effective range rule.
  test(
    'F-01 range edit seed, move, restore and whole edit preserve identity',
    () async {
      final anchor = CivilDate(2030, 1, 2);
      final rule = _range(anchor: anchor, start: 540, end: 570);
      final series = await create('range-edits', rule);
      final window = _window(
        DateTime.utc(2030, 1, 2, 9),
        DateTime.utc(2030, 1, 2, 12),
      );
      final first = _success(await schedules.materialize(series, window));
      final later = first.singleWhere(
        (row) => row.original!.minuteOfDay == 600,
      );
      final edits = ScheduleEdits(schedules);
      final observed = _success(await edits.observe(series, later.id));
      final segments = _success(await schedules.segmentsFor(series));
      final seed = seedOccurrenceDestination(observed, segments);
      expect(seed.time.minuteOfDay, 600);
      expect(seed.time.endMinute, 630);
      expect(seed.time.endsNextDay, isFalse);
      final moved = _success(
        await edits.move(
          observed,
          ScheduleDestination(
            calendar: gregorian,
            date: CivilDate(2030, 1, 3),
            time: seed.time,
          ),
        ),
      );
      expect(moved.occurrence.id, later.id);
      expect(
        moved.occurrence.placement.endsAt,
        DateTime.utc(2030, 1, 3, 10, 30),
      );
      final restored = _success(await edits.restore(moved));
      expect(restored.occurrence.id, later.id);
      expect(restored.occurrence.placement, later.placement);
      final replacement = _range(anchor: anchor, start: 540, end: 585);
      final preview = _success(await edits.previewAll(series, replacement));
      final revised = _success(await edits.applyAllConfirmed(preview));
      final updated = _success(await schedules.materialize(revised, window));
      expect(
        updated.map((row) => row.id).toSet(),
        first.map((row) => row.id).toSet(),
      );
      final latest = updated.singleWhere((row) => row.id == later.id);
      expect(latest.original, later.original);
      expect(latest.placement.endsAt, DateTime.utc(2030, 1, 2, 10, 45));
      // Move the deterministic clock after the first start; that existing
      // history must keep its stored placement on a subsequent duration edit.
      clock = DateTime.utc(2030, 1, 2, 9, 15);
      final historical = updated.singleWhere(
        (row) => row.original!.minuteOfDay == 540,
      );
      final another = _range(anchor: anchor, start: 540, end: 590);
      final next = _success(await edits.applyAll(revised, another));
      final finalRows = _success(await schedules.materialize(next, window));
      final preserved = finalRows.singleWhere((row) => row.id == historical.id);
      expect(preserved.original, historical.original);
      expect(preserved.placement, historical.placement);
      expect(
        finalRows.singleWhere((row) => row.id == later.id).placement.endsAt,
        DateTime.utc(2030, 1, 2, 10, 50),
      );
    },
  );

  // A duration-only suffix retains the original sequence and the anchored
  // count, while the old prefix keeps its own duration and revision.
  test(
    'F-01 confirmed same-sequence suffix preserves prefix and slot count',
    () async {
      final anchor = CivilDate(2030, 1, 2);
      final rule = _range(anchor: anchor, start: 540, end: 570);
      final series = await create('range-suffix', rule);
      final window = _window(
        DateTime.utc(2030, 1, 2, 9),
        DateTime.utc(2030, 1, 2, 12),
      );
      final before = _success(await schedules.materialize(series, window));
      final cut = before.singleWhere((row) => row.original!.minuteOfDay == 600);
      final edits = ScheduleEdits(schedules);
      final replacement = _range(anchor: anchor, start: 540, end: 585);
      final preview = _success(
        await edits.previewFuture(series, cut.id, replacement),
      );
      expect(preview.suffixCount, 2);
      expect(preview.rule.occurrenceLimit, 3);
      final revised = _success(await edits.applyFuture(preview));
      final after = _success(await schedules.materialize(revised, window));
      expect(
        after.map((row) => row.id).toSet(),
        before.map((row) => row.id).toSet(),
      );
      for (final row in after) {
        final old = before.singleWhere((value) => value.id == row.id);
        expect(row.original, old.original);
        expect(
          row.placement.endsAt,
          old.placement.endsAt!.add(
            Duration(minutes: row.original!.minuteOfDay == 540 ? 0 : 15),
          ),
        );
      }
    },
  );

  // Endpoints at the last supported calendar date must not overflow or wrap.
  test('F-01 translated range beyond calendar bound fails explicitly', () {
    final rule = _range(
      anchor: CivilDate(9999, 12, 31),
      start: 1320,
      end: 1380,
      count: 2,
      step: 90,
      unit: RecurrenceStepUnit.minutes,
    );
    final slot = OriginalScheduleSlot(
      originRevision: 1,
      calendar: gregorian,
      date: rule.anchor,
      minuteOfDay: 1410,
    );
    final resolver = ScheduleTemporalResolver(
      timezones: const IanaScheduleTimezones(),
      deviceTimezoneId: null,
    );
    expect(() => resolver.resolve(slot, rule), throwsArgumentError);
  });

  test('F-02: extended DST coincident slots preserve identity across half-open queries', () async {
    // 2040-03-11 02:30 New York shifts to 03:30, which also exists as a
    // different nominal hourly slot. Query boundaries use actual UTC starts.
    final rule = RecurrenceRule(
      calendar: gregorian,
      anchor: CivilDate(2040, 3, 11),
      time: ScheduleTime.point(
        150,
        ScheduleZoneMode.fixed,
        timezoneId: 'America/New_York',
      ),
      frequency: RecurrenceFrequency.interval,
      interval: 1,
      intervalUnit: RecurrenceStepUnit.hours,
      invalidDatePolicy: InvalidDatePolicy.skip,
      occurrenceLimit: 2,
    );
    final series = await create('extended-gap', rule);
    final instant = DateTime.utc(2040, 3, 11, 7, 30);
    final before = _success(
      await schedules.materialize(
        series,
        _window(instant.subtract(const Duration(minutes: 1)), instant),
      ),
    );
    expect(before, isEmpty);
    final narrow = _window(
      instant,
      instant.add(const Duration(milliseconds: 1)),
    );
    final rows = _success(await schedules.materialize(series, narrow));
    expect(rows, hasLength(2));
    expect(rows.map((row) => row.startsAt), everyElement(instant));
    expect(rows.map((row) => row.nominalKey).toSet(), hasLength(2));
    expect(rows.map((row) => row.id).toSet(), hasLength(2));
    final persisted = await stored(series.id);
    final wide = _success(
      await schedules.materialize(
        series,
        _window(
          instant.subtract(const Duration(days: 1)),
          instant.add(const Duration(days: 1)),
        ),
      ),
    );
    expect(
      wide.map((row) => row.id).toSet(),
      rows.map((row) => row.id).toSet(),
    );
    expect(await stored(series.id), persisted);
    final watched = await schedules
        .watchPlacements(
          narrow.from,
          narrow.until,
          civilFrom: narrow.civilFrom,
          civilUntil: narrow.civilUntil,
        )
        .first;
    expect(
      watched.map((row) => row.id).toSet(),
      rows.map((row) => row.id).toSet(),
    );
  });

  for (final (calendar, anchor, end, expectedSkip, expectedClamp) in [
    (
      gregorian,
      CivilDate(2030, 1, 31),
      CivilDate(2030, 6, 1),
      ['2030-01-31', '2030-03-31', '2030-05-31'],
      ['2030-01-31', '2030-02-31', '2030-03-31'],
    ),
    (
      jalali,
      CivilDate(1403, 6, 31),
      CivilDate(1404, 3, 1),
      ['1403-06-31', '1404-01-31', '1404-02-31'],
      ['1403-06-31', '1403-07-31', '1403-08-31'],
    ),
  ]) {
    for (final policy in InvalidDatePolicy.values) {
      test(
        'F-03: ${calendar.name} ${policy.name} count, pages, cache and query agree',
        () async {
          final rule = RecurrenceRule(
            calendar: calendar,
            anchor: anchor,
            time: const ScheduleTime.date(),
            frequency: RecurrenceFrequency.monthly,
            interval: 1,
            invalidDatePolicy: policy,
            occurrenceLimit: 3,
          );
          final firstDay = anchor.dayNumber(calendar);
          final untilDay = end.dayNumber(calendar);
          final expected = policy == InvalidDatePolicy.skip
              ? expectedSkip
              : expectedClamp;
          final slots = <OriginalScheduleSlot>[];
          RecurrenceCursor? cursor;
          var pages = 0;
          do {
            final page = RecurrenceEngine.generate(
              rule: rule,
              originRevision: 1,
              fromDay: firstDay,
              untilDay: untilDay,
              budget: 1,
              after: cursor,
            );
            expect(page.examined, lessThanOrEqualTo(1));
            slots.addAll(page.slots);
            cursor = page.next;
            expect(++pages, lessThan(20));
          } while (cursor != null);
          expect(slots.map((slot) => slot.date.coordinate), expected);
          expect(RecurrenceEngine.ranks(rule, slots).values.toList(), [
            0,
            1,
            2,
          ]);
          final epoch = DateTime.utc(1970);
          // Split at the actual middle occurrence, so CLAMP and SKIP select
          // the same exact half-open boundary semantics as persisted queries.
          final split = slots[1].date.dayNumber(calendar, clamp: true);
          final series = await create('calendar-count', rule);

          /// Maps a civil partition into independent matching UTC query bounds.
          MaterializationWindow civilWindow(int from, int until) =>
              MaterializationWindow(
                from: epoch.add(Duration(days: from)),
                until: epoch.add(Duration(days: until)),
                civilFrom: from,
                civilUntil: until,
              );
          final right = _success(
            await schedules.materialize(series, civilWindow(split, untilDay)),
          );
          final left = _success(
            await schedules.materialize(series, civilWindow(firstDay, split)),
          );
          expect(left, hasLength(1));
          expect(right, hasLength(2));
          final all = civilWindow(firstDay, untilDay);
          final snapshot = await stored(series.id);
          final warm = _success(await schedules.materialize(series, all));
          expect(
            warm.map((row) => row.id).toSet(),
            [...left, ...right].map((row) => row.id).toSet(),
          );
          expect(
            warm.map((row) => row.original!.date.coordinate).toSet(),
            expected.toSet(),
          );
          expect(
            warm.map((row) => row.placement.civilDay).toSet(),
            slots
                .map((slot) => slot.date.dayNumber(calendar, clamp: true))
                .toSet(),
          );
          expect(await stored(series.id), snapshot);
          final watched = await schedules
              .watchPlacements(
                all.from,
                all.until,
                civilFrom: all.civilFrom,
                civilUntil: all.civilUntil,
              )
              .first;
          expect(
            watched.map((row) => row.id).toSet(),
            warm.map((row) => row.id).toSet(),
          );
        },
      );
    }
  }
}
