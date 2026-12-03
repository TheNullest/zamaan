// Behavior verification for task goals workflow. Synthetic fixtures isolate rollback,
// mapping, integrity and lifecycle assertions from production data.
//
import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/features/task_center/data/repositories/drift_task_goal_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_time_tracking_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/work_record_access.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/presentation/goals/quantity_input.dart';
import 'package:zamaan/features/task_center/presentation/goals/task_goals_cubit.dart';
import 'package:zamaan/features/task_center/presentation/goals/task_goals_view.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
  // Arrange only synthetic records/connections. Assertions below exercise the
  // named success/failure scenarios; teardown must never remove live user data.
  late ZamaanDatabase database;
  late DriftLocalIdentity identity;
  late DriftTaskGoalRepository repository;
  late DriftTimeTrackingRepository time;
  final target = WorkTarget.task('task');

  setUp(() async {
    database = ZamaanDatabase(NativeDatabase.memory());
    await database.initialize();
    identity = DriftLocalIdentity(SqlStore(database));
    await identity.createLocalUser(
      UserEntity.createLocal(displayName: 'Local'),
    );
    await database.customStatement(
      "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Read',0,1,'medium','pending',0)",
      [identity.userId],
    );
    await database.customStatement(
      "INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms) VALUES ('child',?,'task','Chapter','medium','pending',0)",
      [identity.userId],
    );
    final access = WorkRecordAccess(SqlStore(database), identity);
    repository = DriftTaskGoalRepository(access);
    time = DriftTimeTrackingRepository(access);
  });

  tearDown(() async {
    await identity.dispose();
    await database.close();
  });

  test('decimal quantities remain exact and reject rounding or overflow', () {
    expect(parseQuantity('0.29', 2), 29);
    expect(parseQuantity('12.3', 3), 12300);
    expect(formatQuantity(29, 2), '0.29');
    expect(formatQuantity(12300, 3), '12.300');
    expect(parseQuantity('9007199254740991', 0), 9007199254740991);
    for (final invalid in [
      '0',
      '-1',
      '1.001',
      '1e3',
      'NaN',
      '9007199254740992',
    ]) {
      expect(() => parseQuantity(invalid, 2), throwsArgumentError);
    }
  });

  test(
    'goal streams publish committed changes and isolate subtask progress',
    () async {
      final snapshots = <List<TaskGoal>>[];
      final subscription = repository
          .watchForTarget(target)
          .listen(snapshots.add);
      addTearDown(subscription.cancel);
      await repository.watchForTarget(target).first;
      await expectLater(
        database.transaction(() async {
          final result = await repository.create(
            id: 'rolled-back',
            target: target,
            scope: TaskGoalScope.cumulative,
            value: DurationGoalTarget(const Duration(minutes: 5)),
          );
          expect(result.isRight(), isTrue);
          throw StateError('Abort after repository write');
        }),
        throwsStateError,
      );

      final parent = (await repository.create(
        id: 'parent-goal',
        target: target,
        scope: TaskGoalScope.cumulative,
        value: DurationGoalTarget(const Duration(minutes: 5)),
      )).getOrElse(() => throw StateError('Goal creation failed'));
      final child = (await repository.create(
        id: 'child-goal',
        target: WorkTarget.subtask('child'),
        scope: TaskGoalScope.cumulative,
        value: DurationGoalTarget(const Duration(minutes: 2)),
      )).getOrElse(() => throw StateError('Goal creation failed'));
      final progress = StreamIterator(repository.watchProgress(child));
      addTearDown(progress.cancel);
      expect(await progress.moveNext(), isTrue);
      expect((progress.current as DurationProgress).value, Duration.zero);
      final updated = progress.moveNext();
      expect(
        (await time.recordManual(
          sessionId: 'manual',
          target: WorkTarget.subtask('child'),
          from: DateTime.utc(2026),
          until: DateTime.utc(2026).add(const Duration(minutes: 3)),
        )).isRight(),
        isTrue,
      );
      expect(await updated.timeout(const Duration(seconds: 5)), isTrue);
      expect(
        (progress.current as DurationProgress).value,
        const Duration(minutes: 3),
      );
      final parentProgress = await repository.watchProgress(parent).first;
      expect((parentProgress as DurationProgress).value, Duration.zero);
      expect(
        snapshots.expand((rows) => rows).any((g) => g.id == 'rolled-back'),
        isFalse,
      );
    },
  );

  test(
    'Cubit rejects duplicate submission and updates after committed progress',
    () async {
      final cubit = TaskGoalsCubit(
        repository: repository,
        target: WorkTarget.subtask('child'),
      );
      addTearDown(cubit.close);
      await cubit.stream.firstWhere((s) => !s.loading);
      expect(await cubit.createUnit('pages', 0), isTrue);
      final unit = cubit.state.units.single;
      final creating = cubit.createQuantity('10', unit);
      expect(await cubit.createQuantity('10', unit), isFalse);
      expect(await creating, isTrue);
      if (cubit.state.goals.isEmpty) {
        await cubit.stream.firstWhere((s) => s.goals.isNotEmpty);
      }
      final goal = cubit.state.goals.single;
      final updated = cubit.stream.firstWhere(
        (s) =>
            s.progress[goal.id] is QuantityProgress &&
            (s.progress[goal.id] as QuantityProgress).minorUnits == 12,
      );
      expect(await cubit.record(goal, '12', unit), isTrue);
      await updated.timeout(const Duration(seconds: 5));
      expect((await repository.history(goal.id)).getOrElse(() => []).length, 1);
      expect(
        (await database
                .customSelect(
                  "SELECT status_code FROM subtasks WHERE id='child'",
                )
                .getSingle())
            .read<String>('status_code'),
        'pending',
      );
    },
  );

  testWidgets(
    'goal entry preserves failed drafts and displays saved progress',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: TaskGoalsView(
            createCubit: () =>
                TaskGoalsCubit(repository: repository, target: target),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('duration-target')),
        '30',
      );
      await tester.tap(find.text('Add duration goal'));
      await tester.pumpAndSettle();
      expect(find.text('Duration target: 30m 0s'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('unit-name')));
      await tester.enterText(find.byKey(const ValueKey('unit-name')), 'pages');
      await tester.ensureVisible(find.text('Save unit'));
      await tester.tap(find.text('Save unit'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('quantity-target')));
      await tester.enterText(
        find.byKey(const ValueKey('quantity-target')),
        '10',
      );
      await tester.ensureVisible(find.text('Add quantity goal'));
      await tester.tap(find.text('Add quantity goal'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('quantity-progress')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('quantity-progress')),
        '12',
      );
      await database.customStatement(
        '''CREATE TEMP TRIGGER fail_progress
      BEFORE INSERT ON goal_progress BEGIN SELECT RAISE(ABORT, 'Injected failure'); END''',
      );
      await tester.ensureVisible(find.text('Record progress'));
      await tester.tap(find.text('Record progress'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('goal-error')), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('quantity-progress')))
            .controller!
            .text,
        '12',
      );
      await database.customStatement('DROP TRIGGER fail_progress');
      await tester.ensureVisible(find.text('Record progress'));
      await tester.tap(find.text('Record progress'));
      await tester.pumpAndSettle();
      expect(find.text('Progress: 12 pages'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('quantity-progress')))
            .controller!
            .text,
        isEmpty,
      );
      expect(
        (await database
                .customSelect("SELECT status_code FROM tasks WHERE id='task'")
                .getSingle())
            .read<String>('status_code'),
        'pending',
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}
