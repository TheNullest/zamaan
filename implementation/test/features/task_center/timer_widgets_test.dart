// Production composition and deterministic display tests use only synthetic
// in-memory SQLite. No test changes profile/device clocks or global SDK state.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/core/di/init_dependencies.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/timer_cubit.dart';
import 'package:zamaan/features/task_center/presentation/tasks/views/timer_controls.dart';
import 'package:zamaan/main.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';

/// Registers actual navigation/action tests and a deterministic elapsed display.
void main() {
  /// Build composition inside the widget test zone so its display timers share
  /// the binding clock/lifecycle rather than escaping into the outer test zone.
  Future<void> initializeFixtures({
    DateTime Function()? clock,
    Duration Function()? monotonicClock,
  }) async {
    await init(
      database: ZamaanDatabase(NativeDatabase.memory()),
      clock: clock,
      monotonicClock: monotonicClock,
    );
    await sl<CurrentUserProvider>().setCurrentUser(
      UserEntity.createLocal(displayName: 'Local'),
    );
    final db = sl<ZamaanDatabase>();
    final owner = sl<CurrentUserProvider>().userId;
    await db.customStatement(
      "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Read',0,1,'medium','pending',0)",
      [owner],
    );
    await db.customStatement(
      "INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms) VALUES ('child',?,'task','Chapter','medium','pending',0)",
      [owner],
    );
  }

  tearDown(() => sl.reset());

  /// Unmount views before the composition-owned controller/database are closed.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }

  testWidgets(
    'pause/resume and confirmed task/subtask switches share one persisted controller',
    (tester) async {
      await initializeFixtures();
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Start timer'));
      await tester.pumpAndSettle();
      final timer = sl<TimerCubit>();
      final parentId = timer.state.active!.id;
      await tester.tap(find.byTooltip('Pause timer'));
      await tester.pumpAndSettle();
      expect(timer.state.active, isNull);
      expect(find.text('Read (paused)'), findsOneWidget);
      await tester.tap(find.byTooltip('Resume timer'));
      await tester.pumpAndSettle();
      expect(timer.state.active!.id, parentId);
      await tester.tap(find.text('Read'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byTooltip('Subtask timer'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Subtask timer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start timer'));
      await tester.pumpAndSettle();
      expect(find.text('Switch timer?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(timer.state.active!.id, parentId);
      await tester.tap(find.text('Start timer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Switch'));
      await tester.pumpAndSettle();
      final childId = timer.state.active!.id;
      expect(timer.state.active!.target, WorkTarget.subtask('child'));
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byTooltip('Resume timer'),
        -160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Resume timer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Switch'));
      await tester.pumpAndSettle();
      expect(timer.state.active!.id, parentId);
      expect(
        timer.state.timers
            .singleWhere((t) => t.session.id == childId)
            .session
            .state,
        TimerSessionState.paused,
      );
      sl<GoRouter>().go(RoutePaths.history);
      await tester.pumpAndSettle();
      expect(find.text('Read (running)'), findsOneWidget);
      expect(find.text('Read / Chapter (paused)'), findsOneWidget);
      final pause = timer.state.timers.singleWhere(
        (t) => t.session.id == parentId,
      );
      await tester.tap(find.byKey(ValueKey('pause-${pause.session.id}')));
      await tester.pumpAndSettle();
      expect(await sl<TimeTrackingRepository>().watchActive().first, isNull);
      await unmount(tester);
    },
  );

  testWidgets('failed start is visible and retry preserves the database', (
    tester,
  ) async {
    await initializeFixtures();
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await sl<ZamaanDatabase>().customStatement(
      "CREATE TEMP TRIGGER fail_timer BEFORE INSERT ON time_segments BEGIN SELECT RAISE(ABORT,'Injected failure'); END",
    );
    await tester.tap(find.byTooltip('Start timer'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('conflicts with existing records'),
      findsOneWidget,
    );
    expect(
      (await sl<TimeTrackingRepository>().timers()).getOrElse(() => []),
      isEmpty,
    );
    await sl<ZamaanDatabase>().customStatement('DROP TRIGGER fail_timer');
    await tester.tap(find.byTooltip('Start timer'));
    await tester.pumpAndSettle();
    expect(find.text('Timer running'), findsOneWidget);
    await tester.tap(find.byTooltip('Stop timer'));
    await tester.pumpAndSettle();
    expect(await sl<TimeTrackingRepository>().watchActive().first, isNull);
    await unmount(tester);
  });

  testWidgets('live duration advances monotonically and freezes while paused', (
    tester,
  ) async {
    var wall = DateTime.utc(2026, 12, 3, 10);
    var monotonic = Duration.zero;
    await initializeFixtures(
      clock: () => wall,
      monotonicClock: () => monotonic,
    );
    final timer = sl<TimerCubit>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TargetTimerControls(
            timer: timer,
            target: WorkTarget.task('task'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start timer'));
    await tester.pumpAndSettle();
    wall = wall.add(const Duration(seconds: 65));
    monotonic += const Duration(seconds: 65);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Running: 00:01:05'), findsOneWidget);
    final segmentId = timer.state.timers.single.openSegmentId;
    // Advance only the wall clock to model a forward jump, not elapsed work.
    // Restoring it and explicitly rechecking must recover the same live anchor.
    wall = wall.add(const Duration(hours: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Recheck device clock'), findsOneWidget);
    expect(find.text('Running: Clock review required'), findsOneWidget);
    expect(timer.state.elapsed, Duration.zero);
    wall = wall.subtract(const Duration(hours: 1));
    await tester.tap(find.text('Recheck device clock'));
    // The durable review commits asynchronously, without recreating the stream.
    // Pump only the widget clock; the injected evidence clocks stay unchanged.
    await tester.pumpAndSettle();
    expect(timer.state.ready, isTrue);
    expect(timer.state.clockIssue, isFalse);
    expect(timer.state.timers.single.openSegmentId, segmentId);
    await tester.pump();
    expect(find.text('Recheck device clock'), findsNothing);
    expect(find.text('Running: 00:01:05'), findsOneWidget);
    await tester.tap(find.byTooltip('Pause timer'));
    await tester.pumpAndSettle();
    wall = wall.add(const Duration(hours: 1));
    monotonic += const Duration(hours: 1);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Paused: 00:01:05'), findsOneWidget);
    expect(timer.state.timers.single.recorded, const Duration(seconds: 65));
    await unmount(tester);
  }, timeout: const Timeout(Duration(minutes: 2)));

  // Exercise the real bilingual-capable dialog and its zero-credit decision.
  // The committed history must not acquire the simulated one-hour wall jump.
  testWidgets('clock review dialog explicitly stops without uncertain credit', (
    tester,
  ) async {
    var wall = DateTime.utc(2026, 12, 3, 10);
    const monotonic = Duration.zero;
    await initializeFixtures(
      clock: () => wall,
      monotonicClock: () => monotonic,
    );
    final timer = sl<TimerCubit>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TargetTimerControls(
            timer: timer,
            target: WorkTarget.task('task'),
            bilingual: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start timer'));
    await tester.pumpAndSettle();
    wall = wall.add(const Duration(hours: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('clock-resolve-interval')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('clock-resolve-interval')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('clock-discard-interval')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('clock-discard-interval')));
    await tester.pumpAndSettle();
    expect(timer.state.active, isNull);
    expect(
      (await sl<TimeTrackingRepository>().recordedDuration(
        WorkTarget.task('task'),
      )).getOrElse(() => const Duration(days: 1)),
      Duration.zero,
    );
    await unmount(tester);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
