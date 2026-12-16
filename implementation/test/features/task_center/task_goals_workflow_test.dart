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

  // A competing writer advances the revision while a draft is open. Retain
  // both amounts and permanently revoke the route on logout and return.
  test(
    '7.6-C stale revision and profile return cannot mutate a goal',
    () async {
      final cubit = TaskGoalsCubit(
        repository: repository,
        target: target,
        identity: identity,
      );
      addTearDown(cubit.close);
      await cubit.stream.firstWhere((s) => !s.loading);
      final observed = cubit.stream.firstWhere((s) => s.goals.isNotEmpty);
      expect(
        await cubit.createDuration('10', TaskGoalScope.occurrence),
        isTrue,
      );
      final original = (await observed).goals.single;
      expect(await cubit.createDuration('5'), isFalse);
      expect(
        (await repository.revise(
          original,
          DurationGoalTarget(const Duration(minutes: 15)),
        )).isRight(),
        isTrue,
      );
      expect(await cubit.revise(original, '25'), isFalse);
      final owner = identity.currentUser!;
      final revoked = cubit.stream.firstWhere((s) => s.revoked);
      await identity.setCurrentUser(null);
      await identity.setCurrentUser(owner);
      expect((await revoked).goals, isEmpty);
      expect(await cubit.createUnit('stale', 1), isFalse);
      expect(
        (await repository.revisions(original.id)).getOrElse(() => []).length,
        2,
      );
    },
  );

  // Exercise wrapping, exact precision and immutable quantity units with
  // the real SQLite repository under a compact RTL host.
  testWidgets('7.6-C quantity scope and fixed scale revision in compact RTL', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(340, 720);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final unit = QuantityUnit(id: 'km', label: 'Kilometres', decimalPlaces: 2);
    expect((await repository.createUnit(unit)).isRight(), isTrue);
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(1.6)),
            child: TaskGoalsView(
              createCubit: () =>
                  TaskGoalsCubit(repository: repository, target: target),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder control) async {
      await tester.ensureVisible(control);
      await tester.pumpAndSettle();
      await tester.tap(control.hitTestable());
      await tester.pumpAndSettle();
    }

    await tap(find.byKey(const ValueKey('quantity-occurrence')));
    final field = find.byKey(const ValueKey('quantity-target'));
    await tester.enterText(field, '3.005');
    await tap(find.text('Add quantity goal'));
    expect(find.byKey(const ValueKey('goal-error')), findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, '3.005');
    await tester.enterText(field, '3.05');
    await tap(find.text('Add quantity goal'));
    await tap(find.text('Target history & edit'));
    await tester.enterText(find.byType(TextField).first, '4.20');
    await tap(find.text('Review revision'));
    await tap(find.text('Confirm revision'));
    final goal = (await repository.forTarget(target))
        .getOrElse(() => [])
        .single;
    expect(goal.scope, TaskGoalScope.occurrence);
    expect(goal.value, QuantityGoalTarget(minorUnits: 420, unitId: unit.id));
    expect(goal.revision, 2);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  test('decimal quantities remain exact and reject rounding or overflow', () {
    expect(parseQuantity('0.29', 2), 29);
    expect(parseQuantity('۱۲٫۳۴', 2), 1234);
    expect(parseQuantity('١٢.٣٤', 2), 1234);
    expect(parseQuantity(' ۱۷ ', 0), 17);
    expect(parseQuantity('۹۰۰۷۱۹۹۲۵۴۷۴۰۹۹۱', 0), 9007199254740991);
    for (final invalid in ['۱٬۰۰۰', '۱,۲', '۱٫۰۰۱', '−۱', '۱e۳', '۱ ۲', '۰']) {
      expect(() => parseQuantity(invalid, 2), throwsArgumentError);
    }
    expect(() => parseQuantity('1', -1), throwsArgumentError);
    expect(() => parseQuantity('1', 7), throwsArgumentError);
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
      await tester.ensureVisible(find.text('Add duration goal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add duration goal').hitTestable());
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
      // Actual achievement remains 120%, while the accessible bar is full.
      expect(find.text('Target reached · 120%'), findsOneWidget);
      final fullMeter = find.byWidgetPredicate(
        (widget) =>
            widget is LinearProgressIndicator &&
            widget.semanticsValue == '100%',
      );
      expect(fullMeter, findsOneWidget);
      expect(tester.widget<LinearProgressIndicator>(fullMeter).value, 1.0);
      expect(tester.takeException(), isNull);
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

  // An old cumulative definition must not admit new work after revision, but
  // historical corrections and idempotent replay keep the original revision.
  test('cumulative quantity correction retains revision and route guard rolls back', () async {
    final unit = QuantityUnit(id: 'pages', label: 'Pages', decimalPlaces: 2);
    expect((await repository.createUnit(unit)).isRight(), isTrue);
    final first = (await repository.create(
      id: 'cumulative',
      target: target,
      scope: TaskGoalScope.cumulative,
      value: QuantityGoalTarget(minorUnits: 1000, unitId: unit.id),
    )).getOrElse(() => throw StateError('Goal creation failed'));
    final original = GoalProgressRecord(
      id: 'original',
      goalId: first.id,
      goalRevision: first.revision,
      delta: 250,
      recordedAt: DateTime.utc(2026),
    );
    expect((await repository.record(original)).isRight(), isTrue);
    final current = (await repository.revise(
      first,
      QuantityGoalTarget(minorUnits: 2000, unitId: unit.id),
    )).getOrElse(() => throw StateError('Revision failed'));
    expect((await repository.record(original)).isRight(), isTrue);
    expect(
      (await repository.record(
        GoalProgressRecord(
          id: 'stale',
          goalId: first.id,
          goalRevision: first.revision,
          delta: 1,
          recordedAt: DateTime.utc(2026),
        ),
      )).isLeft(),
      isTrue,
    );
    final cubit = TaskGoalsCubit(
      repository: repository,
      target: target,
      identity: identity,
    );
    addTearDown(cubit.close);
    if (cubit.state.loading) {
      await cubit.stream.firstWhere((s) => !s.loading);
    }
    expect(cubit.state.goals.single, current);
    expect(
      await cubit.correctCumulative(
        current,
        original,
        '۳٫۰۰',
        unit,
        subtract: true,
      ),
      isFalse,
    );
    expect(
      await cubit.correctCumulative(
        current,
        original,
        '۲٫۵۰',
        unit,
        subtract: true,
      ),
      isTrue,
    );
    final rows = (await repository.history(first.id)).getOrElse(() => []);
    expect(rows.length, 2);
    expect(rows.singleWhere((r) => r.id == original.id), original);
    final correction = rows.singleWhere((r) => r.correctionOf == original.id);
    expect(correction.goalRevision, first.revision);
    expect(correction.delta, -250);
    expect(
      ((await repository.progress(current)).getOrElse(
        () => throw StateError('Progress read failed'),
      ) as QuantityProgress).minorUnits,
      0,
    );
    // Reject a route revoked during the owning transaction, not just before it.
    var checks = 0;
    final blocked = await repository.record(
      GoalProgressRecord(
        id: 'revoked',
        goalId: first.id,
        goalRevision: current.revision,
        delta: 1,
        recordedAt: DateTime.utc(2026),
      ),
      current: () => ++checks == 1,
    );
    expect(blocked.isLeft(), isTrue);
    expect(checks, 2);
    expect((await repository.history(first.id)).getOrElse(() => []).length, 2);
    expect(
      (await database
              .customSelect("SELECT status_code FROM tasks WHERE id='task'")
              .getSingle())
          .read<String>('status_code'),
      'pending',
    );
  });

  // Real Persian locale and exact numeric entry. A failed subtraction must
  // retain both the draft and the original; a subsequent valid one appends.
  testWidgets(
    'cumulative audit correction is explicit and retains Persian draft on failure',
    (tester) async {
      final unit = QuantityUnit(id: 'pages', label: 'صفحه', decimalPlaces: 2);
      expect((await repository.createUnit(unit)).isRight(), isTrue);
      final goal = (await repository.create(
        id: 'cumulative',
        target: target,
        scope: TaskGoalScope.cumulative,
        value: QuantityGoalTarget(minorUnits: 1000, unitId: unit.id),
      )).getOrElse(() => throw StateError('Goal creation failed'));
      final original = GoalProgressRecord(
        id: 'audit-original',
        goalId: goal.id,
        goalRevision: goal.revision,
        delta: 150,
        recordedAt: DateTime.utc(2026),
      );
      expect((await repository.record(original)).isRight(), isTrue);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fa'),
          supportedLocales: const [Locale('en'), Locale('fa')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: TaskGoalsView(
            createCubit: () =>
                TaskGoalsCubit(repository: repository, target: target),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Bring each control into the single workspace scroll viewport before use.
      Future<void> tapKey(String key) async {
        final finder = find.byKey(ValueKey(key));
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder.hitTestable());
        await tester.pumpAndSettle();
      }

      // Persian visible digits and canonical range semantics must coexist.
      expect(find.text('کمتر از هدف · ۱۵%'), findsOneWidget);
      final meter = find.byWidgetPredicate(
        (widget) =>
            widget is LinearProgressIndicator && widget.semanticsValue == '15%',
      );
      expect(meter, findsOneWidget);
      expect(tester.takeException(), isNull);
      await tapKey('open-cumulative-quantity-history');
      final refresh = find.text('تازه‌سازی تاریخچه');
      await tester.ensureVisible(refresh);
      await tester.pumpAndSettle();
      await tester.tap(refresh.hitTestable());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tapKey('correct-cumulative-audit-original');
      final field = find.byKey(const ValueKey('cumulative-correction-amount'));
      final save = find.byKey(const ValueKey('save-cumulative-correction'));
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      await tester.ensureVisible(field);
      await tester.enterText(field, '۲٫۰۰');
      await tapKey('cumulative-correction-subtract');
      await tapKey('save-cumulative-correction');
      expect(tester.widget<TextField>(field).controller!.text, '۲٫۰۰');
      expect(find.text('پیشرفت نمی‌تواند منفی شود.'), findsWidgets);
      expect((await repository.history(goal.id)).getOrElse(() => []).length, 1);
      await tester.ensureVisible(field);
      await tester.enterText(field, '۱٫۵۰');
      await tapKey('save-cumulative-correction');
      final history = (await repository.history(goal.id)).getOrElse(() => []);
      expect(history.length, 2);
      expect(history.singleWhere((r) => r.id == original.id), original);
      expect(
        history.singleWhere((r) => r.correctionOf == original.id).delta,
        -150,
      );
      expect(find.text('پیشرفت: ۰٫۰۰ صفحه'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );

  // Same-millisecond identities must remain distinct at a page boundary. An
  // append between page reads must not shift older rows as an OFFSET would.
  test(
    'cumulative audit keyset pages preserve ties and original corrections',
    () async {
      final unit = QuantityUnit(
        id: 'page-unit',
        label: 'Pages',
        decimalPlaces: 0,
      );
      expect((await repository.createUnit(unit)).isRight(), isTrue);
      final goal = (await repository.create(
        id: 'paged',
        target: target,
        scope: TaskGoalScope.cumulative,
        value: QuantityGoalTarget(minorUnits: 100, unitId: unit.id),
      )).getOrElse(() => throw StateError('Goal creation failed'));
      final stamp = DateTime.utc(2026, 12, 1);
      final records = [
        for (var i = 0; i < 7; i++)
          GoalProgressRecord(
            id: 'row-$i',
            goalId: goal.id,
            goalRevision: goal.revision,
            delta: 1,
            recordedAt: stamp,
          ),
      ];
      for (final row in records) {
        expect((await repository.record(row)).isRight(), isTrue);
      }
      final first = (await repository.cumulativeHistoryPage(
        goal.id,
        limit: 3,
      )).getOrElse(() => throw StateError('Page read failed'));
      expect(first.rows.map((r) => r.id), ['row-6', 'row-5', 'row-4']);
      expect(first.hasOlder, isTrue);
      final correction = GoalProgressRecord(
        id: 'new-correction',
        goalId: goal.id,
        goalRevision: goal.revision,
        delta: -1,
        recordedAt: stamp.add(const Duration(seconds: 1)),
        correctionOf: records.first.id,
      );
      expect((await repository.record(correction)).isRight(), isTrue);
      final second = (await repository.cumulativeHistoryPage(
        goal.id,
        before: first.rows.last,
        limit: 3,
      )).getOrElse(() => throw StateError('Page read failed'));
      expect(second.rows.map((r) => r.id), ['row-3', 'row-2', 'row-1']);
      expect(second.hasOlder, isTrue);
      final last = (await repository.cumulativeHistoryPage(
        goal.id,
        before: second.rows.last,
        limit: 3,
      )).getOrElse(() => throw StateError('Page read failed'));
      expect(last.rows.single, records.first);
      expect(last.hasOlder, isFalse);
      final latest = (await repository.cumulativeHistoryPage(goal.id))
          .getOrElse(() => throw StateError('Page read failed'));
      expect(latest.rows.first, correction);
      expect(latest.rows.length, 8);
      expect((await repository.history(goal.id)).getOrElse(() => []).length, 8);
      expect(
        ((await repository.progress(goal)).getOrElse(
          () => throw StateError('Progress read failed'),
        ) as QuantityProgress).minorUnits,
        6,
      );
      expect(
        (await repository.cumulativeHistoryPage(goal.id, limit: 0)).isLeft(),
        isTrue,
      );
      expect(
        (await repository.cumulativeHistoryPage(goal.id, limit: 101)).isLeft(),
        isTrue,
      );
      expect(
        (await repository.cumulativeHistoryPage(
          'other',
          before: records.first,
        )).isLeft(),
        isTrue,
      );
      final owner = identity.currentUser!;
      await identity.setCurrentUser(null);
      await identity.createLocalUser(
        UserEntity.createLocal(displayName: 'Other'),
      );
      final foreign = (await repository.cumulativeHistoryPage(goal.id))
          .getOrElse(() => throw StateError('Page read failed'));
      expect(foreign.rows, isEmpty);
      await identity.setCurrentUser(null);
      await identity.setCurrentUser(owner);
    },
  );

  // The actual goal workspace renders a bounded page and can return from an
  // older page to the newest without changing any saved activity.
  testWidgets('cumulative history browses older and newer bounded pages', (
    tester,
  ) async {
    final unit = QuantityUnit(
      id: 'paged-unit',
      label: 'Pages',
      decimalPlaces: 0,
    );
    expect((await repository.createUnit(unit)).isRight(), isTrue);
    final goal = (await repository.create(
      id: 'paged-view',
      target: target,
      scope: TaskGoalScope.cumulative,
      value: QuantityGoalTarget(minorUnits: 100, unitId: unit.id),
    )).getOrElse(() => throw StateError('Goal creation failed'));
    for (var i = 0; i < 26; i++) {
      expect(
        (await repository.record(
          GoalProgressRecord(
            id: 'page-$i',
            goalId: goal.id,
            goalRevision: goal.revision,
            delta: 1,
            recordedAt: DateTime.utc(2026).add(Duration(seconds: i)),
          ),
        )).isRight(),
        isTrue,
      );
    }
    await tester.pumpWidget(
      MaterialApp(
        home: TaskGoalsView(
          createCubit: () =>
              TaskGoalsCubit(repository: repository, target: target),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Use real hit-tested taps after bringing the toolbar into view.
    Future<void> tapKey(String key) async {
      final finder = find.byKey(ValueKey(key));
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      expect(finder.hitTestable(), findsOneWidget);
      await tester.tap(finder.hitTestable());
      await tester.pumpAndSettle();
    }

    await tapKey('open-cumulative-quantity-history');
    expect(
      find.byKey(const ValueKey('cumulative-quantity-row-page-25')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('cumulative-quantity-row-page-0')),
      findsNothing,
    );
    await tapKey('quantity-history-older');
    expect(
      find.byKey(const ValueKey('cumulative-quantity-row-page-0')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('cumulative-quantity-row-page-25')),
      findsNothing,
    );
    expect(
      tester
          .widget<TextButton>(
            find.byKey(const ValueKey('quantity-history-older')),
          )
          .onPressed,
      isNull,
    );
    await tapKey('quantity-history-newer');
    expect(
      find.byKey(const ValueKey('cumulative-quantity-row-page-25')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('cumulative-quantity-row-page-0')),
      findsNothing,
    );
    expect((await repository.history(goal.id)).getOrElse(() => []).length, 26);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  // Real locale, dark theme and viewport changes exercise one retained draft.
  // The target stays uncommitted throughout resizing; the repository is isolated.
  testWidgets(
    'goal workspace preserves draft across Persian adaptive layouts',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fa'),
          supportedLocales: const [Locale('en'), Locale('fa')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: ThemeData.dark(),
          home: TaskGoalsView(
            createCubit: () =>
                TaskGoalsCubit(repository: repository, target: target),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('duration-target'));
      final layout = find.byKey(const ValueKey('goals-responsive-layout'));
      expect(tester.widget<Flex>(layout).direction, Axis.vertical);
      expect(Directionality.of(tester.element(field)), TextDirection.rtl);
      expect(find.text('افزودن هدف زمانی'), findsOneWidget);
      await tester.ensureVisible(field);
      await tester.enterText(field, '۱۷');
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pumpAndSettle();
      expect(tester.widget<Flex>(layout).direction, Axis.horizontal);
      expect(tester.widget<TextField>(field).controller!.text, '۱۷');
      final save = find.text('افزودن هدف زمانی');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save.hitTestable());
      await tester.pumpAndSettle();
      final saved = (await repository.forTarget(target))
          .getOrElse(() => [])
          .single;
      expect(saved.value, DurationGoalTarget(const Duration(minutes: 17)));
      expect(find.textContaining('هدف زمانی: '), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}
