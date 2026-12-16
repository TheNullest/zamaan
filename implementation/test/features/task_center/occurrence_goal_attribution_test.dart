// Permanent S8 repository and migration regressions; no live data is opened.
import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_goal_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_time_tracking_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_schedule_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/work_record_access.dart';
import 'package:zamaan/features/task_center/domain/entities/occurrence_goal_attribution.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';

/// Fails immediately on an unexpected repository rejection.
T right<T>(EResult<T> result) => result.fold(
  (failure) => throw StateError(failure.message),
  (value) => value,
);

/// Runs deterministic first-activity, migration and historical reconciliation
/// cases against isolated SQLite databases with the production repositories.
void main() {
  late ZamaanDatabase db;
  late DriftLocalIdentity identity;
  late DriftTaskGoalRepository goals;
  late DriftTimeTrackingRepository time;
  late DriftScheduleRepository schedules;
  late DateTime clock;
  final target = WorkTarget.task('task');

  /// Opens a test-owned database and seeds an isolated target when requested.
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
        "INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms) VALUES ('child',?,'task','Child','medium','pending',0)",
        [identity.userId],
      );
    }
    final access = WorkRecordAccess(SqlStore(db), identity, clock: () => clock);
    goals = DriftTaskGoalRepository(access);
    time = DriftTimeTrackingRepository(access);
    schedules = DriftScheduleRepository(access);
  }

  /// Releases the current isolated repository graph before native reopen.
  Future<void> disconnect() async {
    await identity.dispose();
    await db.close();
  }

  /// Seeds two structured slots from the same daily rule, independent of
  /// ambient timezone and materialization-window timing.
  Future<void> slots() async {
    final series = right(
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
    for (final (id, day) in [('a', 2), ('b', 3)]) {
      final date = CivilDate(2026, 1, day);
      right(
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
    }
  }

  /// Creates the one duration goal for this task with a retained target.
  Future<TaskGoal> duration(int minutes) async => right(
    await goals.create(
      id: 'duration',
      target: target,
      scope: TaskGoalScope.occurrence,
      value: DurationGoalTarget(Duration(minutes: minutes)),
    ),
  );

  /// Creates a fixed two-decimal quantity goal for exact minor-unit tests.
  Future<TaskGoal> quantity() async {
    right(
      await goals.createUnit(
        QuantityUnit(id: 'pages', label: 'Pages', decimalPlaces: 2),
      ),
    );
    return right(
      await goals.create(
        id: 'quantity',
        target: target,
        scope: TaskGoalScope.occurrence,
        value: QuantityGoalTarget(minorUnits: 2000, unitId: 'pages'),
      ),
    );
  }

  /// Creates a deterministic signed quantity operation for a selected revision.
  GoalProgressRecord entry(
    String id,
    TaskGoal goal,
    String slot,
    int delta, {
    String? correctionOf,
  }) => GoalProgressRecord(
    id: id,
    goalId: goal.id,
    goalRevision: goal.revision,
    occurrenceId: slot,
    delta: delta,
    recordedAt: clock,
    correctionOf: correctionOf,
  );

  /// Counts persisted binding rows, not display values or derived counters.
  Future<int> bindingCount() async =>
      (await db
              .customSelect(
                'SELECT count(*) AS n FROM occurrence_goal_bindings',
              )
              .getSingle())
          .read<int>('n');

  setUp(() async {
    clock = DateTime.utc(2026, 1, 1);
    await connect(ZamaanDatabase(NativeDatabase.memory()));
  });
  tearDown(disconnect);

  test('timer start freezes the target; pause, switch and revised target isolate slots', () async {
    await slots();
    final first = await duration(20);
    final preview = right(await goals.occurrenceProgress(first.id, 'a'));
    expect(preview.attribution, OccurrenceGoalAttribution.preview);
    expect(await bindingCount(), 0);
    right(await time.start(sessionId: 's1', target: target, occurrenceId: 'a'));
    final open = right(await goals.occurrenceProgress(first.id, 'a'));
    expect(open.binding?.revision, 1);
    expect((open.progress as DurationProgress).value, Duration.zero);
    final second = right(
      await goals.revise(
        first,
        DurationGoalTarget(const Duration(minutes: 30)),
      ),
    );
    expect(
      right(await goals.occurrenceProgress(first.id, 'b')).target?.revision,
      2,
    );
    clock = clock.add(const Duration(minutes: 10));
    right(await time.pause('s1'));
    clock = clock.add(const Duration(minutes: 5));
    right(await time.resume('s1'));
    clock = clock.add(const Duration(minutes: 10));
    right(
      await time.switchTo(
        currentSessionId: 's1',
        newSessionId: 's2',
        target: target,
        occurrenceId: 'b',
      ),
    );
    clock = clock.add(const Duration(minutes: 15));
    right(await time.stop('s2'));
    final a = right(await goals.occurrenceProgress(first.id, 'a'));
    final b = right(await goals.occurrenceProgress(second.id, 'b'));
    expect(a.target, first);
    expect(b.target, second);
    expect((a.progress as DurationProgress).value, const Duration(minutes: 20));
    expect((b.progress as DurationProgress).value, const Duration(minutes: 15));
    expect(a.attained, true);
    expect(b.attained, false);
    expect(await bindingCount(), 2);
    expect(
      (await db
              .customSelect(
                "SELECT status FROM scheduled_occurrences WHERE id='a'",
              )
              .getSingle())
          .read<String>('status'),
      'planned',
    );
  });

  test('quantity uses the bound revision, exact deltas, corrections and zero-net protection', () async {
    await slots();
    final first = await quantity();
    final original = entry('q1', first, 'a', 1500);
    right(await goals.record(original));
    right(await goals.record(original));
    final second = right(
      await goals.revise(
        first,
        QuantityGoalTarget(minorUnits: 3000, unitId: 'pages'),
      ),
    );
    expect(
      (await goals.record(entry('stale-a', second, 'a', 1))).isLeft(),
      true,
    );
    expect(
      (await goals.record(entry('stale-b', first, 'b', 1))).isLeft(),
      true,
    );
    right(await goals.record(entry('q2', second, 'b', 1500)));
    right(
      await goals.record(entry('q3', first, 'a', -1500, correctionOf: 'q1')),
    );
    final a = right(await goals.occurrenceProgress(first.id, 'a'));
    final b = right(await goals.occurrenceProgress(first.id, 'b'));
    expect(a.binding?.revision, 1);
    expect(b.binding?.revision, 2);
    expect((a.progress as QuantityProgress).minorUnits, 0);
    expect((b.progress as QuantityProgress).minorUnits, 1500);
    expect(await bindingCount(), 2);
    expect(right(await goals.history(first.id)).length, 3);
  });

  test(
    'duration and quantity bind independently on the same occurrence',
    () async {
      await slots();
      final d = await duration(20);
      final q = await quantity();
      right(
        await time.recordManual(
          sessionId: 'manual',
          target: target,
          occurrenceId: 'a',
          from: clock,
          until: clock.add(const Duration(minutes: 15)),
        ),
      );
      expect(
        right(await goals.occurrenceProgress(d.id, 'a')).attribution,
        OccurrenceGoalAttribution.bound,
      );
      expect(
        right(await goals.occurrenceProgress(q.id, 'a')).attribution,
        OccurrenceGoalAttribution.preview,
      );
      final revised = right(
        await goals.revise(
          q,
          QuantityGoalTarget(minorUnits: 3000, unitId: 'pages'),
        ),
      );
      right(await goals.record(entry('quantity', revised, 'a', 2000)));
      expect(
        right(await goals.occurrenceProgress(q.id, 'a')).binding?.revision,
        2,
      );
      expect(
        right(await goals.occurrenceProgress(d.id, 'a')).binding?.revision,
        1,
      );
    },
  );

  test('late goal remains unresolved through new time and correction until explicit assignment', () async {
    await slots();
    right(
      await time.recordManual(
        sessionId: 'early',
        target: target,
        occurrenceId: 'a',
        from: clock,
        until: clock.add(const Duration(minutes: 40)),
      ),
    );
    final first = await duration(60);
    final second = right(
      await goals.revise(
        first,
        DurationGoalTarget(const Duration(minutes: 90)),
      ),
    );
    final unknown = right(await goals.occurrenceProgress(first.id, 'a'));
    expect(unknown.attribution, OccurrenceGoalAttribution.unresolved);
    expect(unknown.target, isNull);
    expect(unknown.attained, isNull);
    expect(
      (unknown.progress as DurationProgress).value,
      const Duration(minutes: 40),
    );
    expect((await goals.assignHistoricalTarget(first, 'b')).isLeft(), true);
    right(
      await time.recordManual(
        sessionId: 'late',
        target: target,
        occurrenceId: 'a',
        from: clock.add(const Duration(minutes: 40)),
        until: clock.add(const Duration(minutes: 50)),
      ),
    );
    final segment =
        (await db
                .customSelect(
                  "SELECT id FROM time_segments WHERE session_id='early'",
                )
                .getSingle())
            .read<String>('id');
    right(
      await time.correct(
        segmentId: segment,
        from: clock,
        until: clock.add(const Duration(minutes: 50)),
        reason: 'Corrected',
        expectedRevision: 0,
      ),
    );
    expect(
      right(await goals.occurrenceProgress(first.id, 'a')).attribution,
      OccurrenceGoalAttribution.unresolved,
    );
    final assigned = right(await goals.assignHistoricalTarget(first, 'a'));
    expect(
      assigned.binding?.source,
      OccurrenceGoalBindingSource.historicalAssignment,
    );
    expect(assigned.attained, true);
    expect(assigned.target, first);
    right(await goals.assignHistoricalTarget(first, 'a'));
    expect((await goals.assignHistoricalTarget(second, 'a')).isLeft(), true);
    expect(await bindingCount(), 1);
  });

  test(
    'first activity and binding roll back together on injected write failures',
    () async {
      await slots();
      final d = await duration(30);
      final q = await quantity();
      await db.customStatement(
        "CREATE TRIGGER reject_segment BEFORE INSERT ON time_segments BEGIN SELECT RAISE(ABORT,'test'); END",
      );
      expect(
        (await time.start(
          sessionId: 'failed',
          target: target,
          occurrenceId: 'a',
        )).isLeft(),
        true,
      );
      expect(
        (await time.recordManual(
          sessionId: 'failed-manual',
          target: target,
          occurrenceId: 'b',
          from: clock,
          until: clock.add(const Duration(minutes: 5)),
        )).isLeft(),
        true,
      );
      expect(await bindingCount(), 0);
      expect(right(await time.timers()), isEmpty);
      await db.customStatement('DROP TRIGGER reject_segment');
      await db.customStatement(
        "CREATE TRIGGER reject_quantity BEFORE INSERT ON goal_progress BEGIN SELECT RAISE(ABORT,'test'); END",
      );
      expect((await goals.record(entry('q', q, 'a', 1))).isLeft(), true);
      expect(await bindingCount(), 0);
      await db.customStatement('DROP TRIGGER reject_quantity');
      right(
        await time.start(sessionId: 'ok', target: target, occurrenceId: 'a'),
      );
      right(await goals.record(entry('q', q, 'b', 1)));
      expect(
        right(await goals.occurrenceProgress(d.id, 'a')).binding?.revision,
        1,
      );
      expect(await bindingCount(), 2);
    },
  );

  test('failed occurrence switch preserves the original active timer and its binding', () async {
    await slots();
    final d = await duration(30);
    right(
      await time.start(sessionId: 'running', target: target, occurrenceId: 'a'),
    );
    clock = clock.add(const Duration(minutes: 4));
    await db.customStatement(
      "UPDATE scheduled_occurrences SET status='cancelled' WHERE id='b'",
    );
    expect(
      (await time.switchTo(
        currentSessionId: 'running',
        newSessionId: 'bad',
        target: target,
        occurrenceId: 'b',
      )).isLeft(),
      true,
    );
    expect((await time.watchActive().first)?.id, 'running');
    expect(
      right(await goals.occurrenceProgress(d.id, 'a')).binding?.revision,
      1,
    );
    expect(await bindingCount(), 1);
  });

  test('wrong targets, cancelled and skipped slots reject new activity; completed allows late work', () async {
    await slots();
    final d = await duration(20);
    final q = await quantity();
    expect(
      (await time.start(
        sessionId: 'wrong',
        target: WorkTarget.subtask('child'),
        occurrenceId: 'a',
      )).isLeft(),
      true,
    );
    expect((await goals.occurrenceProgress(q.id, 'not-a-slot')).isLeft(), true);
    await db.customStatement(
      "UPDATE scheduled_occurrences SET status='cancelled' WHERE id='a'",
    );
    expect((await goals.record(entry('cancelled', q, 'a', 1))).isLeft(), true);
    expect(
      (await time.start(
        sessionId: 'cancelled',
        target: target,
        occurrenceId: 'a',
      )).isLeft(),
      true,
    );
    await db.customStatement(
      """INSERT INTO schedule_exceptions(schedule_id,nominal_key,owner_id,version,kind)
      SELECT schedule_id,nominal_key,owner_id,1,'skip' FROM scheduled_occurrences WHERE id='b'""",
    );
    expect((await goals.record(entry('skip', q, 'b', 1))).isLeft(), true);
    expect(
      (await time.recordManual(
        sessionId: 'skip',
        target: target,
        occurrenceId: 'b',
        from: clock,
        until: clock.add(const Duration(minutes: 1)),
      )).isLeft(),
      true,
    );
    expect(await bindingCount(), 0);
    await db.customStatement(
      "DELETE FROM schedule_exceptions WHERE kind='skip'",
    );
    right(await schedules.completeOccurrence('b'));
    right(
      await time.recordManual(
        sessionId: 'late',
        target: target,
        occurrenceId: 'b',
        from: clock,
        until: clock.add(const Duration(minutes: 20)),
      ),
    );
    expect(right(await goals.occurrenceProgress(d.id, 'b')).attained, true);
    expect(
      (await db
              .customSelect(
                "SELECT status FROM scheduled_occurrences WHERE id='b'",
              )
              .getSingle())
          .read<String>('status'),
      'completed',
    );
  });

  test(
    'competing goal revision and first quantity cannot choose stale authority',
    () async {
      await slots();
      final first = await quantity();
      // Both operations use the same SQLite transaction authority. Either
      // order is valid; the persisted binding must match the winning command.
      final revision = goals.revise(
        first,
        QuantityGoalTarget(minorUnits: 3000, unitId: 'pages'),
      );
      final recording = goals.record(entry('race', first, 'a', 100));
      final second = right(await revision);
      final result = await recording;
      if (result.isLeft()) {
        expect(await bindingCount(), 0);
        right(await goals.record(entry('race-new', second, 'a', 100)));
        expect(
          right(await goals.occurrenceProgress(first.id, 'a'))
              .binding
              ?.revision,
          2,
        );
      } else {
        expect(
          right(await goals.occurrenceProgress(first.id, 'a'))
              .binding
              ?.revision,
          1,
        );
      }
      expect(await bindingCount(), 1);
      expect(right(await goals.history(first.id)).length, 1);
    },
  );

  test('watcher emits committed preview revision and first binding without reading writes', () async {
    await slots();
    final q = await quantity();
    final seen = StreamIterator(goals.watchOccurrenceProgress(q.id, 'a'));
    try {
      expect(await seen.moveNext().timeout(const Duration(seconds: 5)), true);
      expect(seen.current.attribution, OccurrenceGoalAttribution.preview);
      final revised = right(
        await goals.revise(
          q,
          QuantityGoalTarget(minorUnits: 3000, unitId: 'pages'),
        ),
      );
      expect(await seen.moveNext().timeout(const Duration(seconds: 5)), true);
      expect(seen.current.target, revised);
      expect(await bindingCount(), 0);
      right(await goals.record(entry('record', revised, 'a', 3000)));
      expect(await seen.moveNext().timeout(const Duration(seconds: 5)), true);
      expect(seen.current.binding?.revision, 2);
      expect(seen.current.attained, true);
    } finally {
      await seen.cancel();
    }
  });
  test('native v6 migration preserves mixed quantity and duration history without invented targets', () async {
    final folder = await Directory.systemTemp.createTemp('zamaan-s8-v6-');
    final file = File('${folder.path}/v6.sqlite');
    ZamaanDatabase? migrated;
    DriftLocalIdentity? historicalIdentity;
    try {
      final raw = sqlite.sqlite3.open(file.path);
      try {
        raw.execute(await File('test/fixtures/schema_v6.sql').readAsString());
        raw.execute("""
          PRAGMA foreign_keys=ON;
          INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES ('owner','Local',0);
          INSERT INTO local_profile_selection(singleton_id,profile_id) VALUES (1,'owner');
          INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms)
            VALUES ('task','owner','Read',0,1,'medium','pending',0);
          INSERT INTO schedules VALUES ('series','owner','task',NULL,1);
          INSERT INTO schedule_revisions(schedule_id,owner_id,revision,calendar_code,anchor_date,shape,weekdays_mask,created_at_ms)
            VALUES ('series','owner',1,'gregorian','2030-01-02','date',0,0);
          INSERT INTO schedule_segments(schedule_id,revision,owner_id,origin_revision,active)
            VALUES ('series',1,'owner',1,1);
          INSERT INTO scheduled_occurrences(id,owner_id,schedule_id,schedule_revision,nominal_key,
            origin_revision,original_slot,shape,civil_day,status)
            VALUES ('slot','owner','series',1,'v1:1:gregorian:2030-01-02/date',1,'2030-01-02/date','date',21916,'planned');
          INSERT INTO quantity_units VALUES ('pages','owner','Pages',2);
          INSERT INTO task_goals VALUES ('q','owner','task',NULL,'quantity','occurrence',2);
          INSERT INTO goal_revisions VALUES ('q','owner',1,2000,'pages',0),('q','owner',2,3000,'pages',1);
          INSERT INTO goal_progress VALUES ('q1','owner','q',1,'slot',1000,NULL,10),('q2','owner','q',2,'slot',500,NULL,20);
          INSERT INTO task_goals VALUES ('d','owner','task',NULL,'duration','occurrence',1);
          INSERT INTO goal_revisions VALUES ('d','owner',1,60000,NULL,0);
          INSERT INTO time_sessions VALUES ('time','owner','task',NULL,'slot','stopped','manual',0);
          INSERT INTO time_segments VALUES ('segment','owner','time',0,60000);
          PRAGMA user_version=6;
        """);
      } finally {
        raw.close();
      }
      migrated = ZamaanDatabase(NativeDatabase(file));
      await migrated.initialize();
      expect(
        (await migrated.customSelect('PRAGMA user_version').getSingle())
            .data
            .values
            .single,
        10,
      );
      // Legacy v6 work has no deadline intent. Migration must not invent it.
      expect(
        await migrated.customSelect('SELECT * FROM work_deadlines').get(),
        isEmpty,
      );
      expect(
        await migrated.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
      historicalIdentity = DriftLocalIdentity(SqlStore(migrated));
      await historicalIdentity.load();
      final historic = DriftTaskGoalRepository(
        WorkRecordAccess(
          SqlStore(migrated),
          historicalIdentity,
          clock: () => clock,
        ),
      );
      final q = right(await historic.occurrenceProgress('q', 'slot'));
      final d = right(await historic.occurrenceProgress('d', 'slot'));
      expect(q.attribution, OccurrenceGoalAttribution.unresolved);
      expect(d.attribution, OccurrenceGoalAttribution.unresolved);
      expect((q.progress as QuantityProgress).minorUnits, 1500);
      expect(
        (d.progress as DurationProgress).value,
        const Duration(minutes: 1),
      );
      expect(q.attained, isNull);
      final revisions = right(await historic.revisions('q'));
      expect(
        (await historic.record(
          entry('new-before-assignment', revisions.last, 'slot', 1),
        )).isLeft(),
        true,
      );
      final chosen = right(
        await historic.assignHistoricalTarget(revisions.last, 'slot'),
      );
      expect(chosen.binding?.revision, 2);
      // Correction of a legacy entry keeps revision 1 even though attainment
      // is now explicitly assigned to revision 2.
      right(
        await historic.record(
          entry(
            'correction',
            revisions.first,
            'slot',
            -500,
            correctionOf: 'q1',
          ),
        ),
      );
      right(await historic.record(entry('new', revisions.last, 'slot', 2000)));
      expect(
        right(await historic.occurrenceProgress('q', 'slot')).attained,
        true,
      );
      expect(
        right(await historic.history('q'))
            .where((r) => r.goalRevision == 1)
            .length,
        2,
      );
      await historicalIdentity.dispose();
      historicalIdentity = null;
      await migrated.close();
      migrated = ZamaanDatabase(NativeDatabase(file));
      await migrated.initialize();
      historicalIdentity = DriftLocalIdentity(SqlStore(migrated));
      await historicalIdentity.load();
      final reopened = DriftTaskGoalRepository(
        WorkRecordAccess(SqlStore(migrated), historicalIdentity),
      );
      expect(
        right(await reopened.occurrenceProgress('q', 'slot')).binding?.revision,
        2,
      );
      expect(
        right(await reopened.occurrenceProgress('q', 'slot')).attained,
        true,
      );
      expect(
        right(await reopened.occurrenceProgress('d', 'slot')).attribution,
        OccurrenceGoalAttribution.unresolved,
      );
      expect(
        await migrated.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
    } finally {
      await historicalIdentity?.dispose();
      await migrated?.close();
      await folder.delete(recursive: true);
    }
  });

  test(
    'unexpected v7 binding object in a v6 store fails migration without reset',
    () async {
      final folder = await Directory.systemTemp.createTemp(
        'zamaan-s8-conflict-',
      );
      final file = File('${folder.path}/v6.sqlite');
      try {
        final raw = sqlite.sqlite3.open(file.path);
        try {
          raw.execute(await File('test/fixtures/schema_v6.sql').readAsString());
          raw.execute(
            "INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES ('owner','Local',0)",
          );
          raw.execute('CREATE TABLE occurrence_goal_bindings(unexpected TEXT)');
          raw.execute('PRAGMA user_version=6');
        } finally {
          raw.close();
        }
        final failed = ZamaanDatabase(NativeDatabase(file));
        try {
          await expectLater(failed.initialize(), throwsA(isA<StateError>()));
        } finally {
          await failed.close();
        }
        final reopened = sqlite.sqlite3.open(file.path);
        try {
          expect(
            reopened.select('PRAGMA user_version').single.values.single,
            6,
          );
          expect(
            reopened.select('SELECT id FROM local_profiles').single['id'],
            'owner',
          );
          expect(
            reopened
                .select('PRAGMA table_info(occurrence_goal_bindings)')
                .single['name'],
            'unexpected',
          );
        } finally {
          reopened.close();
        }
      } finally {
        await folder.delete(recursive: true);
      }
    },
  );

  test('overlap warnings remain visible and effective corrections keep their bucket', () async {
    await slots();
    final d = await duration(30);
    right(
      await time.recordManual(
        sessionId: 'one',
        target: target,
        occurrenceId: 'a',
        from: clock,
        until: clock.add(const Duration(minutes: 20)),
      ),
    );
    final overlap = right(
      await time.recordManual(
        sessionId: 'two',
        target: target,
        occurrenceId: 'b',
        from: clock.add(const Duration(minutes: 10)),
        until: clock.add(const Duration(minutes: 25)),
      ),
    );
    expect(overlap.overlappingSegmentIds, hasLength(1));
    final segment =
        (await db
                .customSelect(
                  "SELECT id FROM time_segments WHERE session_id='one'",
                )
                .getSingle())
            .read<String>('id');
    right(
      await time.correct(
        segmentId: segment,
        from: clock,
        until: clock.add(const Duration(minutes: 30)),
        reason: 'Corrected',
        expectedRevision: 0,
      ),
    );
    final a = right(await goals.occurrenceProgress(d.id, 'a'));
    final b = right(await goals.occurrenceProgress(d.id, 'b'));
    expect(a.attained, true);
    expect((a.progress as DurationProgress).value, const Duration(minutes: 30));
    expect((b.progress as DurationProgress).value, const Duration(minutes: 15));
    expect(a.binding?.revision, 1);
    expect(b.binding?.revision, 1);
    expect(
      (await db
              .customSelect(
                "SELECT occurrence_id FROM time_sessions WHERE id='one'",
              )
              .getSingle())
          .read<String>('occurrence_id'),
      'a',
    );
  });

  test(
    'retired occurrences and another profile cannot create or inspect bindings',
    () async {
      await slots();
      final q = await quantity();
      right(await goals.record(entry('owned', q, 'a', 1)));
      await db.customStatement(
        "UPDATE scheduled_occurrences SET retired=1 WHERE id='b'",
      );
      expect((await goals.record(entry('retired', q, 'b', 1))).isLeft(), true);
      expect(
        (await time.start(
          sessionId: 'retired',
          target: target,
          occurrenceId: 'b',
        )).isLeft(),
        true,
      );
      // Explicitly clear local selection, then create a different test profile.
      // This does not implement a production profile-switching workflow.
      await identity.setCurrentUser(null);
      right(
        await identity.createLocalUser(
          UserEntity.createLocal(displayName: 'Other'),
        ),
      );
      expect((await goals.occurrenceProgress(q.id, 'a')).isLeft(), true);
      expect((await goals.assignHistoricalTarget(q, 'a')).isLeft(), true);
      expect((await goals.record(entry('foreign', q, 'a', 1))).isLeft(), true);
      expect(await bindingCount(), 1);
    },
  );
}
