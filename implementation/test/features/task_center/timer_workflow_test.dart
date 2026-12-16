// Timer behavior is exercised on synthetic SQLite with deterministic wall and
// monotonic clocks; no live application or Hive database is opened.
import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/data/database/open_database_native.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_goal_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_time_tracking_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/work_record_access.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/timer_cubit.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';

/// Fails immediately on an unexpected repository error instead of hiding it in
/// fallback fixture data that could make an integrity assertion pass falsely.
T right<T>(EResult<T> result) =>
    result.fold((failure) => throw failure, (value) => value);

/// Adds controllable latency/read failures around the real transactional store.
/// The test never replaces the mutation implementation with a mock success.
class ControlledTimerRepository extends DriftTimeTrackingRepository {
  /// Uses the real store and ownership/clock dependencies from [access]; only
  /// latency and error delivery are controlled by the scenarios below.
  ControlledTimerRepository(super.access);

  /// Injected observation errors used to verify command locking during failure.
  final errors = StreamController<Object>.broadcast(sync: true);

  /// Holds a pause command before its real transaction begins.
  Completer<void>? release;

  /// Indicates that the held command has actually entered its asynchronous body.
  final entered = Completer<void>();

  /// Throws after latency to exercise unexpected-error recovery without a write.
  bool throwOnPause = false;

  @override
  Stream<List<TimerSnapshot>> watchTimers() => Stream.multi((sink) {
    final data = super.watchTimers().listen(sink.add, onError: sink.addError);
    final error = errors.stream.listen(sink.addError);
    sink.onCancel = () => Future.wait([data.cancel(), error.cancel()]);
  });

  @override
  /// Delays the real checked transition, retaining the decision-time clock guard.
  EResultFuture<void> pause(String id, {TimerClockGuard? clockGuard}) async {
    if (!entered.isCompleted) entered.complete();
    if (release != null) await release!.future;
    if (throwOnPause) throw StateError('Injected transport failure');
    return super.pause(id, clockGuard: clockGuard);
  }
}

