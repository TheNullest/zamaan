// Cross-layer regression of the new presentation commands against isolated v7 SQLite.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_schedule_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_occurrence_activity_authority.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_goal_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_time_tracking_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/work_record_access.dart';
import 'package:zamaan/features/task_center/domain/entities/occurrence_goal_attribution.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/presentation/activity/occurrence_activity_selection.dart';
import 'package:zamaan/features/task_center/presentation/activity/occurrence_activity_label.dart';
import 'package:zamaan/features/task_center/presentation/activity/occurrence_activity_picker.dart';
import 'package:zamaan/features/task_center/presentation/goals/task_goals_cubit.dart';
import 'package:zamaan/features/task_center/presentation/history/time_history_cubit.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/timer_cubit.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';

/// Unwraps a successful persistence result or fails the test immediately.
T right<T>(EResult<T> result) => result.fold(
  (failure) => throw StateError(failure.message),
  (value) => value,
);

/// Runs one awaited interleaving after a real SQLite write, while the
/// repository still owns its transaction. No scheduling delays or fake rows.
final class _AfterWrite extends SqlStore {
  /// Hooks the first write declaring [table] on the fixture connection.
  _AfterWrite(super.database, this.table, this.interrupt);

  /// Target table whose pending insert must be rolled back.
  final String table;

  /// Runs inside Drift's transaction zone before returning the write result.
  final Future<void> Function() interrupt;

  /// Proves the interleaving finished even if the repository catches errors.
  bool completed = false;

  /// Persists the actual statement before handing control to the test.
  @override
  Future<int> write(String sql, List<Object?> args, Set<String> tables) async {
    final count = await super.write(sql, args, tables);
    if (!completed && tables.contains(table) && count == 1) {
      await interrupt();
      completed = true;
    }
    return count;
  }
}

