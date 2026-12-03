// Behavior verification for time history. Synthetic fixtures isolate rollback, mapping,
// integrity and lifecycle assertions from production data.
//
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/open_database_native.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_time_tracking_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_goal_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/work_record_access.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/presentation/history/time_history_cubit.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';

/// Unwraps test success and throws on unexpected failure, preventing silent fallback
/// assertions.
T right<T>(EResult<T> result) =>
    result.fold((f) => throw StateError(f.message), (value) => value);

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
  // Arrange only synthetic records/connections. Assertions below exercise the
  // named success/failure scenarios; teardown must never remove live user data.
  late ZamaanDatabase db;
  late DriftLocalIdentity identity;
  late DriftTimeTrackingRepository time;
  late DriftTaskGoalRepository goals;
  final clock = DateTime.utc(2026, 12, 3, 12);
  final start = DateTime.utc(2026, 12, 2, 8);
  final task = WorkTarget.task('task');
  final child = WorkTarget.subtask('child');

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
    final access = WorkRecordAccess(SqlStore(db), identity, clock: () => clock);
    time = DriftTimeTrackingRepository(access);
    goals = DriftTaskGoalRepository(access);
  }

  setUp(() => connect(ZamaanDatabase(NativeDatabase.memory())));
  tearDown(() async {
    await identity.dispose();
    await db.close();
  });

  test(
    'manual target and standalone histories are isolated and reactive',
    () async {
      final parentUpdate = time
          .watchHistory(target: task)
          .firstWhere((rows) => rows.length == 1);
      right(
        await time.recordManual(
          sessionId: 'parent',
          target: task,
          from: start,
          until: start.add(const Duration(hours: 1)),
        ),
      );
      expect((await parentUpdate).single.target, task);
      right(
        await time.recordManual(
          sessionId: 'child',
          target: child,
          from: start,
          until: start.add(const Duration(minutes: 10)),
        ),
      );
      right(
        await time.recordManual(
          sessionId: 'free',
          from: start,
          until: start.add(const Duration(minutes: 30)),
        ),
      );
      final all = await time.watchHistory().first;
      expect(all.length, 3);
      expect(
        all.singleWhere((e) => e.original.sessionId == 'free').target,
        isNull,
      );
      expect(
        (await time.watchHistory(target: task).first).single.original.sessionId,
        'parent',
      );
      expect(
        (await time.watchHistory(target: child).first).single.targetLabel,
        'Read / Chapter',
      );
      expect(
        right(await time.recordedDuration(task)),
        const Duration(hours: 1),
      );
      expect(
        right(await time.recordedDuration(child)),
        const Duration(minutes: 10),
      );
    },
  );

  test('invalid intervals, associations and fractional-millisecond zero intervals are rejected', () async {
    for (final end in [
      start,
      start.subtract(const Duration(seconds: 1)),
      start.add(const Duration(microseconds: 1)),
    ]) {
      expect(
        (await time.recordManual(
          sessionId: 'bad',
          from: start,
          until: end,
        )).isLeft(),
        isTrue,
      );
    }
    expect(
      (await time.recordManual(
        sessionId: 'bad',
        occurrenceId: 'missing',
        from: start,
        until: start.add(const Duration(minutes: 1)),
      )).isLeft(),
      isTrue,
    );
    expect(
      (await time.recordManual(
        sessionId: 'bad',
        target: WorkTarget.task('missing'),
        from: start,
        until: start.add(const Duration(minutes: 1)),
      )).isLeft(),
      isTrue,
    );
    expect(await time.watchHistory().first, isEmpty);
    expect(await db.select(db.timeSessions).get(), isEmpty);
  });

  test('overlaps are allowed across standalone and task records while timer uniqueness is preserved', () async {
    right(
      await time.recordManual(
        sessionId: 'base',
        target: task,
        from: start,
        until: start.add(const Duration(hours: 1)),
      ),
    );
    final base = (await time.watchHistory().first).single;
    final overlap = right(
      await time.recordManual(
        sessionId: 'overlap',
        from: start.add(const Duration(minutes: 10)),
        until: start.add(const Duration(minutes: 20)),
      ),
    );
    expect(overlap.overlappingSegmentIds, [base.original.id]);
    final adjacent = right(
      await time.recordManual(
        sessionId: 'adjacent',
        target: child,
        from: start.add(const Duration(hours: 1)),
        until: start.add(const Duration(hours: 2)),
      ),
    );
    expect(adjacent.overlappingSegmentIds, isEmpty);
    right(await time.start(sessionId: 'running', target: task));
    final running = (await time.watchHistory(target: task).first).singleWhere(
      (e) => e.state == TimerSessionState.running,
    );
    expect(
      (await time.correct(
        segmentId: running.original.id,
        from: start,
        until: clock,
        reason: 'Blocked',
      )).isLeft(),
      isTrue,
    );
    right(
      await time.recordManual(
        sessionId: 'during-timer',
        from: clock.subtract(const Duration(minutes: 1)),
        until: clock.add(const Duration(minutes: 1)),
      ),
    );
    expect((await time.watchActive().first)!.id, 'running');
    expect(
      (await time.start(sessionId: 'second', target: child)).isLeft(),
      isTrue,
    );
  });

  test('corrections retain originals and all revisions and update duration goal progress', () async {
    final goal = right(
      await goals.create(
        id: 'goal',
        target: task,
        scope: TaskGoalScope.cumulative,
        value: DurationGoalTarget(const Duration(minutes: 30)),
      ),
    );
    right(
      await time.recordManual(
        sessionId: 'manual',
        target: task,
        from: start,
        until: start.add(const Duration(hours: 1)),
      ),
    );
    final original = (await time.watchHistory(target: task).first).single;
    final changed = goals
        .watchProgress(goal)
        .firstWhere(
          (p) =>
              p is DurationProgress && p.value == const Duration(minutes: 20),
        );
    right(
      await time.correct(
        segmentId: original.original.id,
        from: start,
        until: start.add(const Duration(minutes: 20)),
        reason: 'Correct end',
        expectedRevision: 0,
      ),
    );
    await changed;
    right(
      await time.correct(
        segmentId: original.original.id,
        from: start,
        until: start.add(const Duration(minutes: 40)),
        reason: 'Second review',
        expectedRevision: 1,
      ),
    );
    final revised = (await time.watchHistory(target: task).first).single;
    expect(revised.original, original.original);
    expect(revised.corrections.map((c) => c.reason), [
      'Correct end',
      'Second review',
    ]);
    expect(revised.duration, const Duration(minutes: 40));
    expect(
      (await time.correct(
        segmentId: original.original.id,
        from: start,
        until: clock,
        reason: 'Stale',
        expectedRevision: 0,
      )).isLeft(),
      isTrue,
    );
    expect(
      (await time.correct(
        segmentId: original.original.id,
        from: start,
        until: clock,
        reason: ' ',
      )).isLeft(),
      isTrue,
    );
    expect(
      (await db
              .customSelect("SELECT status_code FROM tasks WHERE id='task'")
              .getSingle())
          .read<String>('status_code'),
      'pending',
    );
    expect(
      (await time.watchHistory(target: task).first).single.corrections.length,
      2,
    );
  });

  test(
    'cross-owner history, overlap information and corrections stay isolated',
    () async {
      await db.customStatement(
        "INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES ('other','Other',0)",
      );
      await db.customStatement(
        "INSERT INTO time_sessions VALUES ('foreign','other',NULL,NULL,NULL,'stopped','manual',0)",
      );
      await db.customStatement(
        "INSERT INTO time_segments VALUES ('foreign-segment','other','foreign',?,?)",
        [start.millisecondsSinceEpoch, clock.millisecondsSinceEpoch],
      );
      final result = right(
        await time.recordManual(sessionId: 'local', from: start, until: clock),
      );
      expect(result.overlappingSegmentIds, isEmpty);
      expect(
        (await time.watchHistory().first).single.original.sessionId,
        'local',
      );
      expect(
        (await time.correct(
          segmentId: 'foreign-segment',
          from: start,
          until: clock,
          reason: 'Foreign edit',
        )).isLeft(),
        isTrue,
      );
    },
  );

  test('failed manual writes and corrections roll back without reactive phantom history', () async {
    final emissions = <List<TimeHistoryEntry>>[];
    final subscription = time.watchHistory().listen(emissions.add);
    addTearDown(subscription.cancel);
    await time.watchHistory().first;
    await db.customStatement(
      "CREATE TEMP TRIGGER fail_segment BEFORE INSERT ON time_segments BEGIN SELECT RAISE(ABORT,'Injected failure'); END",
    );
    expect(
      (await time.recordManual(
        sessionId: 'rolled-back',
        from: start,
        until: clock,
      )).isLeft(),
      isTrue,
    );
    expect(await db.select(db.timeSessions).get(), isEmpty);
    await db.customStatement('DROP TRIGGER fail_segment');
    right(
      await time.recordManual(sessionId: 'saved', from: start, until: clock),
    );
    final saved = (await time.watchHistory().first).single;
    await db.customStatement(
      "CREATE TEMP TRIGGER fail_correction BEFORE INSERT ON time_corrections BEGIN SELECT RAISE(ABORT,'Injected failure'); END",
    );
    expect(
      (await time.correct(
        segmentId: saved.original.id,
        from: start,
        until: start.add(const Duration(minutes: 1)),
        reason: 'Failed',
      )).isLeft(),
      isTrue,
    );
    final unchanged = (await time.watchHistory().first).single;
    expect(unchanged.corrections, isEmpty);
    expect(unchanged.original, saved.original);
    expect(
      emissions
          .expand((rows) => rows)
          .any((e) => e.original.sessionId == 'rolled-back'),
      isFalse,
    );
  });

  test('history Cubit preserves save errors and prevents duplicate in-flight entries', () async {
    final cubit = TimeHistoryCubit(repository: time);
    addTearDown(cubit.close);
    await cubit.stream.firstWhere((s) => !s.loading);
    expect(await cubit.save(from: start, until: start), isFalse);
    expect(cubit.state.error, isNotNull);
    final saving = cubit.save(from: start, until: clock);
    expect(await cubit.save(from: start, until: clock), isFalse);
    expect(await saving, isTrue);
    if (cubit.state.entries.isEmpty) {
      await cubit.stream.firstWhere((s) => s.entries.isNotEmpty);
    }
    expect(cubit.state.entries.length, 1);
    expect(cubit.state.error, isNull);
  });

  test(
    'standalone history and correction chain survive native database reopening',
    () async {
      await identity.dispose();
      await db.close();
      final folder = await Directory.systemTemp.createTemp(
        'zamaan-history-reopen-',
      );
      final file = File('${folder.path}/history.sqlite');
      try {
        await connect(ZamaanDatabase(openNativeDatabase(file)));
        right(
          await time.recordManual(
            sessionId: 'standalone',
            from: start,
            until: clock,
          ),
        );
        final original = (await time.watchHistory().first).single;
        right(
          await time.correct(
            segmentId: original.original.id,
            from: start,
            until: start.add(const Duration(minutes: 15)),
            reason: 'Saved review',
          ),
        );
        await identity.dispose();
        await db.close();
        await connect(ZamaanDatabase(openNativeDatabase(file)), seed: false);
        final recovered = (await time.watchHistory().first).single;
        expect(recovered.target, isNull);
        expect(recovered.original, original.original);
        expect(recovered.corrections.single.reason, 'Saved review');
        expect(recovered.duration, const Duration(minutes: 15));
      } finally {
        await identity.dispose();
        await db.close();
        await folder.delete(recursive: true);
        // The suite teardown owns an open replacement connection.
        await connect(ZamaanDatabase(NativeDatabase.memory()));
      }
    },
  );
}