/// Registers lifecycle, concurrency, integrity and native-recovery scenarios.
void main() {
  late ZamaanDatabase db;
  late DriftLocalIdentity identity;
  late WorkRecordAccess access;
  late DriftTimeTrackingRepository time;
  late DriftTaskGoalRepository goals;
  late DateTime wall;
  late Duration monotonic;
  final task = WorkTarget.task('task');
  final child = WorkTarget.subtask('child');

  /// Opens a suite-owned executor and optionally seeds independent target rows.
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
    access = WorkRecordAccess(SqlStore(db), identity, clock: () => wall);
    time = DriftTimeTrackingRepository(access);
    goals = DriftTaskGoalRepository(access);
  }

  /// Constructs the shared controller using clocks advanced only by the test.
  Future<TimerCubit> controller([
    DriftTimeTrackingRepository? repository,
  ]) async {
    final cubit = TimerCubit(
      repository ?? time,
      wallClock: () => wall,
      monotonicClock: () => monotonic,
    );
    if (!cubit.state.ready) await cubit.stream.firstWhere((s) => s.ready);
    return cubit;
  }

  /// Advances both clocks consistently; paused intervals still must not count.
  void advance(Duration elapsed) {
    wall = wall.add(elapsed);
    monotonic += elapsed;
  }

  setUp(() async {
    wall = DateTime.utc(2026, 12, 3, 10);
    monotonic = Duration.zero;
    await connect(ZamaanDatabase(NativeDatabase.memory()));
  });
  tearDown(() async {
    await identity.dispose();
    await db.close();
  });

  test('pause/resume excludes paused time and closed segments update history/goals', () async {
    final goal = right(
      await goals.create(
        id: 'goal',
        target: task,
        scope: TaskGoalScope.cumulative,
        value: DurationGoalTarget(const Duration(minutes: 2)),
      ),
    );
    final cubit = await controller();
    addTearDown(cubit.close);
    expect(await cubit.start(task), isTrue);
    final id = cubit.state.active!.id;
    advance(const Duration(minutes: 3));
    expect(await cubit.refresh(), isTrue);
    expect(cubit.state.elapsed, const Duration(minutes: 3));
    expect(
      (right(await goals.progress(goal)) as DurationProgress).value,
      Duration.zero,
    );
    final progress = goals
        .watchProgress(goal)
        .firstWhere(
          (p) => p is DurationProgress && p.value == const Duration(minutes: 3),
        );
    expect(await cubit.pause(id), isTrue);
    await progress;
    advance(const Duration(hours: 2));
    expect(await cubit.refresh(), isTrue);
    expect(cubit.state.timers.single.recorded, const Duration(minutes: 3));
    expect(await cubit.resume(id), isTrue);
    advance(const Duration(minutes: 2));
    expect(await cubit.stop(id), isTrue);
    expect(cubit.state.timers, isEmpty);
    expect(
      right(await time.recordedDuration(task)),
      const Duration(minutes: 5),
    );
    expect((await time.watchHistory(target: task).first).length, 2);
    expect(
      (await db
              .customSelect("SELECT status_code FROM tasks WHERE id='task'")
              .getSingle())
          .read<String>('status_code'),
      'pending',
    );
  });

  test('concurrent starts, duplicate transitions and explicit cross-target resume preserve one runner', () async {
    final starts = await Future.wait([
      time.start(sessionId: 'a', target: task),
      time.start(sessionId: 'b', target: child),
    ]);
    expect(starts.where((r) => r.isRight()).length, 1);
    final active = (await time.watchActive().first)!;
    await Future.wait([time.pause(active.id), time.pause(active.id)]);
    await Future.wait([time.resume(active.id), time.resume(active.id)]);
    expect((right(await time.history(active.target))).length, 2);
    final nextTarget = active.target == task ? child : task;
    advance(const Duration(minutes: 1));
    right(
      await time.switchTo(
        currentSessionId: active.id,
        newSessionId: 'next',
        target: nextTarget,
      ),
    );
    expect((await time.resume(active.id)).isLeft(), isTrue);
    advance(const Duration(minutes: 1));
    right(await time.resume(active.id, switchingFromSessionId: 'next'));
    expect((await time.watchActive().first)!.id, active.id);
    expect(
      right(await time.timers())
          .where((t) => t.session.state == TimerSessionState.paused)
          .single
          .session
          .id,
      'next',
    );
    right(await time.stop(active.id));
    right(await time.stop(active.id));
    expect((await time.resume(active.id)).isLeft(), isTrue);
  });

  test(
    'failed switch/resume rolls back both states and segment boundaries',
    () async {
      right(await time.start(sessionId: 'a', target: task));
      advance(const Duration(minutes: 1));
      right(
        await time.switchTo(
          currentSessionId: 'a',
          newSessionId: 'b',
          target: child,
        ),
      );
      final before = right(await time.timers());
      final observed = <List<TimerSnapshot>>[];
      final subscription = time.watchTimers().listen(observed.add);
      addTearDown(subscription.cancel);
      await time.watchTimers().first;
      await db.customStatement(
        "CREATE TEMP TRIGGER fail_segment BEFORE INSERT ON time_segments BEGIN SELECT RAISE(ABORT,'Injected failure'); END",
      );
      expect(
        (await time.resume('a', switchingFromSessionId: 'b')).isLeft(),
        isTrue,
      );
      expect(
        (await time.switchTo(
          currentSessionId: 'b',
          newSessionId: 'c',
          target: task,
        )).isLeft(),
        isTrue,
      );
      expect(right(await time.timers()), before);
      expect(
        observed.expand((s) => s).any((t) => t.session.id == 'c'),
        isFalse,
      );
      expect((await time.watchActive().first)!.id, 'b');
    },
  );

  test('reused manual/paused identities cannot falsely report a successful start or switch', () async {
    right(
      await time.recordManual(
        sessionId: 'manual',
        target: task,
        from: wall.subtract(const Duration(minutes: 2)),
        until: wall,
      ),
    );
    expect(
      (await time.start(sessionId: 'manual', target: task)).isLeft(),
      isTrue,
    );
    right(await time.start(sessionId: 'a', target: task));
    right(
      await time.switchTo(
        currentSessionId: 'a',
        newSessionId: 'b',
        target: child,
      ),
    );
    expect(
      (await time.switchTo(
        currentSessionId: 'b',
        newSessionId: 'a',
        target: task,
      )).isLeft(),
      isTrue,
    );
    expect((await time.watchActive().first)!.id, 'b');
    // A replay of the actual committed switch remains harmless.
    right(
      await time.switchTo(
        currentSessionId: 'a',
        newSessionId: 'b',
        target: child,
      ),
    );
    expect(right(await time.history(child)).length, 1);
  });

  test('stale confirmation and duplicate UI submissions never replace another runner', () async {
    final cubit = await controller();
    addTearDown(cubit.close);
    final first = cubit.start(task);
    expect(await cubit.start(child), isFalse);
    expect(await first, isTrue);
    final id = cubit.state.active!.id;
    expect(await cubit.start(task), isTrue);
    expect(await cubit.start(child), isFalse);
    expect(await cubit.start(child, switchFromSessionId: 'stale'), isFalse);
    expect(cubit.state.active!.id, id);
    expect(await cubit.start(child, switchFromSessionId: id), isTrue);
    final next = cubit.state.active!.id;
    expect(await cubit.resume(id, switchFromSessionId: 'stale'), isFalse);
    expect(await cubit.resume(id, switchFromSessionId: next), isTrue);
    expect(right(await time.history(task)).length, 2);
  });

  // A rewind after pause must not create another overlapping original interval.
  // The exact previous closing boundary is allowed (half-open intervals).
  test(
    'resume rejects clock reversal and allows the exact previous end',
    () async {
      right(await time.start(sessionId: 'rewind', target: task));
      advance(const Duration(hours: 1));
      right(await time.pause('rewind'));
      final before = right(await time.history(task));
      final end = wall;
      wall = wall.subtract(const Duration(minutes: 30));
      expect((await time.resume('rewind')).isLeft(), isTrue);
      expect(right(await time.history(task)), before);
      expect((await time.watchActive().first), isNull);
      expect(
        right(await time.recordedDuration(task)),
        const Duration(hours: 1),
      );
      wall = end;
      right(await time.resume('rewind'));
      advance(const Duration(minutes: 15));
      right(await time.stop('rewind'));
      expect(
        right(await time.recordedDuration(task)),
        const Duration(minutes: 75),
      );
    },
  );

  // A rejected resume must leave the independently running timer and its
  // open segment untouched, even when its own wall boundary would be valid.
  test('rewound resume switch preserves the other runner atomically', () async {
    right(await time.start(sessionId: 'a', target: task));
    advance(const Duration(hours: 1));
    right(await time.pause('a'));
    wall = wall.subtract(const Duration(minutes: 30));
    right(await time.start(sessionId: 'b', target: child));
    advance(const Duration(minutes: 5));
    final before = right(await time.timers());
    final taskHistory = right(await time.history(task));
    final childHistory = right(await time.history(child));
    expect(
      (await time.resume('a', switchingFromSessionId: 'b')).isLeft(),
      isTrue,
    );
    expect(right(await time.timers()), before);
    expect(right(await time.history(task)), taskHistory);
    expect(right(await time.history(child)), childHistory);
    expect((await time.watchActive().first)!.id, 'b');
  });

  // Synthetic legacy data can have overlapping original intervals. No migration
  // or ordinary resume may delete or change those records. The latest end,
  // rather than the most recently started row, determines the new fence.
  test(
    'legacy overlap is preserved and the greatest original end is the fence',
    () async {
      right(await time.start(sessionId: 'legacy', target: task));
      final start = wall;
      advance(const Duration(hours: 2));
      right(await time.pause('legacy'));
      final latestEnd = wall;
      await db.customStatement('INSERT INTO time_segments VALUES (?,?,?,?,?)', [
        'legacy-overlap',
        identity.userId,
        'legacy',
        start.add(const Duration(minutes: 30)).millisecondsSinceEpoch,
        start.add(const Duration(hours: 1)).millisecondsSinceEpoch,
      ]);
      final before = right(await time.history(task));
      wall = start.add(const Duration(minutes: 90));
      expect((await time.resume('legacy')).isLeft(), isTrue);
      expect(right(await time.history(task)), before);
      wall = latestEnd;
      right(await time.resume('legacy'));
      right(await time.stop('legacy'));
      expect(
        right(await time.recordedDuration(task)),
        const Duration(minutes: 150),
      );
      expect(right(await time.history(task)), containsAll(before));
    },
  );

  // A fresh controller can observe an open segment whose UTC start is ahead
  // of the current wall clock. It must not expose negative live credit or
  // mutate the saved interval merely by reading it.
  test('recovered future open boundary exposes only saved duration', () async {
    right(await time.start(sessionId: 'recovered', target: task));
    advance(const Duration(minutes: 10));
    right(await time.pause('recovered'));
    advance(const Duration(minutes: 2));
    right(await time.resume('recovered'));
    final before = right(await time.history(task));
    wall = wall.subtract(const Duration(minutes: 20));
    final cubit = await controller();
    addTearDown(cubit.close);
    expect(cubit.state.clockIssue, isTrue);
    expect(cubit.state.elapsed, const Duration(minutes: 10));
    expect(await cubit.stop('recovered'), isFalse);
    expect(right(await time.history(task)), before);
    expect(
      right(await time.recordedDuration(task)),
      const Duration(minutes: 10),
    );
  });

  test(
    'monotonic display detects clock divergence without rewriting time',
    () async {
      final cubit = await controller();
      addTearDown(cubit.close);
      await cubit.start(task);
      final id = cubit.state.active!.id;
      advance(const Duration(minutes: 5));
      await cubit.refresh();
      expect(cubit.state.elapsed, const Duration(minutes: 5));
      wall = wall.subtract(const Duration(minutes: 1));
      await cubit.refresh();
      expect(cubit.state.clockIssue, isTrue);
      expect(cubit.state.elapsed, Duration.zero);
      expect(await cubit.pause(id), isFalse);
      expect((await time.watchActive().first)!.id, id);
      expect(right(await time.recordedDuration(task)), Duration.zero);
      // Rechecking an unchanged anomalous clock cannot release the runner.
      final segmentId = cubit.state.timers.single.openSegmentId;
      expect(await cubit.recheckClock(), isFalse);
      expect(cubit.state.clockIssue, isTrue);
      expect(cubit.state.elapsed, Duration.zero);
      // Restoring the clock reuses the same observation and anchor, without
      // granting credit through a guessed historical correction.
      wall = wall.add(const Duration(minutes: 1));
      expect(await cubit.recheckClock(), isTrue);
      expect(cubit.state.ready, isTrue);
      expect(cubit.state.clockIssue, isFalse);
      expect(cubit.state.error, isNull);
      expect(cubit.state.timers.single.openSegmentId, segmentId);
      expect(cubit.state.elapsed, const Duration(minutes: 5));
      expect(right(await time.recordedDuration(task)), Duration.zero);
      expect(await cubit.stop(id), isTrue);
      expect(
        right(await time.recordedDuration(task)),
        const Duration(minutes: 5),
      );
    },
  );

  // Anomaly evidence remains an owned, durable blocker after closing the
  // controller; a new monotonic anchor cannot automatically clear it.
  test('durable clock review survives controller replacement and explicit zero-credit close', () async {
    final first = await controller();
    expect(await first.start(task), isTrue);
    final id = first.state.active!.id;
    advance(const Duration(minutes: 4));
    expect(await first.pause(id), isTrue);
    advance(const Duration(minutes: 1));
    expect(await first.resume(id), isTrue);
    wall = wall.add(const Duration(hours: 2));
    await first.refresh();
    expect(first.state.clockIssue, isTrue);
    expect(await first.stop(id), isFalse);
    await first.close();
    final blocked = right(await time.timers()).single;
    expect(blocked.clockReviewId, isNotNull);
    expect((await time.stop(id)).isLeft(), isTrue);
    final second = await controller();
    addTearDown(second.close);
    expect(second.state.clockIssue, isTrue);
    expect(await second.recheckClock(), isFalse);
    expect(
      await second.resolveUncertainInterval(
        segmentId: blocked.openSegmentId!,
        eventId: 'stale',
      ),
      isFalse,
    );
    expect(
      await second.resolveUncertainInterval(
        segmentId: blocked.openSegmentId!,
        eventId: blocked.clockReviewId!,
      ),
      isTrue,
    );
    expect(
      right(await time.recordedDuration(task)),
      const Duration(minutes: 4),
    );
    final history = await time.watchHistory(target: task).first;
    final closed = history.singleWhere(
      (r) => r.original.id == blocked.openSegmentId,
    );
    expect(closed.duration, Duration.zero);
    expect(
      closed.clockEvents.any(
        (e) => e.resolution == TimerClockResolution.discarded,
      ),
      isTrue,
    );
    expect(
      closed.clockEvents.any(
        (e) => e.kind == TimerClockEventKind.reconstructed,
      ),
      isTrue,
    );
  });

  // The actual transaction boundary is sampled after a held command is released.
  // The rejected pause cannot commit a forward jump, even when the previous
  // presentation sample was consistent.
  test('clock changes during held command are rejected and retained', () async {
    final controlled = ControlledTimerRepository(access);
    addTearDown(controlled.errors.close);
    final cubit = await controller(controlled);
    addTearDown(cubit.close);
    expect(await cubit.start(task), isTrue);
    final id = cubit.state.active!.id;
    controlled.release = Completer<void>();
    final pending = cubit.pause(id);
    await controlled.entered.future;
    wall = wall.add(const Duration(hours: 3));
    controlled.release!.complete();
    expect(await pending, isFalse);
    final snapshot = right(await time.timers()).single;
    expect(snapshot.clockReviewId, isNotNull);
    expect(snapshot.recorded, Duration.zero);
    expect((await time.stop(id)).isLeft(), isTrue);
  });

  // Resolution is a single transaction over the event and the original segment.
  // A stale token or injected write fault must leave the running timer intact.
  test(
    'confirmed clock resolution validates token and rolls back as a unit',
    () async {
      right(await time.start(sessionId: 'review', target: task));
      final snapshot = right(await time.timers()).single;
      final segmentId = snapshot.openSegmentId!;
      final event = TimerClockEvent(
        id: 'evidence',
        segmentId: segmentId,
        kind: TimerClockEventKind.anomaly,
        observedAt: wall.add(const Duration(hours: 1)),
        expectedAt: wall,
      );
      expect(right(await time.recordClockEvent(event)), 'evidence');
      expect(right(await time.recordClockEvent(event)), 'evidence');
      final end = wall.add(const Duration(minutes: 3));
      expect(
        (await time.resolveClockEvent(
          eventId: 'stale',
          segmentId: segmentId,
          resolution: TimerClockResolution.confirmed,
          confirmedEnd: end,
          reason: 'Reviewed',
        )).isLeft(),
        isTrue,
      );
      await db.customStatement(
        "CREATE TEMP TRIGGER fail_review BEFORE UPDATE ON timer_clock_events BEGIN SELECT RAISE(ABORT,'Injected failure'); END",
      );
      expect(
        (await time.resolveClockEvent(
          eventId: 'evidence',
          segmentId: segmentId,
          resolution: TimerClockResolution.confirmed,
          confirmedEnd: end,
          reason: 'Reviewed',
        )).isLeft(),
        isTrue,
      );
      expect(right(await time.timers()).single.clockReviewId, 'evidence');
      expect(right(await time.recordedDuration(task)), Duration.zero);
      await db.customStatement('DROP TRIGGER fail_review');
      right(
        await time.resolveClockEvent(
          eventId: 'evidence',
          segmentId: segmentId,
          resolution: TimerClockResolution.confirmed,
          confirmedEnd: end,
          reason: 'Reviewed',
        ),
      );
      expect(
        right(await time.recordedDuration(task)),
        const Duration(minutes: 3),
      );
      final record = (await time.watchHistory(target: task).first).single;
      expect(record.original.id, segmentId);
      expect(record.clockEvents.single.reason, 'Reviewed');
      expect(
        record.clockEvents.single.resolution,
        TimerClockResolution.confirmed,
      );
      expect(record.clockEvents.single.creditedEnd, end);
    },
  );

  test('stream failure cannot unlock a held command and close drains its atomic write', () async {
    final controlled = ControlledTimerRepository(access);
    addTearDown(controlled.errors.close);
    final cubit = await controller(controlled);
    await cubit.start(task);
    final id = cubit.state.active!.id;
    controlled.release = Completer<void>();
    final pending = cubit.pause(id);
    await controlled.entered.future;
    final failure = cubit.stream.firstWhere((s) => s.error != null);
    controlled.errors.add(StateError('Injected read failure'));
    await failure;
    expect(cubit.state.busy, isTrue);
    expect(await cubit.start(child), isFalse);
    final closing = cubit.close();
    controlled.release!.complete();
    await pending;
    await closing;
    expect(cubit.isClosed, isTrue);
    expect(
      right(await time.timers()).single.session.state,
      TimerSessionState.paused,
    );
  });

  test('unexpected command exception requires reload and recovers without resetting data', () async {
    final controlled = ControlledTimerRepository(access);
    addTearDown(controlled.errors.close);
    final cubit = await controller(controlled);
    addTearDown(cubit.close);
    await cubit.start(task);
    final id = cubit.state.active!.id;
    controlled.throwOnPause = true;
    expect(await cubit.pause(id), isFalse);
    expect(cubit.state.busy, isFalse);
    expect(cubit.state.ready, isFalse);
    expect(await cubit.stop(id), isFalse);
    controlled.throwOnPause = false;
    expect(await cubit.refresh(), isTrue);
    expect(cubit.state.active!.id, id);
    expect(await cubit.pause(id), isTrue);
  });

  test(
    'foreign timers are not exposed or mutable through any transition',
    () async {
      await db.customStatement(
        "INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES ('other','Other',0)",
      );
      await db.customStatement(
        "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('foreign-task','other','Other',0,1,'medium','pending',0)",
      );
      await db.customStatement(
        "INSERT INTO time_sessions VALUES ('foreign','other','foreign-task',NULL,NULL,'paused','timer',0)",
      );
      expect(right(await time.timers()), isEmpty);
      expect((await time.resume('foreign')).isLeft(), isTrue);
      expect((await time.stop('foreign')).isLeft(), isTrue);
      expect((await time.pause('foreign')).isLeft(), isTrue);
    },
  );

  test('running and paused sessions recover after native close/reopen without counting the pause', () async {
    await identity.dispose();
    await db.close();
    final directory = await Directory.systemTemp.createTemp(
      'zamaan-timer-recovery-',
    );
    final file = File('${directory.path}/timers.sqlite');
    try {
      await connect(ZamaanDatabase(openNativeDatabase(file)));
      right(await time.start(sessionId: 'a', target: task));
      advance(const Duration(minutes: 2));
      right(
        await time.switchTo(
          currentSessionId: 'a',
          newSessionId: 'b',
          target: child,
        ),
      );
      advance(const Duration(minutes: 3));
      await identity.dispose();
      await db.close();
      await connect(ZamaanDatabase(openNativeDatabase(file)), seed: false);
      final cubit = await controller();
      try {
        expect(cubit.state.active!.id, 'b');
        expect(cubit.state.elapsed, const Duration(minutes: 3));
        expect(
          cubit.state.timers.singleWhere((s) => s.session.id == 'a').recorded,
          const Duration(minutes: 2),
        );
        expect(await cubit.resume('a', switchFromSessionId: 'b'), isTrue);
        advance(const Duration(minutes: 1));
        await cubit.stop('a');
        expect(
          right(await time.recordedDuration(task)),
          const Duration(minutes: 3),
        );
        expect(
          right(await time.recordedDuration(child)),
          const Duration(minutes: 3),
        );
      } finally {
        await cubit.close();
      }
    } finally {
      await identity.dispose();
      await db.close();
      await directory.delete(recursive: true);
      await connect(ZamaanDatabase(NativeDatabase.memory()));
    }
  });
}
