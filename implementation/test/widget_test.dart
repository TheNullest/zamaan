// Behavior verification for widget. Synthetic fixtures isolate rollback, mapping, integrity
// and lifecycle assertions from production data.
//
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/features/auth/domain/repositories/user_repository.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/enums/task_status.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';
import 'package:zamaan/core/di/init_dependencies.imports.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/subtask_repository.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/work_insights_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';
import 'package:zamaan/main.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/preferences/regional_preferences.dart';

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
  // Run the real pre-profile route in Persian. A missing name is explained in
  // that language, then keyboard Next and Done save the Persian name in
  // disposable SQLite, even at a narrow viewport with enlarged text.
  testWidgets('Persian onboarding validates and saves the local name', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 670);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await init(
      database: ZamaanDatabase(NativeDatabase.memory()),
      preferenceStorage: _SmokePreferences(),
    );
    try {
      await tester.pumpWidget(const MyApp(locale: Locale('fa')));
      await tester.pumpAndSettle();
      final name = find.byType(TextField).first;
      final submit = find.text('ادامه به‌صورت محلی');
      expect(Directionality.of(tester.element(name)), TextDirection.rtl);
      expect(find.text('به زمان خوش آمدید'), findsOneWidget);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('لطفاً نام نمایشی را وارد کنید.'), findsOneWidget);
      await tester.enterText(name, 'نام آزمایشی');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      final email = find.descendant(
        of: find.widgetWithText(TextField, 'ایمیل (اختیاری)'),
        matching: find.byType(EditableText),
      );
      expect(tester.widget<EditableText>(email).focusNode.hasFocus, isTrue);
      expect(
        tester.widget<EditableText>(email).textDirection,
        TextDirection.ltr,
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(sl<CurrentUserProvider>().currentUser!.displayName, 'نام آزمایشی');
      expect(tester.takeException(), isNull);
    } finally {
      await _closeRouterFixture(tester);
    }
  });

  // Arrange only synthetic records/connections. Assertions below exercise the
  // named success/failure scenarios; teardown must never remove live user data.
  testWidgets('storage startup failure is visible without resetting data', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      ZamaanStartup(
        initialize: () async {
          attempts++;
          throw StateError('unavailable');
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Unable to open local storage. Your data has not been reset.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
    'E1 calendar route opens the committed empty day and navigates to Today',
    (tester) async {
      // Bootstrap the production router against a fresh database and local clock.
      await init(
        database: ZamaanDatabase(NativeDatabase.memory()),
        preferenceStorage: _SmokePreferences(),
        clock: () => DateTime(2030, 1, 2),
      );

      await sl<UserRepository>().createLocalUser(
        UserEntity.createLocal(displayName: 'Calendar user'),
      );
      try {
        sl<GoRouter>().go(RoutePaths.calendar);
        await tester.pumpWidget(const MyApp());
        await tester.pumpAndSettle();
        expect(find.text('No occurrences'), findsOneWidget);
        expect(find.text('2030-01-02'), findsOneWidget);
        await tester.tap(find.byTooltip('Next day'));
        await tester.pumpAndSettle();
        expect(find.text('2030-01-03'), findsOneWidget);
        await tester.tap(find.widgetWithText(TextButton, 'Today'));
        await tester.pumpAndSettle();
        expect(find.text('2030-01-02'), findsOneWidget);
      } finally {
        await _closeRouterFixture(tester);
      }
    },
  );

  // Production router, isolated preferences and database: changing locale
  // must not replace the Settings route or its unsubmitted profile draft.
  testWidgets(
    'regional settings update locale and report calendar without profile writes',
    (tester) async {
      final storage = _SmokePreferences();
      await init(
        database: ZamaanDatabase(NativeDatabase.memory()),
        preferenceStorage: storage,
        clock: () => DateTime(2026, 12, 16),
      );
      final user = UserEntity.createLocal(displayName: 'Regional owner');
      await sl<UserRepository>().createLocalUser(user);
      try {
        final router = sl<GoRouter>();
        router.go(RoutePaths.settings);
        await tester.pumpWidget(const MyApp());
        await tester.pumpAndSettle();
        final name = find.byKey(const ValueKey('profile-name'));
        await tester.enterText(name, 'Unsaved name');

        /// Selects the actual enabled chip after settling focus and layout.
        /// The unsubmitted name must survive real taps, not direct callbacks.
        Future<void> choose(String key) async {
          // Releasing an editor can schedule another scroll to its caret.
          // Settle that work before centering a control lower in Settings.
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          final chip = find.byKey(ValueKey(key));
          expect(chip, findsOneWidget);
          expect(tester.widget<ChoiceChip>(chip).onSelected, isNotNull);
          final label = find.descendant(of: chip, matching: find.byType(Text));
          expect(label, findsOneWidget);
          await Scrollable.ensureVisible(tester.element(label), alignment: 0.5);
          await tester.pumpAndSettle();
          if (label.hitTestable().evaluate().isEmpty) {
            // One bounded recenter after any deferred layout/scroll work.
            // A genuinely unreachable control still fails the test below.
            await Scrollable.ensureVisible(
              tester.element(label),
              alignment: 0.5,
            );
            await tester.pumpAndSettle();
          }
          expect(
            label.hitTestable(),
            findsOneWidget,
            reason: 'Unreachable $key',
          );
          await tester.tap(label.hitTestable());
          await tester.pumpAndSettle();
        }

        await choose('settings-language-persian');
        expect(Directionality.of(tester.element(name)), TextDirection.rtl);
        expect(tester.widget<TextField>(name).controller!.text, 'Unsaved name');
        await choose('settings-calendar-jalali');
        expect(sl<RegionalPreferences>().language, WorkspaceLanguage.persian);
        expect(tester.widget<TextField>(name).controller!.text, 'Unsaved name');
        expect(
          sl<CurrentUserProvider>().currentUser!.displayName,
          'Regional owner',
        );
        await choose('settings-language-english');
        expect(Directionality.of(tester.element(name)), TextDirection.ltr);
        expect(tester.widget<TextField>(name).controller!.text, 'Unsaved name');
        router.go(RoutePaths.reports);
        await tester.pumpAndSettle();
        final jalali = find.byKey(const ValueKey('reports-jalali'));
        expect(tester.widget<FilterChip>(jalali).selected, isTrue);
        expect(tester.takeException(), isNull);
      } finally {
        await _closeRouterFixture(tester);
      }
    },
  );

  // Exercise the real dashboard and shell together rather than inferring
  // creation ownership from separate component tests.
  testWidgets('task creation has one owner across adaptive layouts', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    debugPrint('Creation ownership: initialize isolated fixture');
    await init(
      database: ZamaanDatabase(NativeDatabase.memory()),
      preferenceStorage: _SmokePreferences(),
      clock: () => DateTime(2030, 1, 2),
    );
    try {
      await sl<UserRepository>().createLocalUser(
        UserEntity.createLocal(displayName: 'Local'),
      );
      final router = sl<GoRouter>();
      debugPrint('Creation ownership: mount compact Tasks');
      router.go(RoutePaths.tasks);
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      final dashboard = find.byKey(const ValueKey('dashboard-new-task'));
      final shell = find.byKey(const ValueKey('home-new-task'));
      final dashboardSettings = find.byKey(
        const ValueKey('dashboard-settings'),
      );
      final sideSettings = find.byKey(const ValueKey('home-settings'));
      expect(dashboardSettings.hitTestable(), findsOneWidget);
      expect(sideSettings, findsNothing);
      expect(dashboard.hitTestable(), findsOneWidget);
      expect(shell, findsNothing);
      for (final width in [1024.0, 1440.0]) {
        debugPrint('Creation ownership: resize and open form at $width');
        tester.view.physicalSize = Size(width, 900);
        await tester.pumpAndSettle();
        expect(dashboard, findsNothing);
        expect(dashboardSettings, findsNothing);
        expect(sideSettings.hitTestable(), findsOneWidget);
        await tester.tap(sideSettings);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('profile-name')), findsOneWidget);
        // The real settings route must finish loading its profile-local mode.
        // Do not skip settlement or mask a permanently busy preference.
        final simpleMode = find.byKey(const ValueKey('settings-mode-simple'));
        expect(simpleMode, findsOneWidget);
        expect(tester.widget<ChoiceChip>(simpleMode).selected, isTrue);
        router.pop();
        await tester.pumpAndSettle();
        expect(shell.hitTestable(), findsOneWidget);
        await tester.tap(shell);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('task-title')), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();
      }
      debugPrint('Creation ownership: return to compact Tasks');
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(dashboardSettings.hitTestable(), findsOneWidget);
      expect(sideSettings, findsNothing);
      expect(dashboard.hitTestable(), findsOneWidget);
      expect(shell, findsNothing);
      await tester.tap(dashboard);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('task-title')), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      debugPrint('Creation ownership: open form from compact Organize');
      router.go(RoutePaths.projects);
      await tester.pumpAndSettle();
      expect(dashboard, findsNothing);
      expect(shell.hitTestable(), findsOneWidget);
      await tester.tap(shell);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('task-title')), findsOneWidget);
      expect(tester.takeException(), isNull);
      router.pop();
      await tester.pumpAndSettle();
    } finally {
      debugPrint('Creation ownership: dispose router fixture');
      await _closeRouterFixture(tester);
      debugPrint('Creation ownership: fixture disposed');
    }
  });

  // Drive the real task form on a compact viewport. Archiving moves the
  // completed child into the archive and restoring it preserves completion.
  testWidgets('task editor archives and restores a completed subtask', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final db = ZamaanDatabase(NativeDatabase.memory());
    await init(database: db, preferenceStorage: _SmokePreferences());
    try {
      final owner = UserEntity.createLocal(displayName: 'Local owner');
      await sl<UserRepository>().createLocalUser(owner);
      await db.customStatement(
        "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) "
        "VALUES('task',?,'Read',0,1,'medium','pending',0)",
        [owner.id],
      );
      await db.customStatement(
        "INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms) "
        "VALUES('chapter',?,'task','Chapter','medium','done',0)",
        [owner.id],
      );
      sl<GoRouter>().go('${RoutePaths.taskForm}?id=task');
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      final list = find
          .descendant(
            of: find.byKey(const PageStorageKey('task-editor-scroll')),
            matching: find.byType(Scrollable),
          )
          .first;
      final menu = find.byKey(
        ValueKey(('work-lifecycle', WorkTarget.subtask('chapter'))),
      );

      /// Reveals the control inside the actual editor viewport before tapping.
      Future<void> tapCard(Finder control) async {
        await tester.scrollUntilVisible(control, 150, scrollable: list);
        await Scrollable.ensureVisible(tester.element(control), alignment: .5);
        await tester.pumpAndSettle();
        await tester.tap(control.hitTestable());
        await tester.pumpAndSettle();
      }

      /// Exercises the popup menu and its independently reviewed confirmation.
      Future<void> change(String action) async {
        await tapCard(menu);
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, action));
        await tester.pumpAndSettle();
      }

      await change('Archive subtask');
      final subtasks = sl<SubtaskRepository>();
      expect(
        (await subtasks.getById('chapter')).getOrElse(() => null)!.archived,
        isTrue,
      );
      await tapCard(find.text('Archived subtasks (1)'));
      await change('Restore subtask');
      final child = (await subtasks.getById('chapter')).getOrElse(() => null)!;
      expect(child.archived, isFalse);
      expect(child.status, TaskStatus.done);
      expect(find.text('Archived subtasks (1)'), findsNothing);
      expect(tester.takeException(), isNull);
    } finally {
      await _closeRouterFixture(tester);
    }
  });

  testWidgets('local onboarding and task editing persist through Drift', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(dispatcher.clearPlatformBrightnessTestValue);
    await init(
      database: ZamaanDatabase(NativeDatabase.memory()),
      preferenceStorage: _SmokePreferences(),
    );
    addTearDown(() => sl.reset());
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Local profile');
    // The primary onboarding action uses the filled theme foreground and
    // background pair, including on the pure-black dark theme.
    final continueLocally = find.widgetWithText(
      FilledButton,
      'Continue locally',
    );
    expect(continueLocally, findsOneWidget);
    final colors = Theme.of(tester.element(continueLocally)).colorScheme;
    expect(colors.brightness, Brightness.dark);
    final contrast =
        (colors.onPrimary.computeLuminance() + .05) /
        (colors.primary.computeLuminance() + .05);
    expect(contrast, greaterThanOrEqualTo(4.5));
    await tester.tap(continueLocally);
    await tester.pumpAndSettle();
    expect(find.text('No tasks yet. Add your first task.'), findsOneWidget);
    final createTask = find.byKey(const ValueKey('dashboard-new-task'));
    expect(createTask.hitTestable(), findsOneWidget);
    await tester.tap(createTask);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('task-title')),
      'Read 30 pages',
    );
    // Timer/organization sections can move Save beyond the lazy viewport.
    await tester.scrollUntilVisible(
      find.text('Save task'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save task'));
    await tester.pumpAndSettle();
    // The first task can sit below the dashboard's active list filters.
    // Verify the store before revealing and activating its committed row.
    final tasks = (await sl<TaskRepository>().get()).getOrElse(() => []);
    expect(tasks.single.title, 'Read 30 pages');
    expect(tasks.single.isNew, false);
    await _revealTask(tester, 'Read 30 pages');
    await tester.tap(find.text('Read 30 pages').hitTestable());
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('task-title')),
      'Read 40 pages',
    );
    // Timer/organization sections can move Save beyond the lazy viewport.
    await tester.scrollUntilVisible(
      find.text('Save task'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save task'));
    await tester.pumpAndSettle();
    expect(
      (await sl<TaskRepository>().get()).getOrElse(() => []).single.title,
      'Read 40 pages',
    );
    await _revealTask(tester, 'Read 40 pages');
    await tester.tap(find.text('Read 40 pages').hitTestable());
    await tester.pumpAndSettle();
    // Use the ordinary estimate dialog with Persian digits. The underlying
    // estimate must be stored on the exact task even in Simple mode.
    final estimate = find.widgetWithText(TextButton, 'Edit estimate');
    await tester.scrollUntilVisible(
      estimate,
      145,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(estimate), alignment: .55);
    await tester.pumpAndSettle();
    await tester.tap(estimate.hitTestable());
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Total minutes'),
      '۴۵',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    final work = WorkTarget.task(tasks.single.id);
    expect(
      (await sl<WorkInsightsRepository>()
              .watchEffort(work, tasks.single.userId)
              .first)
          .minutes,
      45,
    );

    // Enter an explicit date allocation through the normal Simple editor.
    // The selected day budget is stored independently of the lifetime value.
    final planDate = find.widgetWithText(TextButton, 'Plan a date');
    await Scrollable.ensureVisible(tester.element(planDate), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(planDate.hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'OK'));
    await tester.pumpAndSettle();
    final plannedMinutes = find.widgetWithText(
      TextButton,
      'Edit planned minutes',
    );
    await tester.tap(plannedMinutes.hitTestable());
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Total minutes'),
      '32',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Planned effort \u00B7 32m 0s'), findsOneWidget);
    final plannedDialog = find.byType(AlertDialog);
    await tester.tap(
      find.descendant(of: plannedDialog, matching: find.text('Close')),
    );
    await tester.pumpAndSettle();

    // The occurrence activity controls can move the goals action beyond the
    // lazily built viewport. Scroll the form until it exists, then require
    // an actual hit-testable control before checking the existing goal route.
    final taskGoals = find.text('Task goals');
    await tester.scrollUntilVisible(
      taskGoals,
      120,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 20,
    );
    await tester.pumpAndSettle();
    expect(taskGoals, findsOneWidget);
    expect(taskGoals.hitTestable(), findsOneWidget);
    await tester.tap(taskGoals.hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Goal workspace'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _revealTask(tester, 'Read 40 pages');
    await tester.tap(find.byTooltip('Start timer').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Timer running'), findsOneWidget);
    expect(
      (await sl<TimeTrackingRepository>().watchActive().first)!.target.id,
      tasks.single.id,
    );
    await tester.tap(find.byTooltip('Stop timer'));
    await tester.pumpAndSettle();
    expect(await sl<TimeTrackingRepository>().watchActive().first, isNull);

    // Archive via the confirmed action, find it under the dedicated filter,
    // and restore it from the same row without touching recorded time.
    final menu = find.byKey(ValueKey(('work-lifecycle', work)));
    await tester.tap(menu.hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive task'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Archive task'));
    await tester.pumpAndSettle();
    expect(
      (await sl<TaskRepository>().getArchived()).getOrElse(() => []).single.id,
      work.id,
    );
    final status = find.byKey(const ValueKey('task-status-filter'));
    await Scrollable.ensureVisible(tester.element(status), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(status.hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archived tasks').last);
    await tester.pumpAndSettle();
    await _revealTask(tester, 'Read 40 pages');
    await tester.tap(menu.hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unarchive task'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Unarchive task'));
    await tester.pumpAndSettle();
    expect(
      (await sl<TaskRepository>().getArchived()).getOrElse(() => []),
      isEmpty,
    );
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    final simpleMode = find.byKey(const ValueKey('settings-mode-simple'));
    expect(simpleMode, findsOneWidget);
    expect(tester.widget<ChoiceChip>(simpleMode).selected, isTrue);
    await tester.enterText(
      find.byKey(const ValueKey('profile-name')),
      'Renamed locally',
    );
    final saveProfile = find.byKey(const ValueKey('settings-save-profile'));
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(tester.element(saveProfile), alignment: 0.5);
    await tester.pumpAndSettle();
    expect(saveProfile.hitTestable(), findsOneWidget);
    await tester.tap(saveProfile.hitTestable());
    await tester.pumpAndSettle();
    expect(
      sl<CurrentUserProvider>().currentUser!.displayName,
      'Renamed locally',
    );
    // Exercise the new Reports composition with a real persisted manual record.
    // Select all dates so the fixed fixture is independent of the host clock.
    final manual = await sl<TimeTrackingRepository>().recordManual(
      sessionId: 'report-smoke-manual',
      from: DateTime.utc(2025, 1, 1, 10),
      until: DateTime.utc(2025, 1, 1, 10, 17),
    );
    manual.fold<void>((failure) => throw StateError(failure.message), (_) {});
    sl<GoRouter>().go(RoutePaths.reports);
    await tester.pumpAndSettle();
    final allDates = find.byKey(const ValueKey('reports-period-all'));
    await tester.ensureVisible(allDates);
    await tester.tap(allDates);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('reports-manual-duration')))
          .data,
      '00:17:00',
    );

    // Today and the exact task association expose its dated comparison.
    // The historical standalone record does not enter the task's actuals.
    final today = find.byKey(const ValueKey('reports-period-today'));
    await tester.ensureVisible(today);
    await tester.tap(today.hitTestable());
    await tester.pumpAndSettle();
    final filters = find.byKey(const ValueKey('reports-more-filters'));
    await tester.ensureVisible(filters);
    await tester.tap(filters.hitTestable());
    await tester.pumpAndSettle();
    final targetFilter = find.byKey(const ValueKey('history-target-filter'));
    await tester.ensureVisible(targetFilter);
    await tester.tap(targetFilter.hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Read 40 pages').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply filters').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Dated plan \u00B7 00:32:00'), findsOneWidget);
    expect(find.text('Allocated days \u00B7 1 of 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}

/// Disposes the synthetic production graph while both real asynchronous I/O
/// and fake-clock stream cancellations can progress. A bounded loop follows
/// the existing occurrence activity fixture; incomplete disposal fails the
/// test instead of allowing the next test to inherit a registered database.
Future<void> _closeRouterFixture(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
  var finished = false;
  Object? failure;
  StackTrace? failureStack;
  final disposal = sl.reset().then<void>(
    (_) {
      finished = true;
    },
    onError: (Object error, StackTrace stack) {
      failure = error;
      failureStack = stack;
      finished = true;
    },
  );
  for (var turn = 0; turn < 300 && !finished; turn++) {
    // Native database cancellation and widget-zone delivery may depend on
    // different clocks. Advance both rather than awaiting a frozen callback.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 25));
  }
  if (!finished) {
    throw StateError('Router fixture disposal did not complete.');
  }
  await disposal;
  if (failure case final error?) {
    Error.throwWithStackTrace(error, failureStack ?? StackTrace.current);
  }
  await tester.pump(Duration.zero);
}

/// Profile-scoped preference storage for the routed smoke-test composition.
/// The real DisplayPreferences notifier remains active; only the platform
/// key/value transport is replaced, as in the calendar and reminder fixtures.
/// This prevents a native plugin channel from leaving the Settings loading
/// indicator active in a widget-test fake-clock environment.
final class _SmokePreferences implements FlutterSecureStorageWrapper {
  /// Isolated values for one synthetic application graph.
  final _values = <String, String>{};

  /// Resolves the current saved value without a platform channel.
  @override
  Future<String?> read(String key) async => _values[key];

  /// Commits a profile-local preference to the synthetic store.
  @override
  Future<void> write({required String key, required String value}) async {
    _values[key] = value;
  }
}

/// Scrolls the actual Tasks viewport until the committed row can be activated.
Future<void> _revealTask(WidgetTester tester, String title) async {
  final task = find.text(title);
  final dashboard = find.byKey(const PageStorageKey('tasks-dashboard-scroll'));
  final scroll = find
      .descendant(of: dashboard, matching: find.byType(Scrollable))
      .first;
  await tester.scrollUntilVisible(task, 160, scrollable: scroll);
  await Scrollable.ensureVisible(tester.element(task), alignment: .55);
  await tester.pumpAndSettle();
  expect(task.hitTestable(), findsOneWidget);
}
