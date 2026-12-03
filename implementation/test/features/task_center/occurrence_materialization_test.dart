import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_schedule_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_goal_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_time_tracking_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/work_record_access.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/materialization_window.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_timezone.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';

/// Mutable source models travel and a change during the bracketed zone reads.
final class _DeviceZone implements DeviceScheduleZoneProvider {
  /// Default named zone for the isolated fixture.
  String name = 'Etc/UTC';

  /// Optional one-shot answer, cleared after the next device sample.
  String? firstSample;

  /// Optional one-shot barrier used to interleave a real persistence mutation
  /// after planning has read the occurrence state.
  Future<void> Function()? holdNext;

  /// Number of actual device reads; fixed and floating rules need none.
  int reads = 0;

  /// Advances the scripted device reading, without any real system mutation.
  @override
  Future<String> capture() async {
    reads++;
    final value = firstSample ?? name;
    firstSample = null;
    final hold = holdNext;
    holdNext = null;
    if (hold != null) await hold();
    return value;
  }
}

/// Converts fixture success to a value; failures fail the test with their cause.
T _right<T>(EResult<T> result) => result.fold(
  (failure) => throw StateError(failure.message),
  (value) => value,
);

/// Extracts an expected operation failure without accepting false success.
String _failure<T>(EResult<T> result) => result.fold(
  (failure) => failure.message,
  (_) => throw StateError('Expected failure.'),
);

/// Absolute ordinal for fixture windows on the common Gregorian axis.
const _calendar = ScheduleCalendar.gregorian;

/// One fixture window with UTC day-derived floating bounds, or an explicit
/// independent civil day when checking cross-calendar behavior.
MaterializationWindow _window(DateTime from, DateTime until, {int? civilDay}) =>
    MaterializationWindow(
      from: from,
      until: until,
      civilFrom: civilDay ?? from.difference(DateTime.utc(1970)).inDays,
      civilUntil: civilDay == null
          ? until.difference(DateTime.utc(1970)).inDays + 1
          : civilDay + 1,
    );

/// A fixed point independent of the fake device context.
ScheduleTime _point(int minute, [String zone = 'Etc/UTC']) =>
    ScheduleTime.point(minute, ScheduleZoneMode.fixed, timezoneId: zone);

/// A Gregorian daily fixture whose nominal sequence can survive a timing edit.
RecurrenceRule _daily(ScheduleTime time, {int count = 4}) => RecurrenceRule(
  calendar: _calendar,
  anchor: CivilDate(2030, 1, 2),
  time: time,
  frequency: RecurrenceFrequency.daily,
  interval: 1,
  invalidDatePolicy: InvalidDatePolicy.skip,
  occurrenceLimit: count,
);

/// A dense minute rule forces cursor continuation within a single request.
RecurrenceRule _dense() => RecurrenceRule(
  calendar: _calendar,
  anchor: CivilDate(2030, 1, 2),
  time: _point(0),
  frequency: RecurrenceFrequency.interval,
  interval: 1,
  intervalUnit: RecurrenceStepUnit.minutes,
  invalidDatePolicy: InvalidDatePolicy.skip,
);

