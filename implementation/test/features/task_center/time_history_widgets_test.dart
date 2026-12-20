// Behavior verification for time history widgets. Synthetic fixtures isolate rollback,
// mapping, integrity and lifecycle assertions from production data.
//
import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/core/di/init_dependencies.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';
import 'package:zamaan/features/task_center/domain/repositories/task_goal_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';
import 'package:zamaan/features/task_center/presentation/history/time_history_cubit.dart';
import 'package:zamaan/features/task_center/presentation/history/time_entry_editor.dart';
import 'package:zamaan/features/task_center/presentation/history/views/history_view.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/main.dart';

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
  // Arrange only synthetic records/connections. Assertions below exercise the
  // named success/failure scenarios; teardown must never remove live user data.
  setUp(() async {
    await init(database: ZamaanDatabase(NativeDatabase.memory()));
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
  });
  tearDown(() => sl.reset());

  /// Computes duration from the supplied inputs using the explicit implementation below.
  /// Await the returned operation before relying on its outcome.
  Future<void> duration(WidgetTester tester, String minutes) async {
    await tester.ensureVisible(find.byKey(const ValueKey('time-duration')));
    await tester.enterText(
      find.byKey(const ValueKey('time-duration')),
      minutes,
    );
    await tester.tap(find.text('Apply duration'));
    await tester.pumpAndSettle();
  }

  // A routed report opens the same absolute period in History and returns
  // to the retained report without broadening the visible audit.
  testWidgets('report drill-down carries its civil range into history', (
    tester,
  ) async {
    final today = DateTime.now();
    final recent = DateTime(today.year, today.month, today.day - 1, 9);
    final old = DateTime(today.year, today.month, today.day - 14, 9);
    final repository = sl<TimeTrackingRepository>();
    for (final (id, from) in [
      ('recent-drilldown', recent),
      ('older-drilldown', old),
    ]) {
      final result = await repository.recordManual(
        sessionId: id,
        target: WorkTarget.task('task'),
        from: from,
        until: from.add(const Duration(minutes: 30)),
      );
      expect(result.isRight(), isTrue);
    }
    final rows = await repository.watchHistory().first;
    final recentRow = rows.singleWhere(
      (entry) => entry.original.sessionId == 'recent-drilldown',
    );
    final oldRow = rows.singleWhere(
      (entry) => entry.original.sessionId == 'older-drilldown',
    );
    final router = sl<GoRouter>();
    router.go(RoutePaths.reports);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    final drillDown = find.text('Open time history');
    await Scrollable.ensureVisible(tester.element(drillDown), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(drillDown.hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(HistoryView), findsOneWidget);
    expect(router.canPop(), isTrue);
    expect(
      find.byKey(ValueKey('time-record-${recentRow.original.id}')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey('time-record-${oldRow.original.id}')),
      findsNothing,
    );
    router.pop();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, RoutePaths.reports);

    // Duration goals lead to the exact target's full saved audit. This scoped
    // path deliberately has no report period attached.
    final goal = await sl<TaskGoalRepository>().create(
      id: 'history-drilldown-goal',
      target: WorkTarget.task('task'),
      scope: TaskGoalScope.cumulative,
      value: DurationGoalTarget(const Duration(hours: 2)),
    );
    expect(goal.isRight(), isTrue);
    router.go(RoutePaths.goalsFor('task', 'task'));
    await tester.pumpAndSettle();
    final source = find.byKey(const ValueKey('goal-source-history'));
    await Scrollable.ensureVisible(tester.element(source), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(source.hitTestable());
    await tester.pumpAndSettle();
    expect(
      find.byKey(ValueKey('time-record-${recentRow.original.id}')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey('time-record-${oldRow.original.id}')),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  /// Persists the requested draft/command before reporting success; failed writes preserve
  /// existing data.
  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Save time'));
    await tester.pumpAndSettle();
  }

  /// Computes unmount from the supplied inputs using the explicit implementation below.
  /// Await the returned operation before relying on its outcome.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }

  testWidgets(
    'standalone manual entry, overlap warning and correction audit remain visible',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HistoryView(
            createCubit: () => sl<TimeHistoryCubit>(),
            loadTargets: loadTimeTargets,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No time records yet.'), findsOneWidget);
      await tester.tap(find.text('Add manual entry'));
      await tester.pumpAndSettle();
      await duration(tester, '-1');
      expect(
        find.text('Enter a positive duration in whole minutes.'),
        findsOneWidget,
      );
      // Persian digits follow the same whole-minute validation and persistence.
      await duration(tester, '۶۰');
      await save(tester);
      expect(find.text('Standalone'), findsOneWidget);
      final first =
          (await sl<TimeTrackingRepository>().watchHistory().first).single;
      expect(first.duration, const Duration(hours: 1));
      await tester.tap(find.text('Add manual entry'));
      await tester.pumpAndSettle();
      await save(tester);
      expect(find.textContaining('Saved with overlaps:'), findsOneWidget);
      expect(
        (await sl<TimeTrackingRepository>().watchHistory().first).length,
        2,
      );
      await tester.tap(
        find.byKey(ValueKey('time-record-${first.original.id}')),
      );
      await tester.pumpAndSettle();
      final correctionAction = find.descendant(
        of: find.byKey(ValueKey('time-record-${first.original.id}')),
        matching: find.text('Correct record'),
      );
      expect(correctionAction, findsOneWidget);
      // The expanded record can extend below the compact viewport. Center
      // its own correction action and settle the scroll layout before tapping.
      // The R2 test reached y=627 in a 600-pixel viewport without this frame.
      await Scrollable.ensureVisible(
        tester.element(correctionAction),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      expect(correctionAction.hitTestable(), findsOneWidget);
      await tester.tap(correctionAction);
      await tester.pumpAndSettle();
      expect(find.text('Correct time record'), findsOneWidget);
      expect(find.text('Original interval'), findsOneWidget);
      expect(find.text('Proposed interval'), findsOneWidget);
      expect(
        tester
            .widget<TimeEntryEditor>(find.byType(TimeEntryEditor))
            .correcting
            ?.original
            .id,
        first.original.id,
      );
      await save(tester);
      expect(find.text('A correction reason is required.'), findsOneWidget);
      await duration(tester, '٢٠');
      await tester.ensureVisible(
        find.byKey(const ValueKey('correction-reason')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('correction-reason')),
        'Reviewed entry',
      );
      await save(tester);
      final corrected =
          (await sl<TimeTrackingRepository>().watchHistory().first).singleWhere(
            (e) => e.original.id == first.original.id,
          );
      expect(corrected.original, first.original);
      expect(corrected.corrections.single.reason, 'Reviewed entry');
      expect(corrected.duration, const Duration(minutes: 20));
      expect(find.textContaining('Original:'), findsOneWidget);
      expect(find.textContaining('Correction 1:'), findsOneWidget);
      expect(find.text('Originally recorded: 01:00:00'), findsOneWidget);
      await unmount(tester);
    },
  );

  testWidgets(
    'manual and correction failures preserve dates, duration and reason for retry',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HistoryView(
            createCubit: () => sl<TimeHistoryCubit>(),
            loadTargets: loadTimeTargets,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add manual entry'));
      await tester.pumpAndSettle();
      await duration(tester, '25');
      await sl<ZamaanDatabase>().customStatement(
        "CREATE TEMP TRIGGER fail_segment BEFORE INSERT ON time_segments BEGIN SELECT RAISE(ABORT,'Injected failure'); END",
      );
      await save(tester);
      expect(find.byKey(const ValueKey('time-entry-error')), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('time-duration')))
            .controller!
            .text,
        '25',
      );
      expect(find.text('Elapsed: 1,500 seconds'), findsOneWidget);
      expect(await sl<TimeTrackingRepository>().watchHistory().first, isEmpty);
      await sl<ZamaanDatabase>().customStatement('DROP TRIGGER fail_segment');
      await save(tester);
      final original =
          (await sl<TimeTrackingRepository>().watchHistory().first).single;
      await tester.tap(
        find.byKey(ValueKey('time-record-${original.original.id}')),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Correct record'));
      await tester.tap(find.text('Correct record'));
      await tester.pumpAndSettle();
      await duration(tester, '15');
      await tester.ensureVisible(
        find.byKey(const ValueKey('correction-reason')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('correction-reason')),
        'Preserve this reason',
      );
      await sl<ZamaanDatabase>().customStatement(
        "CREATE TEMP TRIGGER fail_correction BEFORE INSERT ON time_corrections BEGIN SELECT RAISE(ABORT,'Injected failure'); END",
      );
      await save(tester);
      expect(find.byKey(const ValueKey('time-entry-error')), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('correction-reason')))
            .controller!
            .text,
        'Preserve this reason',
      );
      expect(find.text('Elapsed: 900 seconds'), findsOneWidget);
      await sl<ZamaanDatabase>().customStatement(
        'DROP TRIGGER fail_correction',
      );
      await save(tester);
      expect(
        (await sl<TimeTrackingRepository>().watchHistory().first)
            .single
            .duration,
        const Duration(minutes: 15),
      );
      await unmount(tester);
    },
  );

  testWidgets(
    'task and subtask history routes isolate records and lock new entry association',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      final read = find.descendant(
        of: find.byKey(const ValueKey(('dashboard-task', 'task'))),
        matching: find.text('Read'),
      );
      await tester.scrollUntilVisible(
        read,
        180,
        scrollable: find
            .descendant(
              of: find.byKey(const PageStorageKey('tasks-dashboard-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await Scrollable.ensureVisible(tester.element(read), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(read.hitTestable());
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Task time history'));
      await tester.tap(find.text('Task time history'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add manual entry'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('time-target')), findsNothing);
      await save(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      final subtaskHistory = find.byTooltip('Subtask time history');
      // The child card can be outside the lazy viewport after returning.
      // Reveal and center the actual control before testing its route.
      await tester.scrollUntilVisible(
        subtaskHistory,
        160,
        scrollable: find
            .descendant(
              of: find.byKey(const PageStorageKey('task-editor-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await Scrollable.ensureVisible(
        tester.element(subtaskHistory),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      expect(subtaskHistory.hitTestable(), findsOneWidget);
      await tester.tap(subtaskHistory);
      await tester.pumpAndSettle();
      expect(find.text('No time records yet.'), findsOneWidget);
      await tester.tap(find.text('Add manual entry'));
      await tester.pumpAndSettle();
      await duration(tester, '10');
      await save(tester);
      expect(find.text('Read / Chapter'), findsOneWidget);
      expect(
        (await sl<TimeTrackingRepository>()
                .watchHistory(target: WorkTarget.task('task'))
                .first)
            .length,
        1,
      );
      expect(
        (await sl<TimeTrackingRepository>()
                .watchHistory(target: WorkTarget.subtask('child'))
                .first)
            .single
            .duration,
        const Duration(minutes: 10),
      );
      sl<GoRouter>().go(RoutePaths.history);
      await tester.pumpAndSettle();
      expect(find.text('Read / Chapter'), findsOneWidget);
      await tester.tap(find.text('Add manual entry'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('time-target')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Read').last);
      await tester.pumpAndSettle();
      await save(tester);
      expect(
        (await sl<TimeTrackingRepository>()
                .watchHistory(target: WorkTarget.task('task'))
                .first)
            .length,
        2,
      );
      await unmount(tester);
    },
  );

  testWidgets(
    'date and time picker cancellation preserves exact instants and invalid interval is rejected',
    (tester) async {
      final cubit = sl<TimeHistoryCubit>();
      final from = DateTime.utc(2026, 12, 1, 10, 0, 15, 123);
      final until = from.subtract(const Duration(minutes: 1));
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<TimeHistoryCubit>(
            create: (_) => cubit,
            child: TimeEntryEditor(
              options: const [],
              initialFrom: from,
              initialUntil: until,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('start-date')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('start-time')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      await save(tester);
      expect(find.text('End must be after start.'), findsOneWidget);
      expect(find.textContaining(from.toIso8601String()), findsOneWidget);
      expect(await sl<TimeTrackingRepository>().watchHistory().first, isEmpty);
      await unmount(tester);
    },
  );

  // Select a real Jalali day in a compact RTL form. The save must keep
  // the exact selected child and preserve the untouched start instant.
  testWidgets(
    'Jalali manual date selection preserves time and child identity',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final from = DateTime(2025, 3, 20, 10, 15, 23);
      final until = DateTime(2025, 3, 20, 11, 45, 37);
      final child = WorkTarget.subtask('child');
      try {
        await tester.pumpWidget(
          BlocProvider(
            create: (_) => sl<TimeHistoryCubit>(),
            child: MaterialApp(
              theme: ZamaanDesign.dark,
              locale: const Locale('fa'),
              supportedLocales: zamaanLocales,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => TimeEntryEditor(
                        options: [(target: child, label: 'زیرکار')],
                        fixedTarget: child,
                        jalaliDisplay: true,
                        initialFrom: from,
                        initialUntil: until,
                      ),
                    ),
                    child: const Text('آزمون ویرایشگر'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('آزمون ویرایشگر'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('end-date')));
        await tester.pumpAndSettle();
        final date = find.byKey(const ValueKey('jalali-range-start'));
        await tester.enterText(date, '۱۴۰۴-۰۱-۰۱');
        await tester.tap(find.byKey(const ValueKey('apply-jalali-range')));
        await tester.pumpAndSettle();
        expect(find.textContaining('۱۴۰۴-۰۱-۰۱'), findsOneWidget);
        await tester.tap(find.text('ذخیرهٔ زمان'));
        await tester.pumpAndSettle();
        expect(find.byType(TimeEntryEditor), findsNothing);
        final rows = await tester.runAsync(
          () => sl<TimeTrackingRepository>().watchHistory().first,
        );
        final entry = rows!.single;
        expect(entry.target, child);
        expect(entry.startsAt, from.toUtc());
        expect(entry.endsAt, DateTime(2025, 3, 21, 11, 45, 37).toUtc());
      } finally {
        await unmount(tester);
      }
    },
  );

  // Seed four independent synthetic rows. Filters affect only the observed
  // list and its arithmetic summary; the actual persisted entries stay intact.
  testWidgets('history filters and display choice preserve saved identities', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final repository = sl<TimeTrackingRepository>();
    final now = DateTime.now();
    final recent = now.subtract(const Duration(days: 1));
    final old = now.subtract(const Duration(days: 20));
    // Identical overlapping starts are intentional; the summary is a sum of
    // closed record durations, not an estimate of distinct elapsed time.
    for (final (id, target, from, minutes)
        in <(String, WorkTarget?, DateTime, int)>[
          ('filter-parent-a', WorkTarget.task('task'), recent, 30),
          ('filter-parent-b', WorkTarget.task('task'), recent, 20),
          ('filter-child', WorkTarget.subtask('child'), old, 10),
          ('filter-standalone', null, recent, 5),
        ]) {
      final result = await repository.recordManual(
        sessionId: id,
        target: target,
        from: from.toUtc(),
        until: from.add(Duration(minutes: minutes)).toUtc(),
      );
      result.fold<void>((failure) => throw StateError(failure.message), (_) {});
    }
    await tester.pumpWidget(
      MaterialApp(
        home: HistoryView(
          createCubit: () => sl<TimeHistoryCubit>(),
          loadTargets: loadTimeTargets,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final summary = find.byKey(const ValueKey('history-closed-duration'));
    expect(tester.widget<Text>(summary).data, '01:05:00');
    final filter = find.byKey(const ValueKey('history-filter-action'));
    await tester.tap(filter);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('history-period')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Last 7 days').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('apply-history-filters')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(summary).data, '00:55:00');
    expect(find.text('Read / Chapter'), findsNothing);
    await tester.tap(filter);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('history-target-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Read').hitTestable().last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('history-jalali')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('apply-history-filters')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(summary).data, '00:50:00');
    expect(find.textContaining('(Jalali)'), findsWidgets);
    // Resize while the filter is active. The persisted associations and the
    // current filter must remain unchanged, and the desktop action is usable.
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(summary).data, '00:50:00');
    expect(filter.hitTestable(), findsOneWidget);
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(summary).data, '01:05:00');
    expect((await repository.watchHistory().first).length, 4);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  // The host chooses real Persian localization independently of the date
  // format. Large text and a narrow viewport keep actions visible and safe.
  testWidgets('history filters support Persian RTL and cancellable drafts', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fa'),
        supportedLocales: const [Locale('en'), Locale('fa')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(1.3)),
          child: child!,
        ),
        home: HistoryView(
          createCubit: () => sl<TimeHistoryCubit>(),
          loadTargets: loadTimeTargets,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final filter = find.byKey(const ValueKey('history-filter-action'));
    expect(find.text('ثبت دستی زمان'), findsOneWidget);
    expect(Directionality.of(tester.element(filter)), TextDirection.rtl);
    await tester.tap(filter);
    await tester.pumpAndSettle();
    expect(find.text('فیلترهای تاریخچه'), findsOneWidget);
    final jalali = find.byKey(const ValueKey('history-jalali'));
    await tester.ensureVisible(jalali);
    await tester.tap(jalali);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(jalali).value, isTrue);
    await tester.tap(find.text('انصراف'));
    await tester.pumpAndSettle();
    await tester.tap(filter);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(jalali).value, isFalse);
    await tester.tap(find.text('انصراف'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });
}
