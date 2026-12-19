// Behavior verification for drift productivity. Synthetic fixtures isolate rollback,
// mapping, integrity and lifecycle assertions from production data.
//
import 'dart:async';
import 'dart:io';

import 'package:zamaan/features/task_center/data/repositories/drift_work_insights_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_work_lifecycle_repository.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/materialization_window.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/work_lifecycle_repository.dart';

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

  test(
    'cancel/reopen protects retained work and independent child schedules',
    () async {
      final parent = WorkTarget.task('task');
      final child = WorkTarget.subtask('child');
      final lifecycle = DriftWorkLifecycleRepository(access);
      final daily = RecurrenceRule(
        calendar: ScheduleCalendar.gregorian,
        frequency: RecurrenceFrequency.daily,
        interval: 1,
        anchor: CivilDate(2026, 1, 1),
        time: const ScheduleTime.date(),
        invalidDatePolicy: InvalidDatePolicy.skip,
      );
      final parentSchedule = right(
        await schedules.create(id: 'parent', target: parent, rule: daily),
      );
      final childSchedule = right(
        await schedules.create(id: 'child', target: child, rule: daily),
      );
      final window = MaterializationWindow(
        from: clock,
        until: clock.add(const Duration(days: 3)),
        civilFrom: CivilDate(2026, 1, 1).dayNumber(ScheduleCalendar.gregorian),
        civilUntil: CivilDate(2026, 1, 4).dayNumber(ScheduleCalendar.gregorian),
      );
      final placed = right(await schedules.materialize(parentSchedule, window));

      // An observed approval is invalidated by a new timer. Pausing it is
      // insufficient. Complete the linked occurrence only after stopping it.
      final initial = right(await lifecycle.review(parent));
      expect(initial.independentlyScheduledChildren, 1);
      right(
        await time.start(
          sessionId: 'timer',
          target: parent,
          occurrenceId: placed.first.id,
        ),
      );
      expect(
        (await lifecycle.change(
          parent,
          WorkLifecycleAction.cancel,
          initial,
          current: () => true,
        )).isLeft(),
        true,
      );
      clock = clock.add(const Duration(minutes: 10));
      right(await time.pause('timer'));
      final paused = right(await lifecycle.review(parent));
      expect(paused.timers, 1);
      expect(
        (await lifecycle.change(
          parent,
          WorkLifecycleAction.cancel,
          paused,
          current: () => true,
        )).isLeft(),
        true,
      );
      right(await time.stop('timer'));
      right(await schedules.completeOccurrence(placed.first.id));

      final ready = right(await lifecycle.review(parent));
      expect(
        (await lifecycle.change(
          parent,
          WorkLifecycleAction.cancel,
          ready,
          current: () => false,
        )).isLeft(),
        true,
      );
      right(
        await lifecycle.change(
          parent,
          WorkLifecycleAction.cancel,
          ready,
          current: () => true,
        ),
      );
      expect(
        (await time.start(sessionId: 'blocked', target: parent)).isLeft(),
        true,
      );
      expect(
        (await schedules.create(
          id: 'blocked',
          target: parent,
          rule: daily,
        )).isLeft(),
        true,
      );
      expect(
        right(await schedules.materialize(parentSchedule, window))
            .map((row) => row.id),
        [placed.first.id],
      );
      expect(
        right(await schedules.materialize(childSchedule, window)),
        hasLength(3),
      );
      expect(
        right(await time.recordedDuration(parent)),
        const Duration(minutes: 10),
      );

      right(
        await lifecycle.change(
          parent,
          WorkLifecycleAction.reopen,
          right(await lifecycle.review(parent)),
          current: () => true,
        ),
      );
      expect(
        right(await schedules.materialize(parentSchedule, window))
            .map((row) => row.id),
        [placed.first.id],
      );
      expect(
        right(await schedules.forTarget(parent)).single.lifecycleRetired,
        true,
      );
      right(
        await schedules.create(id: 'new-parent', target: parent, rule: daily),
      );
      right(await time.start(sessionId: 'reopened', target: parent));

      // A child cancellation uses its own schedule cutoff. The running parent
      // is outside its review and must keep the same session and future rule.
      final childReview = right(await lifecycle.review(child));
      expect(childReview.timers, 0);
      right(
        await lifecycle.change(
          child,
          WorkLifecycleAction.cancel,
          childReview,
          current: () => true,
        ),
      );
      expect(right(await lifecycle.review(child)).status, 'cancelled');
      expect(right(await lifecycle.review(parent)).timers, 1);
      expect(
        right(await schedules.materialize(childSchedule, window)),
        isEmpty,
      );
      right(
        await lifecycle.change(
          child,
          WorkLifecycleAction.reopen,
          right(await lifecycle.review(child)),
          current: () => true,
        ),
      );
      expect(right(await lifecycle.review(child)).status, 'pending');
      expect(
        right(await schedules.materialize(childSchedule, window)),
        isEmpty,
      );
    },
  );

  test('lifecycle review cannot authorize a different target with identical effects', () async {
    final lifecycle = DriftWorkLifecycleRepository(access);
    final parent = WorkTarget.task('task');
    final child = WorkTarget.subtask('child');
    // The fixture starts both targets pending with no timers or schedules.
    // A review opened for the parent must never cancel the similarly placed
    // child, even though its displayed consequences would be identical.
    final parentReview = right(await lifecycle.review(parent));
    final result = await lifecycle.change(
      child,
      WorkLifecycleAction.cancel,
      parentReview,
      current: () => true,
    );
    expect(result.isLeft(), isTrue);
    expect(right(await lifecycle.review(parent)).status, 'pending');
    expect(right(await lifecycle.review(child)).status, 'pending');
  });

  test(
    'archive preserves completed task status and blocks new execution',
    () async {
      final parent = WorkTarget.task('task');
      final lifecycle = DriftWorkLifecycleRepository(access);
      await db.customStatement(
        "UPDATE tasks SET status_code='done' WHERE id='task'",
      );
      right(
        await lifecycle.change(
          parent,
          WorkLifecycleAction.archive,
          right(await lifecycle.review(parent)),
          current: () => true,
        ),
      );
      final archived = right(await lifecycle.review(parent));
      expect(archived.archived, true);
      expect(archived.status, 'done');
      expect(
        (await time.start(sessionId: 'archived', target: parent)).isLeft(),
        true,
      );
      right(
        await lifecycle.change(
          parent,
          WorkLifecycleAction.unarchive,
          archived,
          current: () => true,
        ),
      );
      final restored = right(await lifecycle.review(parent));
      expect(restored.archived, false);
      expect(restored.status, 'done');
      right(await time.start(sessionId: 'late-work', target: parent));
    },
  );

  // Archive and restore a completed child under an independently active
  // parent. A paused timer blocks retirement, and saved time remains readable.
  test(
    'subtask archive retires only its own execution and restores its status',
    () async {
      final parent = WorkTarget.task('task');
      final child = WorkTarget.subtask('child');
      final lifecycle = DriftWorkLifecycleRepository(access);
      await db.customStatement(
        "UPDATE subtasks SET status_code='done' WHERE id='child'",
      );
      final rule = RecurrenceRule.once(
        calendar: ScheduleCalendar.gregorian,
        anchor: CivilDate(2026, 1, 3),
        time: const ScheduleTime.date(),
      );
      right(
        await schedules.create(id: 'parent-series', target: parent, rule: rule),
      );
      right(
        await schedules.create(id: 'child-series', target: child, rule: rule),
      );
      right(await time.start(sessionId: 'child-record', target: child));
      clock = clock.add(const Duration(minutes: 5));
      right(await time.pause('child-record'));

      /// Applies a transition against the exact currently reviewed subtask.
      Future<EResult<void>> change(WorkLifecycleAction action) async =>
          lifecycle.change(
            child,
            action,
            right(await lifecycle.review(child)),
            current: () => true,
          );

      expect((await change(WorkLifecycleAction.archive)).isLeft(), isTrue);
      right(await time.stop('child-record'));
      right(await change(WorkLifecycleAction.archive));
      expect(right(await lifecycle.review(child)).archived, isTrue);
      expect(right(await lifecycle.review(parent)).archived, isFalse);
      expect(
        right(await schedules.forTarget(child)).single.lifecycleRetired,
        isTrue,
      );
      expect(
        right(await schedules.forTarget(parent)).single.lifecycleRetired,
        isFalse,
      );
      expect(
        (await time.start(sessionId: 'blocked-child', target: child)).isLeft(),
        isTrue,
      );
      expect(
        (await schedules.create(
          id: 'blocked-series',
          target: child,
          rule: rule,
        )).isLeft(),
        isTrue,
      );
      expect(
        (await time.watchHistory(target: child).first).single.duration,
        const Duration(minutes: 5),
      );

      right(await change(WorkLifecycleAction.unarchive));
      final restored = right(await lifecycle.review(child));
      expect(restored.archived, isFalse);
      expect(restored.status, 'done');
      expect(
        right(await schedules.forTarget(child)).single.lifecycleRetired,
        isTrue,
      );
      right(
        await schedules.create(
          id: 'new-child-series',
          target: child,
          rule: rule,
        ),
      );
      right(await time.start(sessionId: 'restored-child', target: child));
    },
  );

  // Start with an undated legacy estimate. Explicit saves, including a clear,
  // retain a complete prospective chain and reject a stale same-value token.
  test('effort revisions retain undated legacy value and isolate dated plans', () async {
    final parent = WorkTarget.task('task');
    final child = WorkTarget.subtask('child');
    final owner = identity.userId;
    final insights = DriftWorkInsightsRepository(access);
    await db.customStatement(
      "INSERT INTO work_effort_estimates VALUES('task:task',?,'task',NULL,25)",
      [owner],
    );
    final legacy = await insights.watchEffort(parent, owner).first;
    expect(legacy.minutes, 25);
    expect(legacy.revision, 0);
    expect(await insights.estimateHistory(parent, owner), isEmpty);

    final firstSave = clock.toUtc();
    Future<bool> save(int? expected, int? minutes, int revision) async =>
        (await insights.setEstimate(
          parent,
          owner: owner,
          expected: expected,
          minutes: minutes,
          expectedRevision: revision,
          current: () => true,
        )).isRight();
    expect(await save(25, 40, 0), isTrue);
    clock = clock.add(const Duration(seconds: 1));
    expect(await save(40, 25, 1), isTrue);
    expect(await save(25, null, 0), isFalse);
    expect(await save(25, null, 2), isTrue);
    expect(await save(null, null, 3), isTrue);
    final history = await insights.estimateHistory(parent, owner);
    expect(history.map((r) => r.minutes), [null, 25, 40]);
    expect(history.map((r) => r.previousMinutes), [25, 40, 25]);
    expect(history.last.effectiveAt, firstSave);
    expect(history.first.effectiveAt, clock.toUtc());
    expect((await insights.watchEffort(parent, owner).first).minutes, isNull);

    final day = CivilDate(2026, 12, 10).dayNumber(ScheduleCalendar.gregorian);
    expect(
      (await insights.watchPeriodPlan(parent, owner, day, day + 1).first)
          .minutes,
      isNull,
    );
    right(
      await insights.setEstimate(
        parent,
        owner: owner,
        expected: null,
        minutes: 35,
        civilDay: day,
        current: () => true,
      ),
    );
    right(
      await insights.setEstimate(
        child,
        owner: owner,
        expected: null,
        minutes: 15,
        civilDay: day,
        current: () => true,
      ),
    );
    expect(await insights.watchPeriodPlan(parent, owner, day, day + 1).first, (
      minutes: 35,
      allocatedDays: 1,
    ));
    expect(await insights.watchPeriodPlan(child, owner, day, day).first, (
      minutes: 15,
      allocatedDays: 1,
    ));
    expect(
      (await insights.watchPeriodPlan(parent, owner, day + 1, day + 1).first)
          .minutes,
      isNull,
    );
    expect((await insights.watchEffort(parent, owner).first).minutes, isNull);
    expect(await time.historyAssociations(), isEmpty);
    expect(
      (await time.historyAssociations(includeEffort: true))
          .map((item) => item.target),
      unorderedEquals([parent, child]),
    );
    right(
      await insights.setEstimate(
        parent,
        owner: owner,
        expected: 35,
        minutes: null,
        civilDay: day,
        current: () => true,
      ),
    );
    expect(await insights.watchPeriodPlan(parent, owner, day, day).first, (
      minutes: null,
      allocatedDays: 0,
    ));
  });

  test('effort and organization use exact closed intervals across movement and correction', () async {
    final parent = WorkTarget.task('task');
    final child = WorkTarget.subtask('child');
    final insights = DriftWorkInsightsRepository(access);
    final owner = identity.userId;
    await db.customStatement(
      '''
      INSERT INTO projects(id,owner_id,title,color_code,icon_code,created_at_ms)
      VALUES('old',?,'Original project',0,1,0),('new',?,'Current project',0,1,0)
      ''',
      [owner, owner],
    );
    await db.customStatement(
      "UPDATE tasks SET project_id='old' WHERE id='task'",
    );
    right(
      await insights.setEstimate(
        parent,
        owner: owner,
        expected: null,
        minutes: 45,
        current: () => true,
      ),
    );
    expect(
      (await insights.setEstimate(
        parent,
        owner: owner,
        expected: null,
        minutes: 30,
        current: () => true,
      )).isLeft(),
      true,
    );

    right(await time.start(sessionId: 'child-timer', target: child));
    clock = clock.add(const Duration(minutes: 10));
    right(await time.pause('child-timer'));
    await db.customStatement(
      "UPDATE tasks SET project_id='new' WHERE id='task'",
    );
    right(await time.resume('child-timer'));
    clock = clock.add(const Duration(minutes: 5));
    right(await time.stop('child-timer'));
    right(
      await time.recordManual(
        sessionId: 'legacy-like',
        target: parent,
        from: clock.subtract(const Duration(minutes: 20)),
        until: clock,
      ),
    );
    final rows = await time.watchHistory().first;
    final original = rows.firstWhere(
      (row) => row.organization?.project?.id == 'old',
    );
    expect(
      rows.where((row) => row.organization?.project?.id == 'new'),
      hasLength(1),
    );
    expect(
      rows.singleWhere((row) => row.target == parent).organization,
      isNull,
    );
    expect(await insights.watchEffort(parent, owner).first, (
      minutes: 45,
      revision: 1,
      actual: const Duration(minutes: 20),
    ));
    expect(await insights.watchEffort(child, owner).first, (
      minutes: null,
      revision: 0,
      actual: const Duration(minutes: 15),
    ));
    right(
      await insights.reassociateTime(
        original.original.id,
        owner: owner,
        expectedRevision: 0,
        reason: 'Correct the project',
        current: () => true,
      ),
    );
    expect(
      (await insights.reassociateTime(
        original.original.id,
        owner: owner,
        expectedRevision: 0,
        reason: 'Stale',
        current: () => true,
      )).isLeft(),
      true,
    );
    final corrected = (await time.watchHistory().first).singleWhere(
      (row) => row.original.id == original.original.id,
    );
    expect(corrected.organizationHistory.map((row) => row.project?.id), [
      'old',
      'new',
    ]);
    expect(corrected.organization?.reason, 'Correct the project');
    expect(corrected.duration, original.duration);
  });

  /// Computes rule from the supplied inputs using the explicit implementation below. No
  /// persistence action is implied beyond the explicit body.
  RecurrenceRule rule() => RecurrenceRule(
    calendar: ScheduleCalendar.jalali,
    frequency: RecurrenceFrequency.monthly,
    interval: 1,
    anchor: CivilDate(1404, 1, 1),
    time: ScheduleTime.point(540, ScheduleZoneMode.device),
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
      original: OriginalScheduleSlot(
        originRevision: 1,
        calendar: schedule.rule.calendar,
        date: schedule.rule.anchor,
        minuteOfDay: 540,
      ),
      placement: SchedulePlacement.timed(
        civilDay: schedule.rule.anchor.dayNumber(schedule.rule.calendar),
        startsAt: clock,
        resolvedTimezone: 'Asia/Tehran',
      ),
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
        calendar: definition.rule.calendar,
        frequency: RecurrenceFrequency.monthly,
        interval: 1,
        anchor: definition.rule.anchor,
        time: ScheduleTime.point(
          540,
          ScheduleZoneMode.fixed,
          timezoneId: 'America/New_York',
        ),
        invalidDatePolicy: InvalidDatePolicy.clamp,
      );
      // A zone-only revision preserves the original slot, but the completed
      // placement and its source revision cannot be updated in place.
      right(
        await schedules.revise(
          definition,
          changed,
          historicalDeviceZone: 'UTC',
        ),
      );
      expect((await schedules.revise(definition, changed)).isLeft(), true);
      expect(
        (await schedules.saveOccurrence(
          ScheduleOccurrence(
            id: item.id,
            scheduleId: item.scheduleId,
            scheduleRevision: 2,
            original: item.original!,
            placement: SchedulePlacement.timed(
              civilDay: item.placement.civilDay!,
              startsAt: clock.add(const Duration(hours: 4)),
              resolvedTimezone: 'America/New_York',
            ),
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

  /// Uses a deterministic daily sequence with supplied wall intent and optional
  /// count; test projections below represent known slots, not expansion.
  RecurrenceRule daily({ScheduleTime? time, int? count, int anchorDay = 2}) =>
      RecurrenceRule(
        calendar: ScheduleCalendar.gregorian,
        frequency: RecurrenceFrequency.daily,
        interval: 1,
        anchor: CivilDate(2026, 1, anchorDay),
        time: time ?? ScheduleTime.point(540, ScheduleZoneMode.device),
        invalidDatePolicy: InvalidDatePolicy.skip,
        occurrenceLimit: count,
      );

  /// Creates a known January slot with an explicit origin and source revision.
  ScheduleOccurrence januarySlot(
    ScheduleDefinition schedule,
    int day,
    String id, {
    int origin = 1,
  }) {
    final date = CivilDate(2026, 1, day);
    final calendar = schedule.rule.calendar;
    final timing = schedule.rule.time;
    final ordinal = date.dayNumber(calendar);
    final minute = timing.minuteOfDay;
    return ScheduleOccurrence(
      id: id,
      scheduleId: schedule.id,
      scheduleRevision: schedule.revision,
      original: OriginalScheduleSlot(
        originRevision: origin,
        calendar: calendar,
        date: date,
        minuteOfDay: minute,
      ),
      placement: minute == null
          ? SchedulePlacement.date(ordinal)
          : SchedulePlacement.timed(
              civilDay: ordinal,
              startsAt: DateTime.utc(
                2026,
                1,
                day,
              ).add(Duration(minutes: minute)),
              endsAt: timing.endMinute == null
                  ? null
                  : DateTime.utc(
                      2026,
                      1,
                      day + (timing.endsNextDay! ? 1 : 0),
                    ).add(Duration(minutes: timing.endMinute!)),
              resolvedTimezone: timing.timezoneId ?? 'UTC',
            ),
    );
  }

  test(
    'civil dates, points and overnight ranges round-trip and filter by shape',
    () async {
      final target = WorkTarget.task('task');
      final anchor = CivilDate(2026, 1, 2);
      final ordinal = anchor.dayNumber(ScheduleCalendar.gregorian);
      final times = [
        const ScheduleTime.date(),
        ScheduleTime.point(540, ScheduleZoneMode.device),
        ScheduleTime.range(
          minuteOfDay: 1380,
          endMinute: 60,
          endsNextDay: true,
          zoneMode: ScheduleZoneMode.fixed,
          timezoneId: 'UTC',
        ),
      ];
      // One schedule per shape. Each once rule rejects a second original date.
      for (final (index, time) in times.indexed) {
        final rule = RecurrenceRule.once(
          calendar: ScheduleCalendar.gregorian,
          anchor: anchor,
          time: time,
        );
        final schedule = right(
          await schedules.create(
            id: 'shape-$index',
            target: target,
            rule: rule,
          ),
        );
        final wanted = januarySlot(schedule, 2, 'occ-$index');
        expect(right(await schedules.saveOccurrence(wanted)), wanted);
        expect(
          (await schedules.saveOccurrence(
            januarySlot(schedule, 3, 'extra-$index'),
          )).isLeft(),
          isTrue,
        );
      }
      expect(
        right(await schedules.forTarget(target)).map((s) => s.rule.time),
        times,
      );
      final overnight = await schedules
          .watchPlacements(
            DateTime.utc(2026, 1, 3),
            DateTime.utc(2026, 1, 3, 1),
            civilFrom: ordinal,
            civilUntil: ordinal + 1,
            target: target,
          )
          .first;
      expect(overnight.map((o) => o.id), ['occ-0', 'occ-2']);
      expect(overnight.first.startsAt, isNull);
      expect(overnight.last.placement.endsAt, DateTime.utc(2026, 1, 3, 1));
      expect(
        await schedules
            .watchAgenda(DateTime.utc(2026, 1, 3), DateTime.utc(2026, 1, 3, 1))
            .first,
        isEmpty,
        reason: 'Existing callers still query start times only.',
      );
    },
  );

  test('wall intent, calendar validity and recurrence termination reject invalid combinations', () {
    // No implicit modulo, timestamp midnight, offset zone or zero-length range.
    expect(
      () => ScheduleTime.point(1440, ScheduleZoneMode.device),
      throwsArgumentError,
    );
    expect(
      () =>
          ScheduleTime.point(60, ScheduleZoneMode.fixed, timezoneId: '+03:30'),
      throwsArgumentError,
    );
    expect(
      () => ScheduleTime.range(
        minuteOfDay: 1380,
        endMinute: 60,
        endsNextDay: false,
        zoneMode: ScheduleZoneMode.device,
      ),
      throwsArgumentError,
    );
    expect(
      () => SchedulePlacement.timed(
        civilDay: 0,
        startsAt: clock,
        endsAt: clock,
        resolvedTimezone: 'UTC',
      ),
      throwsArgumentError,
    );
    expect(
      () => RecurrenceRule.once(
        calendar: ScheduleCalendar.gregorian,
        anchor: CivilDate(2025, 2, 29),
        time: const ScheduleTime.date(),
      ),
      throwsArgumentError,
    );
    expect(
      CivilDate(1399, 12, 30).dayNumber(ScheduleCalendar.jalali),
      CivilDate(2021, 3, 20).dayNumber(ScheduleCalendar.gregorian),
    );
    expect(
      () => CivilDate(1400, 12, 30).dayNumber(ScheduleCalendar.jalali),
      throwsArgumentError,
    );
    expect(
      CivilDate(1404, 1, 1).dayNumber(ScheduleCalendar.jalali),
      CivilDate(2025, 3, 21).dayNumber(ScheduleCalendar.gregorian),
    );
    expect(
      () => RecurrenceRule(
        calendar: ScheduleCalendar.gregorian,
        anchor: CivilDate(2026, 1, 2),
        time: const ScheduleTime.date(),
        frequency: RecurrenceFrequency.interval,
        interval: 5,
        intervalUnit: RecurrenceStepUnit.minutes,
        invalidDatePolicy: InvalidDatePolicy.skip,
      ),
      throwsArgumentError,
    );
    expect(
      () => RecurrenceRule(
        calendar: ScheduleCalendar.gregorian,
        anchor: CivilDate(2026, 1, 2),
        time: const ScheduleTime.date(),
        frequency: RecurrenceFrequency.weekly,
        interval: 1,
        invalidDatePolicy: InvalidDatePolicy.skip,
      ),
      throwsArgumentError,
    );
    expect(
      () => RecurrenceRule(
        calendar: ScheduleCalendar.gregorian,
        anchor: CivilDate(2026, 1, 2),
        time: const ScheduleTime.date(),
        frequency: RecurrenceFrequency.daily,
        interval: 1,
        invalidDatePolicy: InvalidDatePolicy.skip,
        occurrenceLimit: 2,
        inclusiveEndDate: CivilDate(2026, 1, 9),
      ),
      throwsArgumentError,
    );
  });

  test('a clamped slot keeps its original coordinate and inclusive end round-trips', () async {
    const calendar = ScheduleCalendar.gregorian;
    final rule = RecurrenceRule(
      calendar: calendar,
      anchor: CivilDate(2026, 1, 31),
      time: const ScheduleTime.date(),
      frequency: RecurrenceFrequency.monthly,
      interval: 1,
      invalidDatePolicy: InvalidDatePolicy.clamp,
      inclusiveEndDate: CivilDate(2026, 2, 28),
    );
    final target = WorkTarget.task('task');
    final schedule = right(
      await schedules.create(id: 'clamp', target: target, rule: rule),
    );
    final slot = OriginalScheduleSlot(
      originRevision: 1,
      calendar: calendar,
      date: CivilDate(2026, 2, 31),
    );
    final placement = SchedulePlacement.date(
      CivilDate(2026, 2, 28).dayNumber(calendar),
    );

    /// Different provisional IDs for the same clamped original slot.
    ScheduleOccurrence projection(String id) => ScheduleOccurrence(
      id: id,
      scheduleId: schedule.id,
      scheduleRevision: 1,
      original: slot,
      placement: placement,
    );

    final results = await Future.wait([
      schedules.saveOccurrence(projection('first')),
      schedules.saveOccurrence(projection('retry')),
    ]);
    final canonical = results.map(right).toList();
    expect(canonical[0].id, canonical[1].id);
    expect(canonical.first.nominalKey, contains('2026-02-31'));
    expect(right(await schedules.forTarget(target)).single.rule, rule);
  });

  test('suffix splits use original coordinates and reject ambiguous exceptions', () async {
    final target = WorkTarget.task('task');
    final initial = right(
      await schedules.create(
        id: 'series',
        target: target,
        rule: daily(count: 12),
      ),
    );
    final first = right(
      await schedules.saveOccurrence(januarySlot(initial, 2, 'prefix')),
    );
    final middle = right(
      await schedules.saveOccurrence(januarySlot(initial, 3, 'exception')),
    );
    final last = right(
      await schedules.saveOccurrence(januarySlot(initial, 4, 'suffix')),
    );
    right(
      await schedules.overrideOccurrence(
        initial,
        middle.id,
        expectedVersion: null,
        destination: ScheduleDestination(
          date: CivilDate(2026, 1, 8),
          calendar: ScheduleCalendar.gregorian,
          time: initial.rule.time,
        ),
        placement: januarySlot(initial, 8, 'placement-only').placement,
      ),
    );
    final incompatible = daily(anchorDay: 3, count: 10);
    expect(
      (await schedules.reviseFrom(initial, middle.id, incompatible)).isLeft(),
      isTrue,
    );
    // Expanding the cap without changing the anchored sequence proves identity.
    // The displaced slot remains on January 8, but the revision cuts January 3.
    final updated = right(
      await schedules.reviseFrom(initial, middle.id, daily(count: 20)),
    );
    final segments = right(await schedules.segmentsFor(updated));
    expect(segments.first.upperSlot, middle.original!.coordinate);
    expect(segments.last.lowerSlot, middle.original!.coordinate);
    expect(segments.last.replacesRevision, 1);
    expect(segments.last.originRevision, 1);
    expect((await schedules.saveOccurrence(last)).isLeft(), isTrue);
    expect(
      right(
        await schedules.saveOccurrence(januarySlot(updated, 4, 'different-id')),
      ).id,
      last.id,
    );
    expect(right(await schedules.saveOccurrence(first)).id, first.id);
    expect(
      right(await schedules.saveOccurrence(januarySlot(updated, 3, 'moved-id')))
          .startsAt,
      DateTime.utc(2026, 1, 8, 9),
    );
    // A changed anchor safely replaces the suffix after the moved slot, keeping
    // both prior effective segments, original IDs and the right-hand boundary.
    final replaced = right(
      await schedules.reviseFrom(
        updated,
        last.id,
        daily(anchorDay: 4, count: 5),
      ),
    );
    final after = right(await schedules.segmentsFor(replaced));
    expect(after.map((segment) => segment.originRevision), [1, 1, 3]);
    expect(after[1].upperSlot, last.original!.coordinate);
    expect(
      right(
        await schedules.saveOccurrence(
          januarySlot(replaced, 4, 'replacement', origin: 3),
        ),
      ).id,
      'replacement',
    );
  });

  test('activity blocks schedule edits without changing timers or quantity progress', () async {
    final target = WorkTarget.subtask('child');
    final initial = right(
      await schedules.create(id: 'history', target: target, rule: daily()),
    );
    final timed = right(
      await schedules.saveOccurrence(januarySlot(initial, 2, 'timed')),
    );
    final counted = right(
      await schedules.saveOccurrence(januarySlot(initial, 3, 'counted')),
    );
    right(
      await time.start(
        sessionId: 'running',
        target: target,
        occurrenceId: timed.id,
      ),
    );
    right(await goals.createUnit(QuantityUnit(id: 'pages', label: 'Pages')));
    final goal = right(
      await goals.create(
        id: 'quantity',
        target: target,
        scope: TaskGoalScope.occurrence,
        value: QuantityGoalTarget(minorUnits: 10, unitId: 'pages'),
      ),
    );
    right(
      await goals.record(
        GoalProgressRecord(
          id: 'entry',
          goalId: goal.id,
          goalRevision: goal.revision,
          occurrenceId: counted.id,
          delta: 3,
          recordedAt: clock,
        ),
      ),
    );
    // Neither activity kind implies completion. Both prohibit a single-slot
    // skip, and a grammar change cannot infer a successor for their history.
    for (final item in [timed, counted]) {
      expect(
        (await schedules.overrideOccurrence(
          initial,
          item.id,
          expectedVersion: null,
        )).isLeft(),
        isTrue,
      );
    }
    expect(
      (await schedules.revise(initial, daily(anchorDay: 3))).isLeft(),
      isTrue,
    );
    final revised = right(
      await schedules.revise(
        initial,
        daily(
          time: ScheduleTime.point(
            540,
            ScheduleZoneMode.fixed,
            timezoneId: 'America/New_York',
          ),
        ),
      ),
    );
    expect(
      (await schedules.saveOccurrence(januarySlot(revised, 2, timed.id)))
          .isLeft(),
      isTrue,
    );
    final agenda = await schedules
        .watchAgenda(clock, clock.add(const Duration(days: 4)))
        .first;
    expect(agenda, [timed, counted]);
    expect((await time.watchActive().first)?.occurrenceId, timed.id);
    expect(
      (right(
        await goals.progress(goal, occurrenceId: counted.id),
      ) as QuantityProgress).minorUnits,
      3,
    );
  });

  test(
    'owner and exact target are verified on edit and projection commands',
    () async {
      final target = WorkTarget.task('task');
      final initial = right(
        await schedules.create(id: 'private', target: target, rule: daily()),
      );
      final item = right(
        await schedules.saveOccurrence(januarySlot(initial, 2, 'private-slot')),
      );
      final fakeTarget = ScheduleDefinition(
        id: initial.id,
        ownerId: initial.ownerId,
        target: WorkTarget.subtask('child'),
        rule: initial.rule,
        revision: initial.revision,
      );
      expect((await schedules.revise(fakeTarget, daily())).isLeft(), isTrue);
      await identity.setCurrentUser(null);
      right(
        await identity.createLocalUser(
          UserEntity.createLocal(displayName: 'Another profile'),
        ),
      );
      expect(identity.userId, isNot(initial.ownerId));
      expect(
        (await schedules.create(
          id: 'foreign-target',
          target: target,
          rule: daily(),
        )).isLeft(),
        isTrue,
      );
      expect((await schedules.saveOccurrence(item)).isLeft(), isTrue);
      expect(
        (await schedules.overrideOccurrence(
          initial,
          item.id,
          expectedVersion: null,
        )).isLeft(),
        isTrue,
      );
      expect(await schedules.watchForTarget(target).first, isEmpty);
      expect(
        await schedules
            .watchAgenda(clock, clock.add(const Duration(days: 4)))
            .first,
        isEmpty,
      );
    },
  );

  test('exception and revision failures roll back without publishing intermediate state', () async {
    final target = WorkTarget.task('task');
    final stream = StreamIterator(schedules.watchForTarget(target));
    addTearDown(stream.cancel);
    expect(await stream.moveNext(), isTrue);
    expect(stream.current, isEmpty);
    final initial = right(
      await schedules.create(id: 'atomic', target: target, rule: daily()),
    );
    expect(await stream.moveNext(), isTrue);
    expect(stream.current, [initial]);
    final item = right(
      await schedules.saveOccurrence(januarySlot(initial, 2, 'slot')),
    );
    // Fail after the current pointer and revision have been written.
    await db.customStatement(
      '''CREATE TRIGGER reject_segment BEFORE INSERT ON schedule_segments
      WHEN NEW.revision=2 BEGIN SELECT RAISE(ABORT,'test failure'); END''',
    );
    expect((await schedules.revise(initial, daily())).isLeft(), isTrue);
    expect(right(await schedules.forTarget(target)), [initial]);
    expect(
      right(await schedules.segmentsFor(initial)).single.definition,
      initial,
    );
    await db.customStatement('DROP TRIGGER reject_segment');
    final next = right(await schedules.revise(initial, daily()));
    expect(await stream.moveNext(), isTrue);
    expect(stream.current, [next]);
    // Fail the placement update after the new override row has been written.
    await db.customStatement('''CREATE TRIGGER reject_move BEFORE UPDATE OF civil_day ON scheduled_occurrences
      BEGIN SELECT RAISE(ABORT,'test failure'); END''');
    expect(
      (await schedules.overrideOccurrence(
        next,
        item.id,
        expectedVersion: null,
        destination: ScheduleDestination(
          date: CivilDate(2026, 1, 3),
          calendar: ScheduleCalendar.gregorian,
          time: next.rule.time,
        ),
        placement: januarySlot(next, 3, 'unused').placement,
      )).isLeft(),
      isTrue,
    );
    expect(right(await schedules.exceptionFor(item.id)), isNull);
    final agenda = StreamIterator(
      schedules.watchAgenda(clock, clock.add(const Duration(days: 4))),
    );
    addTearDown(agenda.cancel);
    expect(await agenda.moveNext(), isTrue);
    expect(agenda.current.single.startsAt, item.startsAt);
    final skip = right(
      await schedules.overrideOccurrence(next, item.id, expectedVersion: null),
    );
    expect(skip.version, 1);
    expect(
      (await schedules.overrideOccurrence(
        next,
        item.id,
        expectedVersion: null,
      )).isLeft(),
      isTrue,
    );
    expect(await agenda.moveNext(), isTrue);
    expect(agenda.current, isEmpty);
    expect(
      right(await schedules.saveOccurrence(januarySlot(next, 2, 'retry'))).id,
      item.id,
    );
    expect(right(await schedules.exceptionFor(item.id))?.destination, isNull);
    await agenda.cancel();
    await stream.cancel();
  });

  test('placement-only edit freezes elapsed rows and reprojection reuses editable IDs', () async {
    final target = WorkTarget.task('task');
    final initial = right(
      await schedules.create(id: 'zone-change', target: target, rule: daily()),
    );
    final elapsed = right(
      await schedules.saveOccurrence(januarySlot(initial, 2, 'elapsed')),
    );
    final pending = right(
      await schedules.saveOccurrence(januarySlot(initial, 4, 'pending')),
    );
    clock = DateTime.utc(2026, 1, 3);
    final revised = right(
      await schedules.revise(
        initial,
        daily(
          time: ScheduleTime.point(
            540,
            ScheduleZoneMode.fixed,
            timezoneId: 'Europe/Paris',
          ),
        ),
        historicalDeviceZone: 'UTC',
      ),
    );
    expect(right(await schedules.revisionsFor(revised)), [initial, revised]);
    // The stale projected timing is not displayed while an editable slot
    // awaits reprojection. The elapsed slot needs no activity link to freeze.
    final from = DateTime.utc(2026, 1, 1);
    final until = DateTime.utc(2026, 1, 5);
    expect(await schedules.watchAgenda(from, until).first, [elapsed]);
    expect(
      (await schedules.saveOccurrence(januarySlot(revised, 2, elapsed.id)))
          .isLeft(),
      isTrue,
    );
    final projected = right(
      await schedules.saveOccurrence(januarySlot(revised, 4, 'provisional')),
    );
    expect(projected.id, pending.id);
    expect(projected.nominalKey, pending.nominalKey);
    expect(projected.scheduleRevision, revised.revision);
    expect(await schedules.watchAgenda(from, until).first, [
      elapsed,
      projected,
    ]);
  });

  test('active timer, original organization and estimate survive native database reopening', () async {
    await identity.dispose();
    await db.close();
    final dir = await Directory.systemTemp.createTemp('zamaan-recovery-');
    temporary = dir;
    final file = File('${dir.path}/test.sqlite');
    await connect(ZamaanDatabase(openNativeDatabase(file)));
    final owner = identity.userId;
    final target = WorkTarget.task('task');
    await db.customStatement(
      "INSERT INTO projects(id,owner_id,title,color_code,icon_code,created_at_ms) VALUES('original',?,'Original project',0,1,0)",
      [owner],
    );
    await db.customStatement(
      "UPDATE tasks SET project_id='original' WHERE id='task'",
    );
    right(
      await DriftWorkInsightsRepository(access).setEstimate(
        target,
        owner: owner,
        expected: null,
        minutes: 25,
        current: () => true,
      ),
    );
    right(await time.start(sessionId: 'recover', target: target));
    // Change the live label before closing. Reopening must use the persisted
    // original label, even while the recovered timer is still active.
    await db.customStatement(
      "UPDATE projects SET title='Renamed' WHERE id='original'",
    );
    await identity.dispose();
    await db.close();
    await connect(ZamaanDatabase(openNativeDatabase(file)), seed: false);
    expect(identity.userId, owner);
    expect((await time.watchActive().first)!.id, 'recover');
    final history = (await time.watchHistory(target: target).first).single;
    expect(history.organization?.project?.title, 'Original project');
    final effort = DriftWorkInsightsRepository(access)
        .watchEffort(target, owner);
    expect(await effort.first, (
      minutes: 25,
      revision: 1,
      actual: Duration.zero,
    ));
    clock = clock.add(const Duration(minutes: 2));
    right(await time.stop('recover'));
    expect(await effort.first, (
      minutes: 25,
      revision: 1,
      actual: const Duration(minutes: 2),
    ));
  });
}