/// Runs isolated behavioral scenarios against real SQLite constraints, rule
/// revisions and the offline IANA resolver. No live app storage is opened.
void main() {
  late ZamaanDatabase database;
  late SqlStore sql;
  late DriftLocalIdentity identity;
  late DriftScheduleRepository schedules;
  late WorkRecordAccess access;
  late _DeviceZone device;
  late DateTime clock;
  final task = WorkTarget.task('task');
  final child = WorkTarget.subtask('child');
  final january = _window(DateTime.utc(2030, 1, 2), DateTime.utc(2030, 1, 6));

  setUp(() async {
    database = ZamaanDatabase(NativeDatabase.memory());
    await database.initialize();
    sql = SqlStore(database);
    identity = DriftLocalIdentity(sql);
    await identity.load();
    await identity.setCurrentUser(UserEntity.createLocal(displayName: 'Owner'));
    await database.customStatement(
      "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Read',0,1,'medium','pending',0)",
      [identity.userId],
    );
    await database.customStatement(
      "INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms) VALUES ('child',?,'task','Chapter','medium','pending',0)",
      [identity.userId],
    );
    clock = DateTime.utc(2029);
    device = _DeviceZone();
    access = WorkRecordAccess(sql, identity, clock: () => clock);
    schedules = DriftScheduleRepository(access, deviceZone: device);
  });

  tearDown(() async {
    await identity.dispose();
    await database.close();
  });

  /// Creates one owned schedule through the normal write API.
  Future<ScheduleDefinition> create(
    String id,
    RecurrenceRule rule, [
    WorkTarget? target,
  ]) async => _right(
    await schedules.create(id: id, target: target ?? task, rule: rule),
  );

  /// Materializes one explicit window and returns committed membership.
  Future<List<ScheduleOccurrence>> generate(
    ScheduleDefinition series, [
    MaterializationWindow? window,
  ]) async => _right(await schedules.materialize(series, window ?? january));

  /// Reads actual stored rows, including suppressed ones, for rollback checks.
  Future<int> stored() async =>
      (await sql
              .select('SELECT count(*) AS total FROM scheduled_occurrences')
              .getSingle())
          .read<int>('total');

  test('once and recurring floating schedules preserve calendar and target identity', () async {
    // Both calendars share the window axis, not the original coordinate.
    final once = await create(
      'task-once',
      RecurrenceRule.once(
        calendar: _calendar,
        anchor: CivilDate(2030, 2, 28),
        time: const ScheduleTime.date(),
      ),
    );
    final clamped = await create(
      'child-monthly',
      RecurrenceRule(
        calendar: _calendar,
        anchor: CivilDate(2030, 1, 31),
        time: const ScheduleTime.date(),
        frequency: RecurrenceFrequency.monthly,
        interval: 1,
        invalidDatePolicy: InvalidDatePolicy.clamp,
      ),
      child,
    );
    const jalali = ScheduleCalendar.jalali;
    final day = CivilDate(2030, 2, 28).dayNumber(_calendar);
    final jalaliDate = jalali.dateFromDayNumber(day);
    final other = await create(
      'child-jalali',
      RecurrenceRule(
        calendar: jalali,
        anchor: jalaliDate,
        time: const ScheduleTime.date(),
        frequency: RecurrenceFrequency.daily,
        interval: 1,
        invalidDatePolicy: InvalidDatePolicy.skip,
      ),
      child,
    );
    final window = _window(
      DateTime.utc(2030, 2, 28),
      DateTime.utc(2030, 3, 1),
      civilDay: day,
    );
    final results = [
      (await generate(once, window)).single,
      (await generate(clamped, window)).single,
      (await generate(other, window)).single,
    ];
    expect(
      results.map((item) => item.placement),
      List.filled(3, SchedulePlacement.date(day)),
    );
    expect(results[1].original!.date, CivilDate(2030, 2, 31));
    expect(results[2].original!.date, jalaliDate);
    expect(results[2].original!.calendar, jalali);
    expect(results.map((item) => item.id).toSet(), hasLength(3));
    expect(await generate(once, window), [results.first]);
    expect(_right(await schedules.forTarget(task)), [once]);
    expect(
      _right(await schedules.forTarget(child)),
      unorderedEquals([clamped, other]),
    );
    expect(device.reads, 0);
  });

  test(
    'overnight ranges intersect but exclude an end exactly at the boundary',
    () async {
      final series = await create(
        'overnight',
        RecurrenceRule.once(
          calendar: _calendar,
          anchor: CivilDate(2030, 1, 2),
          time: ScheduleTime.range(
            minuteOfDay: 23 * 60,
            endMinute: 60,
            endsNextDay: true,
            zoneMode: ScheduleZoneMode.fixed,
            timezoneId: 'Etc/UTC',
          ),
        ),
      );
      final nextDay = _window(
        DateTime.utc(2030, 1, 3),
        DateTime.utc(2030, 1, 3, 1),
      );
      final item = (await generate(series, nextDay)).single;
      expect(item.startsAt, DateTime.utc(2030, 1, 2, 23));
      expect(item.placement.endsAt, DateTime.utc(2030, 1, 3, 1));
      expect(
        await generate(
          series,
          _window(DateTime.utc(2030, 1, 3, 1), DateTime.utc(2030, 1, 3, 2)),
        ),
        isEmpty,
      );
      expect(device.reads, 0);
    },
  );

  test(
    'DST gaps and overlaps retain nominal minutes and a single canonical ID',
    () async {
      // Independent New York transition vectors for 2030.
      for (final (label, date, minute, instant) in [
        ('gap', CivilDate(2030, 3, 10), 150, DateTime.utc(2030, 3, 10, 7, 30)),
        (
          'overlap',
          CivilDate(2030, 11, 3),
          90,
          DateTime.utc(2030, 11, 3, 5, 30),
        ),
      ]) {
        final series = await create(
          label,
          RecurrenceRule.once(
            calendar: _calendar,
            anchor: date,
            time: _point(minute, 'America/New_York'),
          ),
        );
        final window = _window(instant, instant.add(const Duration(hours: 1)));
        final item = (await generate(series, window)).single;
        expect(item.original!.minuteOfDay, minute);
        expect(item.startsAt, instant);
        expect(await generate(series, window), [item]);
      }
      expect(await stored(), 2);
    },
  );

  test(
    'overlapping concurrent pages reuse stable IDs and never duplicate slots',
    () async {
      final series = await create('dense', _dense());
      final first = _window(
        DateTime.utc(2030, 1, 2),
        DateTime.utc(2030, 1, 2, 12),
      );
      final second = _window(
        DateTime.utc(2030, 1, 2, 10),
        DateTime.utc(2030, 1, 2, 18),
      );
      // Two repository instances deliberately share the actual database, not an
      // in-memory request lock. Snapshot races must converge at persistence.
      final other = DriftScheduleRepository(access);
      final results = await Future.wait([
        generate(series, first),
        other.materialize(series, second).then(_right),
      ]);
      expect(results.first, hasLength(720));
      expect(results.last, hasLength(480));
      expect(results.first.skip(600), results.last.take(120));
      expect(await stored(), 1080);
      expect(await generate(series, first), results.first);
    },
  );

  test(
    'selects the prefix and revised suffix at a skipped original cut',
    () async {
      final first = await create('split', _daily(_point(540)));
      final occurrences = await generate(first);
      final skipped = occurrences[1];
      _right(
        await schedules.overrideOccurrence(
          first,
          skipped.id,
          expectedVersion: null,
        ),
      );
      final next = _right(
        await schedules.reviseFrom(
          first,
          skipped.id,
          _daily(_point(540), count: 6),
        ),
      );
      expect(
        _failure(await schedules.materialize(first, january)),
        contains('changed'),
      );
      final placements = await generate(next);
      expect(placements.map((item) => item.scheduleRevision), [1, 2, 2]);
      expect(placements.map((item) => item.id), [
        occurrences[0].id,
        occurrences[2].id,
        occurrences[3].id,
      ]);
      expect(
        _right(await schedules.exceptionFor(skipped.id))!.destination,
        isNull,
      );
      expect(await stored(), 4);
    },
  );

  test('move enters a distant window and leaves its nominal window', () async {
    final series = await create(
      'move',
      _daily(const ScheduleTime.date(), count: 1),
    );
    final original = (await generate(series)).single;
    final moved = CivilDate(2030, 8, 1);
    final day = moved.dayNumber(_calendar);
    _right(
      await schedules.overrideOccurrence(
        series,
        original.id,
        expectedVersion: null,
        destination: ScheduleDestination(
          date: moved,
          calendar: _calendar,
          time: const ScheduleTime.date(),
        ),
        placement: SchedulePlacement.date(day),
      ),
    );
    expect(await generate(series), isEmpty);
    final distant = _window(
      DateTime.utc(2030, 8, 1),
      DateTime.utc(2030, 8, 2),
      civilDay: day,
    );
    final result = (await generate(series, distant)).single;
    expect(result.id, original.id);
    expect(result.original, original.original);
    expect(await stored(), 1);
  });

  test('travel refreshes only future unprotected device projections and keeps activity', () async {
    final series = await create(
      'travel',
      _daily(ScheduleTime.point(540, ScheduleZoneMode.device), count: 5),
    );
    final horizon = _window(DateTime.utc(2030, 1, 2), DateTime.utc(2030, 1, 7));
    final before = await generate(series, horizon);
    final timers = DriftTimeTrackingRepository(access);
    final goals = DriftTaskGoalRepository(access);
    _right(
      await timers.start(
        sessionId: 's',
        target: task,
        occurrenceId: before[1].id,
      ),
    );
    _right(await goals.createUnit(QuantityUnit(id: 'pages', label: 'Pages')));
    final goal = _right(
      await goals.create(
        id: 'g',
        target: task,
        scope: TaskGoalScope.occurrence,
        value: QuantityGoalTarget(minorUnits: 10, unitId: 'pages'),
      ),
    );
    _right(
      await goals.record(
        GoalProgressRecord(
          id: 'p',
          goalId: goal.id,
          goalRevision: goal.revision,
          occurrenceId: before[2].id,
          delta: 3,
          recordedAt: clock,
        ),
      ),
    );
    _right(await schedules.completeOccurrence(before[3].id));
    clock = DateTime.utc(2030, 1, 2, 10);
    device.name = 'America/New_York';
    final after = await generate(series, horizon);
    expect(after.take(3), before.take(3));
    expect(after[3].state, ScheduledOccurrenceState.completed);
    expect(after[3].placement, before[3].placement);
    expect(after.last.startsAt, DateTime.utc(2030, 1, 6, 14));
    expect(after.last.id, before.last.id);
    expect((await timers.watchActive().first)?.occurrenceId, before[1].id);
    final progress = await sql
        .select('SELECT occurrence_id,delta_value FROM goal_progress')
        .getSingle();
    expect(progress.read<String>('occurrence_id'), before[2].id);
    expect(progress.read<int>('delta_value'), 3);
  });

  test('refreshes a device move into a window even when neither old coordinate is in it', () async {
    final series = await create('move-travel', _daily(_point(540), count: 1));
    final original = (await generate(series)).single;
    final destination = CivilDate(2030, 6, 3);
    final day = destination.dayNumber(_calendar);
    _right(
      await schedules.overrideOccurrence(
        series,
        original.id,
        expectedVersion: null,
        destination: ScheduleDestination(
          date: destination,
          calendar: _calendar,
          time: ScheduleTime.point(540, ScheduleZoneMode.device),
        ),
        placement: SchedulePlacement.timed(
          civilDay: day,
          startsAt: DateTime.utc(2030, 6, 3, 9),
          resolvedTimezone: 'Etc/UTC',
        ),
      ),
    );
    device.name = 'America/New_York';
    final movedIn = _window(
      DateTime.utc(2030, 6, 3, 13),
      DateTime.utc(2030, 6, 3, 14),
    );
    final result = (await generate(series, movedIn)).single;
    expect(result.startsAt, DateTime.utc(2030, 6, 3, 13));
    expect(result.id, original.id);
    expect(result.original, original.original);
    device.name = 'Etc/UTC';
    expect(await generate(series, movedIn), isEmpty);
    expect(_right(await schedules.exceptionFor(original.id))!.version, 1);
  });

  test(
    'zone changes during planning discard stale snapshots; unknown names fail',
    () async {
      final series = await create(
        'snapshot',
        _daily(ScheduleTime.point(540, ScheduleZoneMode.device)),
      );
      device.name = 'America/New_York';
      device.firstSample = 'Etc/UTC';
      expect(
        (await generate(series)).first.startsAt,
        DateTime.utc(2030, 1, 2, 14),
      );
      expect(device.reads, 4);
      device.name = 'Invalid/Device';
      expect(
        _failure(await schedules.materialize(series, january)),
        contains('Unknown'),
      );
      expect(await stored(), 4);
    },
  );

  test(
    'completion during zone discovery cannot rewrite protected history',
    () async {
      final series = await create(
        'race-complete',
        _daily(ScheduleTime.point(540, ScheduleZoneMode.device), count: 2),
      );
      final before = await generate(series);
      final entering = Completer<void>();
      final resume = Completer<void>();
      device.name = 'America/New_York';
      device.holdNext = () async {
        entering.complete();
        await resume.future;
      };
      final request = generate(series);
      await entering.future;
      try {
        _right(await schedules.completeOccurrence(before.first.id));
      } finally {
        resume.complete();
      }
      final results = await request;
      expect(results.first.state, ScheduledOccurrenceState.completed);
      expect(results.first.placement, before.first.placement);
      expect(results.last.id, before.last.id);
      expect(results.last.startsAt, DateTime.utc(2030, 1, 3, 14));
    },
  );

  test('unsupported 2038 projection rolls back the entire refresh', () async {
    final series = await create(
      'horizon',
      RecurrenceRule(
        calendar: _calendar,
        anchor: CivilDate(2037, 12, 31),
        time: ScheduleTime.point(540, ScheduleZoneMode.device),
        frequency: RecurrenceFrequency.daily,
        interval: 1,
        invalidDatePolicy: InvalidDatePolicy.skip,
        occurrenceLimit: 2,
      ),
    );
    final window = _window(
      DateTime.utc(2037, 12, 31),
      DateTime.utc(2038, 1, 2),
    );
    final before = await generate(series, window);
    device.name = 'America/New_York';
    expect(
      _failure(await schedules.materialize(series, window)),
      contains('coverage'),
    );
    expect(
      await schedules
          .watchPlacements(
            window.from,
            window.until,
            civilFrom: window.civilFrom,
            civilUntil: window.civilUntil,
          )
          .first,
      before,
    );
    device.name = 'Etc/UTC';
    expect(await generate(series, window), before);
  });

  test(
    'an interrupted later page rolls back earlier rows and can be retried',
    () async {
      final series = await create('atomic', _dense());
      final window = _window(
        DateTime.utc(2030, 1, 2),
        DateTime.utc(2030, 1, 2, 12),
      );
      final observer = StreamIterator(
        schedules.watchPlacements(
          window.from,
          window.until,
          civilFrom: window.civilFrom,
          civilUntil: window.civilUntil,
        ),
      );
      addTearDown(observer.cancel);
      expect(await observer.moveNext(), isTrue);
      expect(observer.current, isEmpty);
      // Fail after 600 successful statements in the same commit, rather than
      // rejecting during nominal computation.
      await database.customStatement(
        '''CREATE TRIGGER fail_late BEFORE INSERT ON scheduled_occurrences
      WHEN NEW.original_slot LIKE '%/0600' BEGIN SELECT RAISE(ABORT,'test failure'); END''',
      );
      expect((await schedules.materialize(series, window)).isLeft(), isTrue);
      expect(await stored(), 0);
      await database.customStatement('DROP TRIGGER fail_late');
      final recovered = await generate(series, window);
      expect(recovered, hasLength(720));
      expect(await observer.moveNext(), isTrue);
      expect(observer.current, recovered);
      expect(await stored(), 720);
      final oversized = _window(
        DateTime.utc(2030, 1, 2),
        DateTime.utc(2030, 3, 1),
      );
      expect(
        _failure(await schedules.materialize(series, oversized)),
        contains('budget'),
      );
      expect(await stored(), 720);
    },
  );

  test(
    'rejects opaque legacy identity even outside the requested window',
    () async {
      final series = await create('legacy', _daily(_point(540)));
      await database.customStatement(
        """INSERT INTO scheduled_occurrences(id,owner_id,schedule_id,schedule_revision,nominal_key,start_ms,resolved_timezone,status)
         VALUES ('opaque',?,'legacy',1,'opaque-key',0,'Etc/UTC','completed')""",
        [identity.userId],
      );
      expect(
        _failure(await schedules.materialize(series, january)),
        contains('reconciliation'),
      );
      expect(await stored(), 1);
    },
  );

  test(
    'rejects a foreign owner or a forged target before generation',
    () async {
      final series = await create('private', _daily(_point(540)));
      final forged = ScheduleDefinition(
        id: series.id,
        ownerId: series.ownerId,
        revision: series.revision,
        target: child,
        rule: series.rule,
      );
      expect((await schedules.materialize(forged, january)).isLeft(), isTrue);
      await identity.setCurrentUser(null);
      await identity.setCurrentUser(
        UserEntity.createLocal(displayName: 'Other profile'),
      );
      expect((await schedules.materialize(series, january)).isLeft(), isTrue);
      expect(await stored(), 0);
    },
  );
}
