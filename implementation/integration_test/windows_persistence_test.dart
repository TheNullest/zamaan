// Behavior verification for windows persistence. Synthetic fixtures isolate rollback,
// mapping, integrity and lifecycle assertions from production data.
//
import 'dart:io';

import 'package:integration_test/integration_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';
import 'package:zamaan/core/data/database/open_database_native.dart';
import 'package:zamaan/core/di/init_dependencies.imports.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task_goal_repository.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart'
    show DurationGoalTarget, DurationProgress;
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/project_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/category_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/tag_repository.dart';
import 'package:zamaan/main.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/timer_cubit.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart'
    show TimerSessionState;
import 'package:zamaan/shared/domain/entities/user_entity.dart';

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
  // Arrange only synthetic records/connections. Assertions below exercise the
  // named success/failure scenarios; teardown must never remove live user data.
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('native local onboarding, save and database recovery', (
    tester,
  ) async {
    final temporary = await Directory.systemTemp.createTemp(
      'zamaan-native-smoke-',
    );
    final file = File('${temporary.path}/test.sqlite');
    try {
      await init(database: ZamaanDatabase(openNativeDatabase(file)));
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Native validation');
      await tester.tap(find.text('Continue locally'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('task-title')),
        'Persist on Windows',
      );
      await tester.tap(find.text('Manage'));
      await tester.pumpAndSettle();
      for (final (kind, label) in [
        ('project', 'Projects'),
        ('category', 'Categories'),
        ('tag', 'Tags'),
      ]) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey('create-$kind')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('organization-title')),
          'Native $kind',
        );
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
      }
      await tester.pageBack();
      await tester.pumpAndSettle();
      for (final kind in ['project', 'category']) {
        await tester.tap(find.byKey(ValueKey('assign-$kind')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Native $kind').last);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Native tag'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save task'));
      await tester.tap(find.text('Save task'));
      await tester.pumpAndSettle();
      expect(find.text('Persist on Windows'), findsOneWidget);
      await tester.tap(find.text('Persist on Windows'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Task goals'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Task goals'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('duration-target')),
        '45',
      );
      await tester.tap(find.text('Add duration goal'));
      await tester.pumpAndSettle();
      expect(find.text('Duration target: 45m 0s'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Task time history'));
      await tester.tap(find.text('Task time history'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add manual entry'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('time-duration')));
      await tester.enterText(find.byKey(const ValueKey('time-duration')), '20');
      await tester.tap(find.text('Apply duration'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save time'));
      await tester.pumpAndSettle();
      final timeRepository = sl<TimeTrackingRepository>();
      final recorded = (await timeRepository.watchHistory().first).single;
      await tester.tap(
        find.byKey(ValueKey('time-record-${recorded.original.id}')),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Correct record'));
      await tester.tap(find.text('Correct record'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('time-duration')));
      await tester.enterText(find.byKey(const ValueKey('time-duration')), '15');
      await tester.tap(find.text('Apply duration'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('correction-reason')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('correction-reason')),
        'Native review',
      );
      await tester.tap(find.text('Save time'));
      await tester.pumpAndSettle();
      sl<GoRouter>().go(RoutePaths.history);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add manual entry'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save time'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Saved with overlaps:'), findsOneWidget);
      final owner = sl<CurrentUserProvider>().userId;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await sl.reset();
      await init(database: ZamaanDatabase(openNativeDatabase(file)));
      expect(sl<CurrentUserProvider>().userId, owner);
      expect(
        (await sl<TaskRepository>().get()).getOrElse(() => []).single.title,
        'Persist on Windows',
      );
      final task = (await sl<TaskRepository>().get())
          .getOrElse(() => [])
          .single;
      final project = (await sl<ProjectRepository>().get())
          .getOrElse(() => [])
          .single;
      final category = (await sl<CategoryRepository>().get())
          .getOrElse(() => [])
          .single;
      final tag = (await sl<TagRepository>().get()).getOrElse(() => []).single;
      expect(task.projectId, project.id);
      expect(task.categoryId, category.id);
      expect(task.fixedTagIds, [tag.id]);
      final goal = (await sl<TaskGoalRepository>().forTarget(
        WorkTarget.task(task.id),
      )).getOrElse(() => []).single;
      expect(
        (goal.value as DurationGoalTarget).duration,
        const Duration(minutes: 45),
      );
      final recovered = await sl<TimeTrackingRepository>().watchHistory().first;
      expect(recovered.length, 2);
      expect(recovered.where((e) => e.target == null).length, 1);
      final corrected = recovered.singleWhere((e) => e.target != null);
      expect(corrected.original, recorded.original);
      expect(corrected.corrections.single.reason, 'Native review');
      expect(corrected.duration, const Duration(minutes: 15));
      expect(
        (await sl<TaskGoalRepository>().progress(goal))
            .fold((f) => throw f, (value) => (value as DurationProgress).value),
        const Duration(minutes: 15),
      );
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await sl.reset();
      await temporary.delete(recursive: true);
    }
  });
  testWidgets('native timer transitions and retained session recovery', (
    tester,
  ) async {
    // Every graph uses this test's explicit temporary file, never the live
    // support database or preserved Hive development databases.
    final directory = await Directory.systemTemp.createTemp(
      'zamaan-native-timers-',
    );
    final file = File('${directory.path}/timers.sqlite');
    try {
      await init(database: ZamaanDatabase(openNativeDatabase(file)));
      await sl<CurrentUserProvider>().setCurrentUser(
        UserEntity.createLocal(displayName: 'Timer validation'),
      );
      final owner = sl<CurrentUserProvider>().userId;
      final db = sl<ZamaanDatabase>();
      await db.customStatement(
        "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Read',0,1,'medium','pending',0)",
        [owner],
      );
      await db.customStatement(
        "INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms) VALUES ('child',?,'task','Chapter','medium','pending',0)",
        [owner],
      );
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Start timer'));
      await tester.pumpAndSettle();
      final parentId = sl<TimerCubit>().state.active!.id;
      await tester.tap(find.byTooltip('Pause timer'));
      await tester.pumpAndSettle();
      final saved = sl<TimerCubit>().state.timers.single.recorded;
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
      final childId = sl<TimerCubit>().state.active!.id;
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      // Closing composition must retain the running child and paused parent.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await sl.reset();
      await init(database: ZamaanDatabase(openNativeDatabase(file)));
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(sl<TimerCubit>().state.active!.id, childId);
      expect(
        sl<TimerCubit>().state.timers
            .singleWhere((t) => t.session.id == parentId)
            .recorded,
        saved,
      );
      expect(sl<TimerCubit>().state.elapsed.isNegative, isFalse);
      await tester.tap(find.byTooltip('Resume timer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(sl<TimerCubit>().state.active!.id, childId);
      await tester.tap(find.byTooltip('Resume timer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Switch'));
      await tester.pumpAndSettle();
      expect(sl<TimerCubit>().state.active!.id, parentId);
      expect(
        sl<TimerCubit>().state.timers
            .singleWhere((t) => t.session.id == childId)
            .session
            .state,
        TimerSessionState.paused,
      );
      await tester.tap(find.byTooltip('Stop timer'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Resume saved timer'));
      await tester.pumpAndSettle();
      expect(sl<TimerCubit>().state.active!.id, childId);
      await tester.tap(find.byTooltip('Stop saved timer'));
      await tester.pumpAndSettle();
      expect(sl<TimerCubit>().state.timers, isEmpty);
      expect(
        (await sl<TimeTrackingRepository>().history(WorkTarget.task('task')))
            .getOrElse(() => [])
            .length,
        2,
      );
      expect(
        (await sl<TimeTrackingRepository>().history(
          WorkTarget.subtask('child'),
        )).getOrElse(() => []).length,
        2,
      );
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await sl.reset();
      await directory.delete(recursive: true);
    }
  });
}
