// Composition root for storage, local identity, repositories, workflow factories and
// navigation. Owns disposal and exposes services only after storage initialization.
//
import 'package:zamaan/features/task_center/presentation/calendar/calendar_navigation.dart';
import 'package:zamaan/features/task_center/presentation/calendar/calendar_cubit.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';
import 'package:zamaan/core/data/database/open_database.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/features/auth/domain/repositories/user_repository.dart';
import 'package:zamaan/features/auth/domain/usecases/user/create_local_user_use_case.dart';
import 'package:zamaan/features/auth/presentation/viewmodels/auth_bootstrap_viewmodel.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_records.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_subtask_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_project_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_category_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_tag_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/subtask_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_editor.dart';
import 'package:zamaan/features/task_center/domain/repositories/project_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/category_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/tag_repository.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/task_form/task_form_cubit.dart';
import 'package:zamaan/shared/presentation/navigation/router.dart';
import 'package:zamaan/shared/presentation/navigation/router_refresh_notifier.dart';
import 'package:zamaan/features/task_center/data/repositories/work_record_access.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_goal_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_schedule_repository.dart';
import 'package:zamaan/features/task_center/data/timezone/platform_device_schedule_zone.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_time_tracking_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task_goal_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule_repository.dart';
import 'package:zamaan/features/task_center/domain/usecases/schedule/schedule_edits.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_timezone.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/presentation/goals/task_goals_cubit.dart';
import 'package:zamaan/features/task_center/presentation/organization/organization_cubit.dart';
import 'package:zamaan/features/task_center/presentation/history/time_history_cubit.dart';
import 'package:zamaan/features/task_center/presentation/history/time_entry_editor.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/timer_cubit.dart';
import 'package:zamaan/features/reminders/application/reminder_contracts.dart';
import 'package:zamaan/features/reminders/application/reminder_cubit.dart';
import 'package:zamaan/features/reminders/data/drift_reminder_repository.dart';
import 'package:zamaan/features/reminders/data/platform_reminder_gateway.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_temporal_resolver.dart';
import 'package:zamaan/features/task_center/data/timezone/iana_schedule_timezones.dart';

/// Composition-root registry; domain workflows receive dependencies explicitly.
final sl = GetIt.instance;

