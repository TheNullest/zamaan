// Behavior verification for drift productivity. Synthetic fixtures isolate rollback,
// mapping, integrity and lifecycle assertions from production data.
//
import 'dart:io';

import 'package:drift/native.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions, Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/open_database_native.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/features/task_center/data/repositories/work_record_access.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_goal_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_schedule_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_time_tracking_repository.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/core/utils/typedef.dart';

/// Unwraps test success and throws on unexpected failure, preventing silent fallback
/// assertions.
T right<T>(EResult<T> result) => result.fold(
  (failure) => throw StateError(failure.message),
  (value) => value,
);

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
  // Arrange only synthetic records/connections. Assertions below exercise the
  // named success/failure scenarios; teardown must never remove live user data.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases =
      true; // Tests deliberately own separate executors.
  late ZamaanDatabase db;
  late DriftLocalIdentity identity;
  late WorkRecordAccess access;
  late DriftTaskGoalRepository goals;
  late DriftScheduleRepository schedules;
  late DriftTimeTrackingRepository time;
  late DateTime clock;
  Directory? temporary;

  /// Computes connect from the supplied inputs using the explicit implementation below.
  /// Await the returned operation before relying on its outcome.
  Future<void> connect(ZamaanDatabase database, {bool seed = true}) async {
    db = database;
    await db.initialize();
    identity = DriftLocalIdentity(SqlStore(db));
    await identity.load();
    if (seed) {
      right(
        await identity.createLocalUser(
          UserEntity.createLocal(displayName: 'Local'),
        ),
      );
      await db.customStatement(
        "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Read',0,1,'medium','pending',0)",
        [identity.userId],
      );
      await db.customStatement(
        "INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms) VALUES ('child',?,'task','Chapter','medium','pending',0)",
        [identity.userId],
      );
    }
    access = WorkRecordAccess(SqlStore(db), identity, clock: () => clock);
    goals = DriftTaskGoalRepository(access);
    schedules = DriftScheduleRepository(access);
    time = DriftTimeTrackingRepository(access);
  }

  setUp(() async {
    temporary = null;
    clock = DateTime.utc(2026, 1, 1);
    await connect(ZamaanDatabase(NativeDatabase.memory()));
  });
  tearDown(() async {
    await identity.dispose();
    await db.close();
    if (temporary != null) await temporary!.delete(recursive: true);
  });

  /// Computes rule from the supplied inputs using the explicit implementation below. No
  /// persistence action is implied beyond the explicit body.
  RecurrenceRule rule() => RecurrenceRule(
    calendar: ScheduleCalendar.jalali,
    frequency: RecurrenceFrequency.monthly,
    interval: 1,
    anchor: CivilDate(1404, 1, 1),
    minuteOfDay: 540,
    zoneMode: ScheduleZoneMode.device,
    invalidDatePolicy: InvalidDatePolicy.clamp,
  );

  /// Computes occurrence from the supplied inputs using the explicit implementation below.
  /// Await the returned operation before relying on its outcome.
  Future<ScheduleOccurrence> occurrence() async {
    final schedule = right(
      await schedules.create(
        id: 'schedule',
        target: WorkTarget.subtask('child'),
        rule: rule(),
      ),
    );
    final item = ScheduleOccurrence(
      id: 'occurrence',
      scheduleId: schedule.id,
      scheduleRevision: 1,
      nominalKey: '1404-01-01/09:00',
      startsAt: clock,
      resolvedTimezone: 'Asia/Tehran',
    );
    right(await schedules.saveOccurrence(item));
    return item;
  }

  test(
    'goal types, owner/cardinality and immutable revision history',
    () async {
      right(await goals.createUnit(QuantityUnit(id: 'pages', label: 'Pages')));
      final goal = right(
        await goals.create(
          id: 'quantity',
          target: WorkTarget.task('task'),
          scope: TaskGoalScope.cumulative,
          value: QuantityGoalTarget(minorUnits: 300, unitId: 'pages'),
        ),
      );
      expect(
        (await goals.create(
          id: 'duplicate',
          target: goal.target,
          scope: goal.scope,
          value: goal.value,
        )).isLeft(),
        true,
      );
      right(
        await goals.create(
          id: 'duration',
          target: goal.target,
          scope: goal.scope,
          value: DurationGoalTarget(const Duration(minutes: 90)),
        ),
      );
      final record = GoalProgressRecord(
        id: 'p',
        goalId: goal.id,
        goalRevision: 1,
        delta: 30,
        recordedAt: clock,
      );
      right(await goals.record(record));
      right(await goals.record(record));
      right(
        await goals.record(
          GoalProgressRecord(
            id: 'correction',
            goalId: goal.id,
            goalRevision: 1,
            delta: -5,
            recordedAt: clock,
            correctionOf: 'p',
          ),
        ),
      );
      final revised = right(
        await goals.revise(
          goal,
          QuantityGoalTarget(minorUnits: 400, unitId: 'pages'),
        ),
      );
      expect(revised.revision, 2);
      expect(
        (right(await goals.revisions(goal.id)).first.value
                as QuantityGoalTarget)
            .minorUnits,
        300,
      );
      expect(
        (right(await goals.progress(revised)) as QuantityProgress).minorUnits,
        25,
      );
      expect(right(await goals.history(goal.id)).length, 2);
      expect(
        (await goals.revise(
          goal,
          QuantityGoalTarget(minorUnits: 500, unitId: 'pages'),
        )).isLeft(),
        true,
      );
      expect(
        (await goals.record(
          GoalProgressRecord(
            id: 'bad',
            goalId: goal.id,
            goalRevision: 1,
            delta: -100,
            recordedAt: clock,
            correctionOf: 'p',
          ),
        )).isLeft(),
        true,
      );
    },
  );
  test('per-occurrence progress requires the matching subtask and preserves completion independence', () async {
    final item = await occurrence();
    right(
      await goals.createUnit(QuantityUnit(id: 'reps', label: 'Repetitions')),
    );
    final goal = right(
      await goals.create(
        id: 'per-occurrence',
        target: WorkTarget.subtask('child'),
        scope: TaskGoalScope.occurrence,
        value: QuantityGoalTarget(minorUnits: 50, unitId: 'reps'),
      ),
    );
    expect(
      (await goals.record(
        GoalProgressRecord(
          id: 'missing',
          goalId: goal.id,
          goalRevision: 1,
          delta: 1,
          recordedAt: clock,
        ),
      )).isLeft(),
      true,
    );
    right(
      await goals.record(
        GoalProgressRecord(
          id: 'pushups',
          goalId: goal.id,
          goalRevision: 1,
          delta: 50,
          recordedAt: clock,
          occurrenceId: item.id,
        ),
      ),
    );
    expect(
      (right(
        await goals.progress(goal, occurrenceId: item.id),
      ) as QuantityProgress).minorUnits,
      50,
    );
    expect(
      (await db
              .customSelect("SELECT status_code FROM subtasks WHERE id='child'")
              .getSingle())
          .read<String>('status_code'),
      'pending',
    );
  });
  test('timer replay, explicit switching and failed switch rollback', () async {
    final target = WorkTarget.task('task');
    right(await time.start(sessionId: 'a', target: target));
    right(await time.start(sessionId: 'a', target: target));
    expect(
      (await time.start(
        sessionId: 'other',
        target: WorkTarget.subtask('child'),
      )).isLeft(),
      true,
    );
    clock = clock.add(const Duration(minutes: 1));
    expect(
      (await time.switchTo(
        currentSessionId: 'a',
        newSessionId: 'b',
        target: WorkTarget.subtask('missing'),
      )).isLeft(),
      true,
    );
    expect((await time.watchActive().first)!.id, 'a');
    right(
      await time.switchTo(
        currentSessionId: 'a',
        newSessionId: 'b',
        target: WorkTarget.subtask('child'),
      ),
    );
    expect((await time.watchActive().first)!.id, 'b');
    clock = clock.add(const Duration(minutes: 1));
    right(await time.stop('b'));
    right(await time.resume('a'));
    clock = clock.add(const Duration(minutes: 1));
    right(await time.stop('a'));
    expect(
      right(await time.recordedDuration(target)),
      const Duration(minutes: 2),
    );
    expect(
      right(await time.recordedDuration(WorkTarget.subtask('child'))),
      const Duration(minutes: 1),
    );
    expect(await time.watchActive().first, isNull);
  });
  test('backward clock does not destroy an active timer', () async {
    right(
      await time.start(sessionId: 'active', target: WorkTarget.task('task')),
    );
    clock = clock.subtract(const Duration(minutes: 10));
    expect((await time.stop('active')).isLeft(), true);
    expect((await time.watchActive().first)!.state, TimerSessionState.running);
  });
  test('manual overlaps are surfaced and corrections preserve originals and derived goals', () async {
    final target = WorkTarget.task('task');
    final start = clock;
    right(
      await time.recordManual(
        sessionId: 'm1',
        target: target,
        from: start,
        until: start.add(const Duration(hours: 1)),
      ),
    );
    final second = right(
      await time.recordManual(
        sessionId: 'm2',
        target: target,
        from: start.add(const Duration(minutes: 30)),
        until: start.add(const Duration(hours: 1)),
      ),
    );
    expect(second.overlappingSegmentIds.length, 1);
    final goal = right(
      await goals.create(
        id: 'duration',
        target: target,
        scope: TaskGoalScope.cumulative,
        value: DurationGoalTarget(const Duration(hours: 2)),
      ),
    );
    expect(
      (right(await goals.progress(goal)) as DurationProgress).value,
      const Duration(minutes: 90),
    );
    final segment = right(await time.history(target)).first;
    right(
      await time.correct(
        segmentId: segment.id,
        from: start,
        until: start.add(const Duration(minutes: 45)),
        reason: 'Corrected entry',
      ),
    );
    expect(
      (right(await goals.progress(goal)) as DurationProgress).value,
      const Duration(minutes: 75),
    );
    final original = await db
        .customSelect(
          'SELECT ended_at_ms FROM time_segments WHERE id=?',
          variables: [Variable(segment.id)],
        )
        .getSingle();
    expect(
      original.read<int>('ended_at_ms'),
      start.add(const Duration(hours: 1)).millisecondsSinceEpoch,
    );
  });
  test(
    'schedule revisions retain completed occurrence identity, dates and rules',
    () async {
      final item = await occurrence();
      right(await schedules.completeOccurrence(item.id));
      final definition = right(
        await schedules.forTarget(WorkTarget.subtask('child')),
      ).single;
      final changed = RecurrenceRule(
        calendar: ScheduleCalendar.gregorian,
        frequency: RecurrenceFrequency.weekly,
        interval: 2,
        anchor: CivilDate(2026, 1, 1),
        minuteOfDay: 600,
        zoneMode: ScheduleZoneMode.fixed,
        timezoneId: 'America/New_York',
        invalidDatePolicy: InvalidDatePolicy.skip,
        weekdays: {1, 3},
      );
      right(await schedules.revise(definition, changed));
      expect((await schedules.revise(definition, changed)).isLeft(), true);
      expect(
        (await schedules.saveOccurrence(
          ScheduleOccurrence(
            id: item.id,
            scheduleId: item.scheduleId,
            scheduleRevision: 2,
            nominalKey: item.nominalKey,
            startsAt: clock.add(const Duration(days: 1)),
            resolvedTimezone: 'America/New_York',
          ),
        )).isLeft(),
        true,
      );
      final agenda = await schedules
          .watchAgenda(
            clock.subtract(const Duration(days: 1)),
            clock.add(const Duration(days: 1)),
          )
          .first;
      expect(agenda.single.state, ScheduledOccurrenceState.completed);
      expect(agenda.single.scheduleRevision, 1);
      expect(agenda.single.startsAt, item.startsAt);
    },
  );
  test('active timer and local identity recover after closing and reopening a native database', () async {
    await identity.dispose();
    await db.close();
    final dir = await Directory.systemTemp.createTemp('zamaan-recovery-');
    temporary = dir;
    final file = File('${dir.path}/test.sqlite');
    await connect(ZamaanDatabase(openNativeDatabase(file)));
    final owner = identity.userId;
    right(
      await time.start(sessionId: 'recover', target: WorkTarget.task('task')),
    );
    await identity.dispose();
    await db.close();
    await connect(ZamaanDatabase(openNativeDatabase(file)), seed: false);
    expect(identity.userId, owner);
    expect((await time.watchActive().first)!.id, 'recover');
    clock = clock.add(const Duration(minutes: 2));
    right(await time.stop('recover'));
    expect(
      right(await time.recordedDuration(WorkTarget.task('task'))),
      const Duration(minutes: 2),
    );
  });
}