/// Seeds two explicit slots of one task and exercises the actual Cubits.
void main() {
  late ZamaanDatabase db;
  late DriftLocalIdentity identity;
  late DriftScheduleRepository schedules;
  late DriftOccurrenceActivityAuthority authority;
  late DriftTaskGoalRepository goals;
  late DriftTimeTrackingRepository time;
  late ScheduleDefinition series;
  late OccurrenceActivitySelection a, b;
  late DateTime clock;
  late Duration monotonic;
  final target = WorkTarget.task('task');

  /// Persists an exact nominal slot and captures its committed selection.
  Future<OccurrenceActivitySelection> slot(String id, int day) async {
    final date = CivilDate(2026, 1, day);
    final occurrence = right(
      await schedules.saveOccurrence(
        ScheduleOccurrence(
          id: id,
          scheduleId: series.id,
          scheduleRevision: 1,
          original: OriginalScheduleSlot(
            originRevision: 1,
            calendar: series.rule.calendar,
            date: date,
            minuteOfDay: 540,
          ),
          placement: SchedulePlacement.timed(
            civilDay: date.dayNumber(series.rule.calendar),
            startsAt: DateTime.utc(2026, 1, day, 9),
            resolvedTimezone: 'UTC',
          ),
        ),
      ),
    );
    final observed = right(
      await schedules.occurrenceForEdit(series, occurrence.id),
    );
    return OccurrenceActivitySelection(
      repository: schedules,
      authority: authority,
      identity: identity,
      observed: observed,
      label: id,
    );
  }

  /// Advances both injected clocks without touching the actual device clock.
  void advance(Duration by) {
    clock = clock.add(by);
    monotonic += by;
  }

  /// Waits for the initial observed state without relying on fixed sleeps.
  Future<void> readyHistory(TimeHistoryCubit cubit) async {
    if (cubit.state.loading) {
      await cubit.stream
          .firstWhere((s) => !s.loading)
          .timeout(const Duration(seconds: 5));
    }
  }

  /// Waits for the goal definitions before issuing the observed-revision command.
  Future<void> readyGoals(TaskGoalsCubit cubit) async {
    if (cubit.state.loading) {
      await cubit.stream
          .firstWhere((s) => !s.loading)
          .timeout(const Duration(seconds: 5));
    }
  }

  setUp(() async {
    clock = DateTime.utc(2026, 1, 1);
    monotonic = Duration.zero;
    db = ZamaanDatabase(NativeDatabase.memory());
    await db.initialize();
    identity = DriftLocalIdentity(SqlStore(db));
    await identity.load();
    right(
      await identity.createLocalUser(
        UserEntity.createLocal(displayName: 'Local'),
      ),
    );
    await db.customStatement(
      "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Read',0,1,'medium','pending',0)",
      [identity.userId],
    );
    final access = WorkRecordAccess(SqlStore(db), identity, clock: () => clock);
    schedules = DriftScheduleRepository(access);
    authority = DriftOccurrenceActivityAuthority(
      access.sql,
      schedules,
      identity,
    );
    goals = DriftTaskGoalRepository(access);
    time = DriftTimeTrackingRepository(access);
    series = right(
      await schedules.create(
        id: 'series',
        target: target,
        rule: RecurrenceRule(
          calendar: ScheduleCalendar.gregorian,
          frequency: RecurrenceFrequency.daily,
          interval: 1,
          anchor: CivilDate(2026, 1, 2),
          time: ScheduleTime.point(540, ScheduleZoneMode.device),
          invalidDatePolicy: InvalidDatePolicy.skip,
        ),
      ),
    );
    a = await slot('a', 2);
    b = await slot('b', 3);
  });

  tearDown(() async {
    a.dispose();
    b.dispose();
    await identity.dispose();
    await db.close();
  });

  /// Deliver real profile events in the transaction zone. A second queued
  /// database writer would wait for commit and miss this exact boundary.
  Future<void> switchBack() async {
    final owner = identity.currentUser!;
    await identity.setCurrentUser(null);
    await identity.setCurrentUser(owner);
  }

  /// Seeds an occurrence definition without binding either slot.
  Future<TaskGoal> definition() async => right(
    await goals.create(
      id: 'duration',
      target: target,
      scope: TaskGoalScope.occurrence,
      value: DurationGoalTarget(const Duration(minutes: 10)),
    ),
  );

  // Mirror the production occurrence route, where the parent selection owns
  // profile observation. Interrupt the actual binding insert, then inspect
  // committed SQLite rows independently of the presentation result.
  for (final dispose in [false, true]) {
    test(
      'C-01 pending assignment rolls back on ${dispose ? "disposal" : "profile return"}',
      () async {
        right(
          await time.recordManual(
            sessionId: 'old',
            target: target,
            occurrenceId: 'a',
            from: clock,
            until: clock.add(const Duration(minutes: 12)),
          ),
        );
        final goal = await definition();
        final owner = identity.userId;
        final cubit = TaskGoalsCubit(repository: goals, target: target);
        final hook = _AfterWrite(
          db,
          'occurrence_goal_bindings',
          dispose ? cubit.close : switchBack,
        );
        final pending = DriftTaskGoalRepository(
          WorkRecordAccess(hook, identity),
        );
        try {
          await readyGoals(cubit);
          expect(a.current, isTrue);
          final reported = await cubit.assign(a, pending, goal);
          expect(hook.completed, isTrue);
          expect(identity.userId, owner);
          expect(dispose ? cubit.isClosed : !a.current, isTrue);
          final bindings = await db
              .customSelect('SELECT * FROM occurrence_goal_bindings')
              .get();
          expect(
            bindings,
            isEmpty,
            reason: 'Revoked assignment reported success: $reported',
          );
          expect(reported, isFalse);
          expect(await cubit.assign(a, goals, goal), isFalse);
          final unchanged = right(await goals.occurrenceProgress(goal.id, 'a'));
          expect(unchanged.attribution, OccurrenceGoalAttribution.unresolved);
          expect(
            (unchanged.progress as DurationProgress).value,
            const Duration(minutes: 12),
          );
          expect(
            (await db
                    .customSelect(
                      'SELECT occurrence_id FROM time_sessions WHERE id=\'old\'',
                    )
                    .getSingle())
                .read<String>('occurrence_id'),
            'a',
          );
        } finally {
          if (!cubit.isClosed) await cubit.close();
        }
      },
      timeout: const Timeout(Duration(seconds: 15)),
    );
  }

  // A retained skip must still permit explicit history assignment. Seed
  // legacy activity before the goal exists, then observe the actual skip.
  test(
    'C-01 skipped history accepts replay but rejects replacement and new work',
    () async {
      right(
        await time.recordManual(
          sessionId: 'old',
          target: target,
          occurrenceId: 'a',
          from: clock,
          until: clock.add(const Duration(minutes: 12)),
        ),
      );
      final first = await definition();
      final second = right(
        await goals.revise(
          first,
          DurationGoalTarget(const Duration(minutes: 20)),
        ),
      );
      await db.customStatement(
        """INSERT INTO schedule_exceptions(schedule_id,nominal_key,owner_id,version,kind)
      SELECT schedule_id,nominal_key,owner_id,1,'skip' FROM scheduled_occurrences WHERE id='a'""",
      );
      final retained = OccurrenceActivitySelection(
        repository: schedules,
        authority: authority,
        identity: identity,
        observed: right(await schedules.occurrenceForEdit(series, 'a')),
        label: 'Retained skip',
        historyOnly: true,
      );
      final cubit = TaskGoalsCubit(repository: goals, target: target);
      try {
        await readyGoals(cubit);
        expect(retained.observed.exception, isNotNull);
        expect(retained.allowNew, isFalse);
        expect(await cubit.assign(retained, goals, first), isTrue);
        expect(await cubit.assign(retained, goals, first), isTrue);
        expect(await cubit.assign(retained, goals, second), isFalse);
        final saved = right(await goals.occurrenceProgress(first.id, 'a'));
        expect(saved.target, first);
        expect(saved.attained, isTrue);
        expect(
          await db.customSelect('SELECT * FROM occurrence_goal_bindings').get(),
          hasLength(1),
        );
        expect(
          (await time.recordManual(
            sessionId: 'blocked',
            target: target,
            occurrenceId: 'a',
            from: clock,
            until: clock.add(const Duration(minutes: 1)),
          )).isLeft(),
          isTrue,
        );
        expect(
          await db
              .customSelect(
                "SELECT * FROM schedule_exceptions WHERE kind='skip'",
              )
              .get(),
          hasLength(1),
        );
      } finally {
        retained.dispose();
        await cubit.close();
      }
    },
    timeout: const Timeout(Duration(seconds: 15)),
  );

  // Check definition writes separately. The production saved-target Cubit
  // observes identity itself and remains undisposed after permanent revocation.
  for (final revise in [false, true]) {
    test(
      'C-01 profile return during ${revise ? "revision" : "creation"}',
      () async {
        final original = revise ? await definition() : null;
        final hook = _AfterWrite(db, 'goal_revisions', switchBack);
        final repository = DriftTaskGoalRepository(
          WorkRecordAccess(hook, identity),
        );
        final cubit = TaskGoalsCubit(
          repository: repository,
          target: target,
          identity: identity,
        );
        try {
          await readyGoals(cubit);
          final result = original == null
              ? await cubit.createDuration('20')
              : await cubit.revise(original, '20');
          expect(hook.completed, isTrue);
          expect(cubit.state.revoked, isTrue);
          expect(cubit.isClosed, isFalse);
          expect(result, isFalse);
          expect(right(await goals.forTarget(target)), [?original]);
          expect(
            await db.customSelect('SELECT * FROM goal_revisions').get(),
            hasLength(revise ? 1 : 0),
          );
        } finally {
          await cubit.close();
        }
      },
      timeout: const Timeout(Duration(seconds: 15)),
    );
  }

  test(
    'same-target switch distinguishes explicit slots and task-only activity',
    () async {
      final timer = TimerCubit(
        time,
        wallClock: () => clock,
        monotonicClock: () => monotonic,
      );
      try {
        expect(await timer.refresh(), isTrue);
        expect(
          await timer.start(target, occurrenceId: 'a', selection: a),
          isTrue,
        );
        final first = timer.state.active!.id;
        expect(
          await timer.start(target, occurrenceId: 'a', selection: a),
          isTrue,
        );
        expect(
          await timer.start(target, occurrenceId: 'b', selection: b),
          isFalse,
        );
        expect(timer.state.active!.id, first);
        advance(const Duration(minutes: 5));
        expect(
          await timer.start(
            target,
            occurrenceId: 'b',
            switchFromSessionId: first,
            selection: b,
          ),
          isTrue,
        );
        final second = timer.state.active!.id;
        expect(timer.state.active!.occurrenceId, 'b');
        expect(
          await timer.start(target, switchFromSessionId: 'stale'),
          isFalse,
        );
        advance(const Duration(minutes: 3));
        expect(await timer.start(target, switchFromSessionId: second), isTrue);
        expect(timer.state.active!.occurrenceId, isNull);
        expect(
          right(await time.recordedDuration(target, occurrenceId: 'a')),
          const Duration(minutes: 5),
        );
        expect(
          right(await time.recordedDuration(target, occurrenceId: 'b')),
          const Duration(minutes: 3),
        );
      } finally {
        await timer.close();
      }
    },
  );

  test('manual save fixes the slot independently of recorded dates', () async {
    final history = TimeHistoryCubit(
      repository: time,
      target: target,
      selection: a,
    );
    try {
      await readyHistory(history);
      expect(await a.confirm(), isTrue);
      expect(
        await history.save(
          from: clock,
          until: clock.add(const Duration(minutes: 10)),
        ),
        isTrue,
      );
      final rows = await time.watchHistory(target: target).first;
      expect(rows.single.occurrenceId, 'a');
      expect(
        right(await time.recordedDuration(target, occurrenceId: 'a')),
        const Duration(minutes: 10),
      );
      expect(
        right(await time.recordedDuration(target, occurrenceId: 'b')),
        Duration.zero,
      );
      expect(
        await a.confirm(),
        isTrue,
      ); // Protection from the write is not a new selection.
    } finally {
      await history.close();
    }
  });

  test('new quantity uses retained revision and corrections keep the original slot', () async {
    final unit = QuantityUnit(id: 'pages', label: 'Pages', decimalPlaces: 2);
    right(await goals.createUnit(unit));
    final goal = right(
      await goals.create(
        id: 'quantity',
        target: target,
        scope: TaskGoalScope.occurrence,
        value: QuantityGoalTarget(minorUnits: 2000, unitId: unit.id),
      ),
    );
    final cubit = TaskGoalsCubit(repository: goals, target: target);
    try {
      await readyGoals(cubit);
      final preview = right(await goals.occurrenceProgress(goal.id, 'a'));
      expect(preview.attribution, OccurrenceGoalAttribution.preview);
      expect(await cubit.recordOccurrence(a, preview, '1.25', unit), isTrue);
      right(
        await goals.revise(
          goal,
          QuantityGoalTarget(minorUnits: 3000, unitId: unit.id),
        ),
      );
      final bound = right(await goals.occurrenceProgress(goal.id, 'a'));
      expect(bound.target!.revision, goal.revision);
      expect(await cubit.recordOccurrence(a, bound, '0.75', unit), isTrue);
      final original = right(await goals.history(goal.id)).first;
      expect(
        await cubit.correctOccurrence(
          b,
          original,
          '0.25',
          unit,
          subtract: true,
        ),
        isFalse,
      );
      expect(
        await cubit.correctOccurrence(
          a,
          original,
          '0.25',
          unit,
          subtract: true,
        ),
        isTrue,
      );
      final result = right(await goals.occurrenceProgress(goal.id, 'a'));
      expect((result.progress as QuantityProgress).minorUnits, 175);
      expect(
        right(await goals.history(goal.id)).every(
          (entry) =>
              entry.occurrenceId == 'a' && entry.goalRevision == goal.revision,
        ),
        isTrue,
      );
      expect(
        (right(await goals.occurrenceProgress(goal.id, 'b')).progress
                as QuantityProgress)
            .minorUnits,
        0,
      );
    } finally {
      await cubit.close();
    }
  });

  test('cancelled slot is rejected without implicit replacement', () async {
    await db.customStatement(
      "UPDATE scheduled_occurrences SET status='cancelled' WHERE id='a'",
    );
    expect(await a.confirm(), isFalse);
    expect(a.allowNew, isFalse);
    expect(b.allowNew, isTrue);
    final history = TimeHistoryCubit(
      repository: time,
      target: target,
      selection: a,
    );
    try {
      await readyHistory(history);
      expect(
        await history.save(
          from: clock,
          until: clock.add(const Duration(minutes: 1)),
        ),
        isFalse,
      );
      expect(await time.watchHistory(target: target).first, isEmpty);
    } finally {
      await history.close();
    }
  });

  test('profile away and back permanently revokes the selection', () async {
    final original = identity.currentUser!;
    await identity.setCurrentUser(null);
    await identity.setCurrentUser(original);
    await Future<void>.delayed(Duration.zero);
    expect(a.current, isFalse);
    expect(await a.confirm(), isFalse);
  });

  // The actual durable version changes while the visible placement is unchanged.
  // Simulate the already-tested move/restore tombstone directly to isolate the
  // new activity guard from the temporal editor's separate rule validation.
  test(
    'atomic activity rejects an ABA exception token after UI preflight',
    () async {
      expect(await a.confirm(), isTrue);
      await db.customStatement(
        "UPDATE scheduled_occurrences SET restored_exception_version=2 WHERE id='a'",
      );
      final restored = right(await schedules.occurrenceForEdit(series, 'a'));
      expect(restored.occurrence, a.occurrence);
      expect(restored.version, 2);
      var called = false;
      final result = await a.commit(() {
        called = true;
        return time.recordManual(
          sessionId: 'stale',
          target: target,
          occurrenceId: 'a',
          from: clock,
          until: clock.add(const Duration(minutes: 2)),
        );
      });
      expect(result.isLeft(), isTrue);
      expect(called, isFalse);
      expect(a.allowNew, isFalse);
      expect(await time.watchHistory(target: target).first, isEmpty);
      final selectedAgain = OccurrenceActivitySelection(
        repository: schedules,
        authority: authority,
        identity: identity,
        observed: restored,
        label: 'a restored',
      );
      try {
        expect(
          (await selectedAgain.commit(
            () => time.recordManual(
              sessionId: 'fresh',
              target: target,
              occurrenceId: 'a',
              from: clock,
              until: clock.add(const Duration(minutes: 2)),
            ),
          )).isRight(),
          isTrue,
        );
        expect(
          (await time.watchHistory(target: target).first).single.occurrenceId,
          'a',
        );
      } finally {
        selectedAgain.dispose();
      }
    },
  );

  // A nested repository write must not become visible if authorization is
  // revoked before the enclosing transaction commits. This also establishes
  // that the new transaction composition works against real Drift SQLite.
  test(
    'atomic activity rolls back a successful nested start on revocation',
    () async {
      var authorized = true;
      final result = await authority.commit(a.observed, () async {
        final started = await time.start(
          sessionId: 'revoked',
          target: target,
          occurrenceId: 'a',
        );
        expect(started.isRight(), isTrue);
        authorized = false;
        return started;
      }, current: () => authorized);
      expect(result.isLeft(), isTrue);
      expect(right(await time.timers()), isEmpty);
      expect(await time.watchHistory(target: target).first, isEmpty);
      expect(await a.confirm(), isTrue);
    },
  );

  // A completed slot permits late activity after fresh explicit selection, not
  // by silently rebasing the earlier planned-slot confirmation.
  test('changed execution state rejects stale selection but allows explicit late work', () async {
    right(await schedules.completeOccurrence('a'));
    final stale = await a.commit(
      () => time.recordManual(
        sessionId: 'stale-completion',
        target: target,
        occurrenceId: 'a',
        from: clock,
        until: clock.add(const Duration(minutes: 1)),
      ),
    );
    expect(stale.isLeft(), isTrue);
    final observed = right(await schedules.occurrenceForEdit(series, 'a'));
    expect(observed.occurrence.state, ScheduledOccurrenceState.completed);
    final late = OccurrenceActivitySelection(
      repository: schedules,
      authority: authority,
      identity: identity,
      observed: observed,
      label: 'Completed a',
    );
    try {
      expect(
        (await late.commit(
          () => time.recordManual(
            sessionId: 'late',
            target: target,
            occurrenceId: 'a',
            from: clock,
            until: clock.add(const Duration(minutes: 1)),
          ),
        )).isRight(),
        isTrue,
      );
      expect(
        (await time.watchHistory(target: target).first).single.occurrenceId,
        'a',
      );
      expect(await authority.savedActivityIds(target), ['a']);
      expect(
        await authority.savedActivityIds(WorkTarget.subtask(target.id)),
        isEmpty,
      );
    } finally {
      late.dispose();
    }
  });

  // Retained labels read the persisted slot, not the actual activity interval,
  // and a different target must never receive the slot's metadata.
  test(
    'history reference uses stored civil and UTC facts and exact owner target',
    () async {
      final reference = await authority.reference(target, 'a');
      expect(reference, isNotNull);
      final label = describeOccurrenceReference(reference!);
      expect(label, contains('2026-01-02 (Gregorian)'));
      expect(label, contains('2026-01-02T09:00:00.000Z'));
      expect(label, contains('Original: 2026-01-02 (gregorian) 09:00'));
      expect(label, contains('Series series'));
      expect(
        await authority.reference(WorkTarget.subtask('task'), 'a'),
        isNull,
      );
      expect(await authority.reference(target, 'absent'), isNull);
      await identity.setCurrentUser(null);
      expect(await authority.reference(target, 'a'), isNull);
    },
  );

  // Both civil calendars address the identical floating day and independent
  // local-midnight interval. Invalid inputs never normalize to a different day.
  test('picker day windows agree across Gregorian and Jalali', () {
    final gregorian = occurrenceActivityDay(
      '2026-03-21',
      ScheduleCalendar.gregorian,
    );
    final jalali = ScheduleCalendar.jalali.dateFromDayNumber(
      gregorian.civilFrom,
    );
    final other = occurrenceActivityDay(
      jalali.coordinate.replaceAllMapped(
        RegExp(r'[0-9]'),
        (digit) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(digit[0]!)],
      ),
      ScheduleCalendar.jalali,
    );
    expect(other.civilFrom, gregorian.civilFrom);
    expect(other.civilUntil, gregorian.civilUntil);
    expect(other.from, gregorian.from);
    expect(other.until, gregorian.until);
    expect(gregorian.civilUntil - gregorian.civilFrom, 1);
    expect(
      () => occurrenceActivityDay('2026-02-30', ScheduleCalendar.gregorian),
      throwsArgumentError,
    );
  });
}
