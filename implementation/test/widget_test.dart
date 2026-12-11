// Behavior verification for widget. Synthetic fixtures isolate rollback, mapping, integrity
// and lifecycle assertions from production data.
//
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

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
        // Drain Drift's deferred query-cache removal in the same fake clock
        // that registered it, before the fixture leaves the widget test zone.
        await tester.pumpWidget(const SizedBox.shrink());
        final disposal = sl.reset();
        await tester.pumpAndSettle();
        await tester.pump(Duration.zero);
        await disposal;
      }
    },
  );

  testWidgets('local onboarding and task editing persist through Drift', (
    tester,
  ) async {
    await init(database: ZamaanDatabase(NativeDatabase.memory()));
    addTearDown(() => sl.reset());
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Local profile');
    await tester.tap(find.text('Continue locally'));
    await tester.pumpAndSettle();
    expect(find.text('No tasks yet. Add your first task.'), findsOneWidget);
    await tester.tap(find.byType(FloatingActionButton));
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
    expect(find.text('Cumulative goals'), findsOneWidget);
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
    await tester.enterText(
      find.byKey(const ValueKey('profile-name')),
      'Renamed locally',
    );
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(
      sl<CurrentUserProvider>().currentUser!.displayName,
      'Renamed locally',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
