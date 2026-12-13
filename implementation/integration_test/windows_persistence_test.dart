// Behavior verification for windows persistence. Synthetic fixtures isolate rollback,
// mapping, integrity and lifecycle assertions from production data.
//
import 'dart:io';

import 'package:integration_test/integration_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/schedule_draft.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';
import 'package:zamaan/core/data/database/open_database_native.dart';
import 'package:zamaan/core/di/init_dependencies.imports.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule_repository.dart';
import 'package:zamaan/features/task_center/data/timezone/platform_device_schedule_zone.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/materialization_window.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_edit.dart';
import 'package:zamaan/features/task_center/domain/usecases/schedule/schedule_edits.dart';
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

/// Pumps the preference read or write through its native completion, then
/// checks the committed mode and any storage error. Menu selection can defer
/// the start of the write until the next frame.
Future<void> _expectDisplayMode(WidgetTester tester, DisplayMode mode) async {
  final preferences = sl<DisplayPreferences>();
  for (
    var attempt = 0;
    attempt < 100 && (preferences.busy || (preferences.mode != mode && preferences.error == null));
    attempt++
  ) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  expect(preferences.busy, isFalse, reason: 'The platform request did not settle.');
  expect(preferences.error, isNull);
  expect(preferences.mode, mode);
}

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
  // Arrange only synthetic records/connections. Assertions below exercise the
  // named success/failure scenarios; teardown must never remove live user data.
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('native device timezone and occurrence edit token survive SQLite reopen', (
    tester,
  ) async {
    // Sample the real Windows channel; do not install a test handler or
    // change the host's timezone. Only a disposable database is reopened.
    final name = await const PlatformDeviceScheduleZone().capture();
    debugPrint('Native device timezone snapshot: $name');
    final directory = await Directory.systemTemp.createTemp('zamaan-zone-');
    final file = File('${directory.path}/materialization.sqlite');
    final target = WorkTarget.task('task');
    const calendar = ScheduleCalendar.gregorian;
    final anchor = CivilDate(2031, 1, 2);
    final ordinal = anchor.dayNumber(calendar);
    var now = DateTime.utc(2030);
    final window = MaterializationWindow(
      from: DateTime.utc(2031, 1, 1),
      until: DateTime.utc(2031, 1, 4),
      civilFrom: ordinal,
      civilUntil: ordinal + 1,
    );
    try {
      await init(database: ZamaanDatabase(openNativeDatabase(file)), clock: () => now);
      final identity = sl<CurrentUserProvider>();
      await identity.setCurrentUser(UserEntity.createLocal(displayName: 'Zone test'));
      await sl<ZamaanDatabase>().customStatement(
        "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Read',0,1,'medium','pending',0)",
        [identity.userId],
      );
      final schedules = sl<ScheduleRepository>();
      final definition = (await schedules.create(
        id: 'travel',
        target: target,
        rule: RecurrenceRule.once(
          calendar: calendar,
          anchor: anchor,
          time: ScheduleTime.point(540, ScheduleZoneMode.device),
        ),
      )).fold((failure) => throw failure, (value) => value);
      final saved = (await schedules.materialize(
        definition,
        window,
      )).fold((failure) => throw failure, (value) => value.single);
      expect(saved.placement.resolvedTimezone, name);
      expect(saved.original!.date, anchor);
      expect(saved.original!.minuteOfDay, 540);

      // Exercise the DI application use case before restarting. The active
      // exception is removed, but the optimistic token must survive on disk.
      final edits = sl<ScheduleEdits>();
      final observed = (await edits.observe(
        definition,
        saved.id,
      )).fold((failure) => throw failure, (value) => value);
      final skipped = (await edits.skip(observed))
          .fold((failure) => throw failure, (value) => value);
      final restored = (await edits.restore(skipped))
          .fold((failure) => throw failure, (value) => value);
      expect(restored.version, 2);
      expect(restored.occurrence, saved);

      // Freeze an uncached prefix on disk. A native reopen must still
      // materialize it with its old nominal rule and recorded context.
      final historical = (await schedules.create(
        id: 'native-frozen-prefix',
        target: target,
        rule: RecurrenceRule(
          calendar: calendar,
          anchor: CivilDate(2030, 1, 1),
          time: ScheduleTime.point(540, ScheduleZoneMode.device),
          frequency: RecurrenceFrequency.daily,
          interval: 1,
          invalidDatePolicy: InvalidDatePolicy.skip,
          occurrenceLimit: 4,
        ),
      )).fold((failure) => throw failure, (value) => value);
      now = DateTime.utc(2030, 1, 3);
      final edited = (await edits.applyAll(
        historical,
        RecurrenceRule(
          calendar: calendar,
          anchor: CivilDate(2030, 1, 1),
          time: ScheduleTime.point(600, ScheduleZoneMode.fixed, timezoneId: 'Etc/UTC'),
          frequency: RecurrenceFrequency.daily,
          interval: 1,
          invalidDatePolicy: InvalidDatePolicy.skip,
          occurrenceLimit: 4,
        ),
        historicalDeviceZone: 'Etc/UTC',
      )).fold((failure) => throw failure, (value) => value);

      // A separate series keeps the cold-prefix assertions below independent
      // of this durable exception. The second version also rules out proving
      // history from a first-move token or a guessed exception timestamp.
      now = DateTime.utc(2029);
      final moveSeries = (await schedules.create(
        id: 'native-frozen-move',
        target: target,
        rule: historical.rule,
      )).fold((failure) => throw failure, (value) => value);
      final toMove = (await schedules.materialize(
        moveSeries,
        MaterializationWindow(
          from: DateTime.utc(2030, 1, 2),
          until: DateTime.utc(2030, 1, 3),
          civilFrom: ordinal,
          civilUntil: ordinal + 1,
        ),
      )).fold((failure) => throw failure, (value) => value.single);
      final beforeMove = (await edits.observe(
        moveSeries,
        toMove.id,
      )).fold((failure) => throw failure, (value) => value);
      final suppressed = (await edits.skip(beforeMove))
          .fold((failure) => throw failure, (value) => value);
      final moved = (await edits.move(
        suppressed,
        ScheduleDestination(
          calendar: calendar,
          date: CivilDate(2030, 1, 3),
          time: ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'Etc/UTC'),
        ),
      )).fold((failure) => throw failure, (value) => value);
      now = DateTime.utc(2030, 1, 4);
      final frozenMove = (await edits.applyAll(
        moveSeries,
        edited.rule,
        historicalDeviceZone: 'Etc/UTC',
      )).fold((failure) => throw failure, (value) => value);

      await sl.reset();
      await init(database: ZamaanDatabase(openNativeDatabase(file)), clock: () => now);
      final reopened = sl<ScheduleRepository>();
      final resumed = sl<ScheduleEdits>();
      // Reopening under a rewound clock cannot undo retention, even when
      // the exception version is greater than one. The failure writes nothing.
      now = DateTime.utc(2030, 1, 3, 8, 59);
      final onDisk = (await resumed.observe(
        frozenMove,
        toMove.id,
      )).fold((failure) => throw failure, (value) => value);
      expect(onDisk.occurrence, moved.occurrence);
      expect(onDisk.version, moved.version);
      expect(
        (await resumed.skip(onDisk)).fold(
          (failure) => (failure as ScheduleEditFailure).reason,
          (_) => throw StateError('The reopened move must remain historical.'),
        ),
        ScheduleEditError.protected,
      );
      final state = (await resumed.observe(
        definition,
        saved.id,
      )).fold((failure) => throw failure, (value) => value);
      expect(state.version, restored.version);
      expect(state.exception, isNull);
      expect(
        (await resumed.skip(observed)).fold(
          (failure) => (failure as ScheduleEditFailure).reason,
          (_) => throw StateError('The pre-restore token should be stale.'),
        ),
        ScheduleEditError.stale,
      );
      final rows = await reopened
          .watchPlacements(
            window.from,
            window.until,
            civilFrom: window.civilFrom,
            civilUntil: window.civilUntil,
            target: target,
          )
          .first;
      expect(rows, [saved]);
      expect(
        (await reopened.materialize(
          definition,
          window,
        )).fold((failure) => throw failure, (value) => value),
        [saved],
      );
      final uncached = (await reopened.materialize(
        edited,
        MaterializationWindow(
          from: DateTime.utc(2030, 1, 1),
          until: DateTime.utc(2030, 1, 3),
          civilFrom: CivilDate(2030, 1, 1).dayNumber(calendar),
          civilUntil: CivilDate(2030, 1, 3).dayNumber(calendar),
        ),
      )).fold((failure) => throw failure, (value) => value);
      expect(uncached.map((item) => item.scheduleRevision), [1, 1]);
      expect(uncached.map((item) => item.startsAt), [
        DateTime.utc(2030, 1, 1, 9),
        DateTime.utc(2030, 1, 2, 9),
      ]);
    } finally {
      await sl.reset();
      await directory.delete(recursive: true);
    }
  });

  testWidgets('native local onboarding, save and database recovery', (tester) async {
    final temporary = await Directory.systemTemp.createTemp('zamaan-native-smoke-');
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
      await tester.enterText(find.byKey(const ValueKey('task-title')), 'Persist on Windows');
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
        await tester.enterText(find.byKey(const ValueKey('organization-title')), 'Native $kind');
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
      await tester.enterText(find.byKey(const ValueKey('duration-target')), '45');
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
      await tester.tap(find.byKey(ValueKey('time-record-${recorded.original.id}')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Correct record'));
      await tester.tap(find.text('Correct record'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('time-duration')));
      await tester.enterText(find.byKey(const ValueKey('time-duration')), '15');
      await tester.tap(find.text('Apply duration'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('correction-reason')));
      await tester.enterText(find.byKey(const ValueKey('correction-reason')), 'Native review');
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
      final task = (await sl<TaskRepository>().get()).getOrElse(() => []).single;
      final project = (await sl<ProjectRepository>().get()).getOrElse(() => []).single;
      final category = (await sl<CategoryRepository>().get()).getOrElse(() => []).single;
      final tag = (await sl<TagRepository>().get()).getOrElse(() => []).single;
      expect(task.projectId, project.id);
      expect(task.categoryId, category.id);
      expect(task.fixedTagIds, [tag.id]);
      final goal = (await sl<TaskGoalRepository>().forTarget(WorkTarget.task(task.id)))
          .getOrElse(() => [])
          .single;
      expect((goal.value as DurationGoalTarget).duration, const Duration(minutes: 45));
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
  testWidgets('native timer transitions and retained session recovery', (tester) async {
    // Every graph uses this test's explicit temporary file, never the live
    // support database or preserved Hive development databases.
    final directory = await Directory.systemTemp.createTemp('zamaan-native-timers-');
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
        sl<TimerCubit>().state.timers.singleWhere((t) => t.session.id == parentId).recorded,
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
        sl<TimerCubit>().state.timers.singleWhere((t) => t.session.id == childId).session.state,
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
        (await sl<TimeTrackingRepository>().history(WorkTarget.subtask('child')))
            .getOrElse(() => [])
            .length,
        2,
      );
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await sl.reset();
      await directory.delete(recursive: true);
    }
  });
  testWidgets('native schedule revisions, moves, skips and identities survive reopen', (
    tester,
  ) async {
    // Bootstrap the production DI graph twice against the same temporary
    // file. The SQLite background isolate must release it at each reset.
    final directory = await Directory.systemTemp.createTemp('zamaan-native-schedules-');
    final file = File('${directory.path}/schedules.sqlite');
    const calendar = ScheduleCalendar.gregorian;
    final target = WorkTarget.task('task');
    final first = CivilDate(2032, 1, 2);
    final second = CivilDate(2032, 1, 3);
    final destination = CivilDate(2032, 1, 4);
    final ordinal = first.dayNumber(calendar);
    try {
      // The editing clock must agree with the explicit floating context.
      await init(
        database: ZamaanDatabase(openNativeDatabase(file)),
        clock: () => DateTime.utc(2032, 1, 2),
      );
      await sl<CurrentUserProvider>().setCurrentUser(
        UserEntity.createLocal(displayName: 'Schedule validation'),
      );
      final owner = sl<CurrentUserProvider>().userId;
      await sl<ZamaanDatabase>().customStatement(
        "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Read',0,1,'medium','pending',0)",
        [owner],
      );
      final repository = sl<ScheduleRepository>();

      /// Supplies known daily floating placements; no agenda expansion runs.
      RecurrenceRule rule(int count) => RecurrenceRule(
        calendar: calendar,
        anchor: first,
        time: const ScheduleTime.date(),
        frequency: RecurrenceFrequency.daily,
        interval: 1,
        invalidDatePolicy: InvalidDatePolicy.skip,
        occurrenceLimit: count,
      );

      final schedule = (await repository.create(
        id: 'series',
        target: target,
        rule: rule(3),
      )).fold((failure) => throw failure, (value) => value);

      /// Supplies a materialized original [date] with a provisional [id].
      ScheduleOccurrence slot(CivilDate date, String id) => ScheduleOccurrence(
        id: id,
        scheduleId: schedule.id,
        scheduleRevision: 1,
        original: OriginalScheduleSlot(originRevision: 1, calendar: calendar, date: date),
        placement: SchedulePlacement.date(date.dayNumber(calendar)),
      );

      for (final (date, id) in [(first, 'moved'), (second, 'skipped')]) {
        final saved = (await repository.saveOccurrence(slot(date, id)))
            .fold((failure) => throw failure, (value) => value);
        expect(saved.id, id);
      }
      final moved = (await repository.overrideOccurrence(
        schedule,
        'moved',
        expectedVersion: null,
        destination: ScheduleDestination(
          date: destination,
          calendar: calendar,
          time: const ScheduleTime.date(),
        ),
        placement: SchedulePlacement.date(destination.dayNumber(calendar)),
        civilToday: ordinal,
      )).fold((failure) => throw failure, (value) => value);
      expect(moved.version, 1);
      expect(
        (await repository.overrideOccurrence(
          schedule,
          'skipped',
          expectedVersion: null,
          civilToday: ordinal,
        )).isRight(),
        isTrue,
      );
      expect((await repository.revise(schedule, rule(5), civilToday: ordinal)).isRight(), isTrue);

      await sl.reset();
      await init(database: ZamaanDatabase(openNativeDatabase(file)));
      expect(sl<CurrentUserProvider>().userId, owner);
      final reopened = sl<ScheduleRepository>();
      final current = (await reopened.forTarget(target))
          .fold((failure) => throw failure, (value) => value.single);
      expect(current.revision, 2);
      expect(current.rule, rule(5));
      final agenda = await reopened
          .watchPlacements(
            DateTime.utc(2032, 1, 2),
            DateTime.utc(2032, 1, 5),
            civilFrom: ordinal,
            civilUntil: ordinal + 3,
            target: target,
          )
          .first;
      expect(agenda.single.id, 'moved');
      expect(agenda.single.nominalKey, moved.nominalKey);
      expect(agenda.single.placement.civilDay, ordinal + 2);
      expect(agenda.single.startsAt, isNull);
      final skip = (await reopened.exceptionFor('skipped'))
          .fold((failure) => throw failure, (value) => value);
      expect(skip?.version, 1);
      expect(skip?.destination, isNull);
      expect(await sl<ZamaanDatabase>().customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    } finally {
      await sl.reset();
      await directory.delete(recursive: true);
    }
  });
  testWidgets(
    'native schedule editor saves an independent subtask rule and reopens its display mode',
    (tester) async {
      // This test uses the default production graph and real Windows plugin.
      // Keep SQLite temporary and limit platform storage to one new profile key.
      final directory = await Directory.systemTemp.createTemp('zamaan-native-schedule-editor-');
      final sqlite = File('${directory.path}/editor.sqlite');
      final profile = UserEntity.createLocal(displayName: 'Schedule editor validation');
      const storage = FlutterSecureStorage();
      final preferenceKey = 'display-mode.v1.${profile.id}';
      try {
        // Register cleanup only after verifying the key didn't exist so the
        // test cannot delete another profile's existing preference.
        expect(await storage.read(key: preferenceKey), isNull);
        addTearDown(() async {
          await storage.delete(key: preferenceKey);
          expect(await storage.read(key: preferenceKey), isNull);
        });
        await init(database: ZamaanDatabase(openNativeDatabase(sqlite)));
        await sl<CurrentUserProvider>().setCurrentUser(profile);
        await _expectDisplayMode(tester, DisplayMode.simple);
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
        await tester.pumpWidget(const MyApp());
        await tester.pumpAndSettle();
        sl<GoRouter>().push('${RoutePaths.taskForm}?id=task');
        await tester.pumpAndSettle();
        // Reveal the actionable child button inside the editor viewport. The
        // schedule section can extend past the footer in a short window.
        final add = find.byKey(
          ValueKey(('add-schedule', WorkTarget.subtask('child'))),
        );
        final editorScroll = find
            .descendant(
              of: find.byKey(const PageStorageKey('task-editor-scroll')),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(add, 180, scrollable: editorScroll);
        await Scrollable.ensureVisible(tester.element(add), alignment: .5);
        await tester.pumpAndSettle();
        expect(add.hitTestable(), findsOneWidget);
        await tester.tap(add.hitTestable());
        await tester.pumpAndSettle();
        expect(find.text('Subtask schedule'), findsOneWidget);
        await tester.tap(find.text('Simple Mode'));
        await tester.pumpAndSettle();
        final advanced = find.text('Advanced Mode').hitTestable();
        expect(advanced, findsOneWidget);
        await tester.tap(advanced);
        await _expectDisplayMode(tester, DisplayMode.advanced);
        expect(await storage.read(key: preferenceKey), DisplayMode.advanced.name);
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const ValueKey(ScheduleField.date)), '2030-04-04');
        await tester.tap(find.text('Save schedule'));
        await tester.pumpAndSettle();
        expect(find.text('Edit task'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await sl.reset();

        // Recreate the graph, forcing a fresh native read rather than checking
        // the ChangeNotifier instance that wrote the preference.
        await init(database: ZamaanDatabase(openNativeDatabase(sqlite)));
        final repository = sl<ScheduleRepository>();
        final task = await repository.forTarget(WorkTarget.task('task'));
        final child = await repository.forTarget(WorkTarget.subtask('child'));
        expect(task.getOrElse(() => []), isEmpty);
        expect(child.getOrElse(() => []).single.rule.anchor, CivilDate(2030, 4, 4));
        await _expectDisplayMode(tester, DisplayMode.advanced);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await sl.reset();
        await directory.delete(recursive: true);
      }
    },
  );
}