/// Owns the supplied database too; tests dispose the complete graph with sl.reset().
/// Optional [clock]/[monotonicClock] keep timer persistence and display on the
/// same deterministic sources in tests; normal startup uses platform clocks.
/// [preferenceStorage] optionally substitutes the existing platform string
/// store for isolated presentation tests; it does not replace SQLite.
/// [deviceZone] injects a named-zone source for materialization; normal startup
/// uses platform discovery only when a follow-device request needs it.
/// [reminderGateway] substitutes the native notification adapter in tests.
Future<void> init({
  ZamaanDatabase? database,
  DateTime Function()? clock,
  Duration Function()? monotonicClock,
  FlutterSecureStorageWrapper? preferenceStorage,
  DeviceScheduleZoneProvider? deviceZone,
  ReminderGateway? reminderGateway,
}) async {
  if (sl.isRegistered<ZamaanDatabase>()) {
    throw StateError('Application already initialized.');
  }
  final db = database ?? ZamaanDatabase(await openDatabaseConnection());
  final store = SqlStore(db);
  final identity = DriftLocalIdentity(store);
  try {
    await db.initialize();
    await identity.load();
  } catch (_) {
    await identity.dispose();
    await db.close();
    rethrow;
  }
  sl.registerSingleton<ZamaanDatabase>(db, dispose: (value) => value.close());
  sl.registerSingleton<SqlStore>(store);
  sl.registerSingleton<DriftLocalIdentity>(
    identity,
    dispose: (value) => value.dispose(),
  );
  sl.registerSingleton<CurrentUserProvider>(identity);
  sl.registerSingleton<UserRepository>(identity);
  final preferences = preferenceStorage ?? FlutterSecureStorageWrapperImpl();
  sl.registerSingleton<DisplayPreferences>(
    DisplayPreferences(preferences, identity),
    dispose: (preferences) => preferences.dispose(),
  );
  final records = DriftTaskRecords(store, identity);
  final tasks = DriftTaskRepository(records);
  final subtasks = DriftSubtaskRepository(records);
  sl.registerSingleton<TaskRepository>(tasks);
  sl.registerSingleton<TaskEditor>(tasks);
  sl.registerSingleton<SubtaskRepository>(subtasks);
  sl.registerSingleton<ProjectRepository>(
    DriftProjectRepository(store, identity),
  );
  sl.registerSingleton<CategoryRepository>(
    DriftCategoryRepository(store, identity),
  );
  sl.registerSingleton<TagRepository>(DriftTagRepository(store, identity));
  sl.registerFactory<OrganizationCubit>(
    () => OrganizationCubit(
      projects: sl<ProjectRepository>(),
      categories: sl<CategoryRepository>(),
      tags: sl<TagRepository>(),
      identity: identity,
    ),
  );
  final access = WorkRecordAccess(store, identity, clock: clock);
  // Both contracts expose one repository and one historical target authority.
  final goals = DriftTaskGoalRepository(access);
  sl.registerSingleton<TaskGoalRepository>(goals);
  sl.registerSingleton<OccurrenceGoalRepository>(goals);
  sl.registerFactoryParam<TaskGoalsCubit, WorkTarget, void>(
    (target, _) => TaskGoalsCubit(
      identity: identity,
      repository: sl<TaskGoalRepository>(),
      target: target,
    ),
  );
  const timezones = IanaScheduleTimezones();
  const reminderResolver = ScheduleTemporalResolver(
    timezones: timezones,
    deviceTimezoneId: null,
  );
  final schedules = DriftScheduleRepository(
    access,
    timezones: timezones,
    deviceZone: deviceZone ?? const PlatformDeviceScheduleZone(),
  );
  sl.registerSingleton<ScheduleRepository>(schedules);
  final reminders = DriftReminderRepository(
    access,
    schedules,
    reminderResolver,
  );
  sl.registerSingleton<ScheduleTemporalResolver>(reminderResolver);
  sl.registerSingleton<ReminderRepository>(reminders);
  sl.registerSingleton<ReminderManagement>(reminders);
  sl.registerLazySingleton<ReminderCubit>(
    () => ReminderCubit(
      reminders,
      reminderGateway ?? PlatformReminderGateway(),
      identity,
      access.clock,
    ),
    dispose: (worker) => worker.close(),
  );
  // Each calendar route owns one navigation model and one cancellable worker.
  sl.registerFactory(
    () => CalendarCubit(
      sl<ScheduleRepository>(),
      CalendarNavigation(
        preferences,
        identity,
        clock ?? DateTime.now,
        preferences: sl<DisplayPreferences>(),
      ),
    ),
  );
  // Expose the confirmed edit workflow without registering a second state owner.
  sl.registerLazySingleton(() => ScheduleEdits(sl<ScheduleRepository>()));
  sl.registerSingleton<TimeTrackingRepository>(
    DriftTimeTrackingRepository(access),
  );
  // First relevant view creates this single shared workflow after local onboarding.
  // Reverse disposal drains its commands before closing the SQLite connection.
  sl.registerLazySingleton<TimerCubit>(
    () => TimerCubit(
      sl<TimeTrackingRepository>(),
      wallClock: clock,
      monotonicClock: monotonicClock,
      ownerChanges: identity.userChanges.map((profile) => profile?.id ?? ''),
      initialOwnerId: identity.userId,
    ),
    dispose: (timer) => timer.close(),
  );
  sl.registerFactoryParam<TimeHistoryCubit, WorkTarget?, void>(
    (target, _) => TimeHistoryCubit(
      repository: sl<TimeTrackingRepository>(),
      target: target,
    ),
  );
  sl.registerFactory<AuthBootstrapViewModel>(
    () => AuthBootstrapViewModel(
      createLocalUserUseCase: CreateLocalUserUseCase(identity),
    ),
  );
  sl.registerFactoryParam<TaskFormCubit, String?, void>(
    (id, _) => TaskFormCubit(
      taskId: id,
      tasks: tasks,
      subtasks: subtasks,
      editor: tasks,
      userProvider: identity,
    ),
  );
  final refresh = RouterRefreshNotifier(identity);
  sl.registerSingleton<RouterRefreshNotifier>(
    refresh,
    dispose: (value) => value.dispose(),
  );
  sl.registerSingleton<GoRouter>(
    createAppRouter(identity, refresh),
    dispose: (value) => value.dispose(),
  );
}

/// UI choices only; the time repository validates ownership again on commit.
Future<List<TimeTargetOption>> loadTimeTargets() async {
  final tasks = (await sl<TaskRepository>().get()).fold(
    (failure) => throw failure,
    (value) => value,
  );
  final subtasks = (await sl<SubtaskRepository>().get()).fold(
    (failure) => throw failure,
    (value) => value,
  );
  final titles = {for (final task in tasks) task.id: task.title};
  return [
    for (final task in tasks)
      (target: WorkTarget.task(task.id), label: task.title),
    for (final subtask in subtasks)
      (
        target: WorkTarget.subtask(subtask.id),
        label: '${titles[subtask.taskId] ?? "Task"} / ${subtask.title}',
      ),
  ];
}
