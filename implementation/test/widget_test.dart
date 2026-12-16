// Behavior verification for widget. Synthetic fixtures isolate rollback, mapping, integrity
// and lifecycle assertions from production data.
//
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/features/auth/domain/repositories/user_repository.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';
import 'package:zamaan/core/di/init_dependencies.imports.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';
import 'package:zamaan/main.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/preferences/regional_preferences.dart';

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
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

  testWidgets('local onboarding and task editing persist through Drift', (
    tester,
  ) async {
    await init(
      database: ZamaanDatabase(NativeDatabase.memory()),
      preferenceStorage: _SmokePreferences(),
    );
    addTearDown(() => sl.reset());
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Local profile');
    await tester.tap(find.text('Continue locally'));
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
    expect(find.text('Read 30 pages'), findsOneWidget);
    final tasks = (await sl<TaskRepository>().get()).getOrElse(() => []);
    expect(tasks.single.title, 'Read 30 pages');
    expect(tasks.single.isNew, false);
    await tester.tap(find.text('Read 30 pages'));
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
    expect(find.text('Read 40 pages'), findsOneWidget);
    expect((await sl<TaskRepository>().get()).getOrElse(() => []).length, 1);
    await tester.tap(find.text('Read 40 pages'));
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
    await tester.tap(find.byTooltip('Start timer'));
    await tester.pumpAndSettle();
    expect(find.text('Timer running'), findsOneWidget);
    expect(
      (await sl<TimeTrackingRepository>().watchActive().first)!.target.id,
      tasks.single.id,
    );
    await tester.tap(find.byTooltip('Stop timer'));
    await tester.pumpAndSettle();
    expect(await sl<TimeTrackingRepository>().watchActive().first, isNull);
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
