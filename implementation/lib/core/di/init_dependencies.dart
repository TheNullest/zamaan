// Composition root for storage, local identity, repositories, workflow factories and
// navigation. Owns disposal and exposes services only after storage initialization.
//
import 'package:zamaan/features/task_center/presentation/calendar/calendar_navigation.dart';
import 'package:zamaan/features/task_center/presentation/calendar/calendar_cubit.dart';
import 'package:get_it/get_it.dart';
import 'package:flutter/foundation.dart';
import 'package:zamaan/core/data/database/workspace_generation.dart';
import 'package:zamaan/features/recovery/recovery_engine.dart';
import 'package:zamaan/features/recovery/recovery_platform.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';
import 'package:zamaan/shared/presentation/preferences/regional_preferences.dart';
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
import 'package:zamaan/features/task_center/data/repositories/drift_work_lifecycle_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_work_insights_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/work_lifecycle_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/work_insights_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_goal_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_deadline_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/deadline_repository.dart';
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
GetIt get sl => _services;

/// Current registry for compatibility with the startup and test entry points.
GetIt _services = GetIt.asNewInstance();

/// Read-only routed graph signal. A null value keeps the workspace gated.
ValueListenable<GetIt?> get workspaceGraph => _published;

/// Composition publishes only fully hydrated graphs.
final _published = ValueNotifier<GetIt?>(null);

/// Serializes normal startup and retry while platform ownership is acquired.
bool _initializing = false;

/// Keeps the native lock and outcome resolver reachable while routing is gated.
_LocalWorkspace? _installationOwner;

/// Installation-owned engine for the startup recovery scene. The caller must
/// separately authorize evaluation access before exposing this boundary.
RecoveryEngine? get installationRecovery => _installationOwner?.engine;

/// Owns the supplied database too; tests dispose the complete graph with sl.reset().
/// Optional [clock]/[monotonicClock] keep timer persistence and display on the
/// same deterministic sources in tests; normal startup uses platform clocks.
/// [preferenceStorage] optionally substitutes the existing platform string
/// store for isolated presentation tests; it does not replace SQLite.
/// [deviceZone] injects a named-zone source for materialization; normal startup
/// uses platform discovery only when a follow-device request needs it.
/// [reminderGateway] substitutes the native notification adapter in tests.
/// [installationOpener] may provide an exclusively owned disposable native store.
/// [database] supplies a test store without production recovery authority.
Future<void> init({
  ZamaanDatabase? database,
  DateTime Function()? clock,
  Duration Function()? monotonicClock,
  FlutterSecureStorageWrapper? preferenceStorage,
  DeviceScheduleZoneProvider? deviceZone,
  ReminderGateway? reminderGateway,
  Future<DatabaseInstallation> Function()? installationOpener,
}) async {
  if (_initializing || _installationOwner != null) {
    throw StateError('Application already initialized.');
  }
  _initializing = true;
  DatabaseInstallation? installation;
  _LocalWorkspace? workspace;
  try {
    installation = database == null
        ? await (installationOpener ?? openInstallationDatabase)()
        : null;
    final db = database ?? ZamaanDatabase(await installation!.open());
    final gateway = reminderGateway ?? PlatformReminderGateway();
    workspace = _LocalWorkspace(
      database: db,
      installation: installation,
      gateway: gateway,
      build: (services, db, generation, onClose) => _buildGraph(
        services,
        db,
        generation,
        onClose,
        clock: clock,
        monotonicClock: monotonicClock,
        preferences: preferenceStorage ?? FlutterSecureStorageWrapperImpl(),
        deviceZone: deviceZone,
        gateway: gateway,
      ),
      clock: clock ?? DateTime.now,
    );
    _installationOwner = workspace;
    await db.initialize();
    await workspace.publish();
  } catch (_) {
    if (workspace != null) {
      await workspace.dispose();
    } else {
      await installation?.release();
    }
    rethrow;
  } finally {
    _initializing = false;
  }
}

/// Populates one private registry with repositories, query subscriptions and
/// workflow factories bound to its generation. Publishes no routed widget
/// until the caller has verified storage and hydrated the identity cache.
Future<void> _buildGraph(
  GetIt services,
  ZamaanDatabase db,
  WorkspaceGeneration generation,
  Future<void> Function() onClose, {
  required DateTime Function()? clock,
  required Duration Function()? monotonicClock,
  required FlutterSecureStorageWrapper preferences,
  required DeviceScheduleZoneProvider? deviceZone,
  required ReminderGateway gateway,
}) async {
  final store = SqlStore(db, generation: generation);
  final identity = DriftLocalIdentity(store);
  try {
    await identity.load();
  } catch (_) {
    await identity.dispose();
    rethrow;
  }
  services.registerSingleton<ZamaanDatabase>(db, dispose: (_) => onClose());
  services.registerSingleton<SqlStore>(store);
  services.registerSingleton<DriftLocalIdentity>(
    identity,
    dispose: (value) => value.dispose(),
  );
  services.registerSingleton<CurrentUserProvider>(identity);
  services.registerSingleton<UserRepository>(identity);
  services.registerSingleton<DisplayPreferences>(
    DisplayPreferences(preferences, identity),
    dispose: (preferences) => preferences.dispose(),
  );
  // One profile-scoped regional authority is shared by both navigation scopes
  // and every calendar consumer; never create a second writer in a route.
  services.registerSingleton<RegionalPreferences>(
    RegionalPreferences(preferences, identity),
    dispose: (preferences) => preferences.dispose(),
  );
  final records = DriftTaskRecords(store, identity);
  final tasks = DriftTaskRepository(records);
  final subtasks = DriftSubtaskRepository(records);
  services.registerSingleton<TaskRepository>(tasks);
  services.registerSingleton<TaskEditor>(tasks);
  services.registerSingleton<SubtaskRepository>(subtasks);
  services.registerSingleton<ProjectRepository>(
    DriftProjectRepository(store, identity),
  );
  services.registerSingleton<CategoryRepository>(
    DriftCategoryRepository(store, identity),
  );
  services.registerSingleton<TagRepository>(
    DriftTagRepository(store, identity),
  );
  services.registerFactory<OrganizationCubit>(
    () => OrganizationCubit(
      projects: services<ProjectRepository>(),
      categories: services<CategoryRepository>(),
      tags: services<TagRepository>(),
      identity: identity,
    ),
  );
  final access = WorkRecordAccess(store, identity, clock: clock);
  services.registerSingleton<WorkLifecycleRepository>(
    DriftWorkLifecycleRepository(access),
  );
  services.registerSingleton<WorkInsightsRepository>(
    DriftWorkInsightsRepository(access),
  );
  // Both contracts expose one repository and one historical target authority.
  final goals = DriftTaskGoalRepository(access);
  services.registerSingleton<TaskGoalRepository>(goals);
  services.registerSingleton<OccurrenceGoalRepository>(goals);
  services.registerFactoryParam<TaskGoalsCubit, WorkTarget, void>(
    (target, _) => TaskGoalsCubit(
      identity: identity,
      repository: services<TaskGoalRepository>(),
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
  services.registerSingleton<ScheduleRepository>(schedules);
  services.registerSingleton<DeadlineRepository>(
    DriftDeadlineRepository(
      access,
      reminderResolver,
      deviceZone ?? const PlatformDeviceScheduleZone(),
    ),
  );
  final reminders = DriftReminderRepository(
    access,
    schedules,
    reminderResolver,
  );
  services.registerSingleton<ScheduleTemporalResolver>(reminderResolver);
  services.registerSingleton<ReminderRepository>(reminders);
  services.registerSingleton<ReminderManagement>(reminders);
  services.registerLazySingleton<ReminderCubit>(
    () => ReminderCubit(reminders, gateway, identity, access.clock),
    dispose: (worker) => worker.close(),
  );
  // Each calendar host owns a cancellable worker. The dashboard passes an
  // explicit day count so calendar display mode cannot expand its preview.
  services.registerFactoryParam<CalendarCubit, int?, void>(
    (previewDays, _) => CalendarCubit(
      services<ScheduleRepository>(),
      CalendarNavigation(
        preferences,
        identity,
        clock ?? DateTime.now,
        initialSpan: previewDays ?? 1,
        regional: services<RegionalPreferences>(),
        preferences: previewDays == null
            ? services<DisplayPreferences>()
            : null,
      ),
    ),
  );
  // Expose the confirmed edit workflow without registering a second state owner.
  services.registerLazySingleton(
    () => ScheduleEdits(services<ScheduleRepository>()),
  );
  services.registerSingleton<TimeTrackingRepository>(
    DriftTimeTrackingRepository(access),
  );
  // First relevant view creates this single shared workflow after local onboarding.
  // Reverse disposal drains its commands before closing the SQLite connection.
  services.registerLazySingleton<TimerCubit>(
    () => TimerCubit(
      services<TimeTrackingRepository>(),
      wallClock: clock,
      monotonicClock: monotonicClock,
      ownerChanges: identity.userChanges.map((profile) => profile?.id ?? ''),
      initialOwnerId: identity.userId,
    ),
    dispose: (timer) => timer.close(),
  );
  services.registerFactoryParam<TimeHistoryCubit, WorkTarget?, void>(
    (target, _) => TimeHistoryCubit(
      repository: services<TimeTrackingRepository>(),
      target: target,
    ),
  );
  services.registerFactory<AuthBootstrapViewModel>(
    () => AuthBootstrapViewModel(
      createLocalUserUseCase: CreateLocalUserUseCase(identity),
    ),
  );
  services.registerFactoryParam<TaskFormCubit, String?, void>(
    (id, _) => TaskFormCubit(
      taskId: id,
      tasks: tasks,
      subtasks: subtasks,
      editor: tasks,
      userProvider: identity,
    ),
  );
  final refresh = RouterRefreshNotifier(identity);
  services.registerSingleton<RouterRefreshNotifier>(
    refresh,
    dispose: (value) => value.dispose(),
  );
  services.registerSingleton<GoRouter>(
    createAppRouter(identity, refresh, services),
    dispose: (value) => value.dispose(),
  );
}

/// UI choices captured from [workspace] when provided. The time repository
/// validates ownership again on commit.
Future<List<TimeTargetOption>> loadTimeTargets([GetIt? workspace]) async {
  final services = workspace ?? sl;
  final tasks = (await services<TaskRepository>().get()).fold(
    (failure) => throw failure,
    (value) => value,
  );
  final subtasks = (await services<SubtaskRepository>().get()).fold(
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

/// Signature for rebuilding the app's existing dependencies over the same store.
typedef _GraphBuilder = Future<void> Function(
  GetIt,
  ZamaanDatabase,
  WorkspaceGeneration,
  Future<void> Function(),
);

/// Owns the installation, privileged SQLite connection and active routed graph.
final class _LocalWorkspace implements RecoveryWorkspace {
  /// Injects an already opened connection and the native lifetime lease.
  _LocalWorkspace({
    required ZamaanDatabase this._database,
    required this._installation,
    required ReminderGateway gateway,
    required this._build,
    required DateTime Function() clock,
  }) {
    engine = RecoveryEngine(workspace: this, gateway: gateway, clock: clock);
  }

  /// Privileged engine retained across workflow graph replacements.
  late final RecoveryEngine engine;

  /// Closed and reopened only for outcome resolution or final disposal.
  ZamaanDatabase? _database;

  /// Holds the native lock for every graph and driver under this installation.
  final DatabaseInstallation? _installation;

  /// Reuses the ordinary composition and identity hydration for every lifetime.
  final _GraphBuilder _build;

  /// Current workflow owner, independent of profile or revision identity.
  WorkspaceGeneration _generation = WorkspaceGeneration();

  /// Current routed registry, including while its maintenance gate is closed.
  GetIt? _registry;

  /// One lease serializes exclusive maintenance and graph replacement.
  _LocalMaintenance? _lease;

  /// Registry disposal during maintenance must keep SQLite and its lock.
  bool _retiring = false;

  /// Only a supported target with proven native ownership can run recovery.
  @override
  bool get recoverySupported =>
      supportsNativeRecovery && _installation?.exclusive == true;

  /// The independent identity bound to a reviewed destination.
  @override
  Object get lifetime => _generation;

  /// Privileged storage used by maintenance, while normal workflows have
  /// separate generation-scoped query and write admission.
  @override
  SqlStore get storage => SqlStore(_database!);

  /// Builds against a privately hydrated identity, then publishes atomically.
  Future<void> publish() async {
    final next = GetIt.asNewInstance();
    final generation = WorkspaceGeneration();
    final database = _database!;
    try {
      await _build(next, database, generation, () async {
        if (!_retiring && identical(_registry, next)) await dispose();
      });
      next.registerSingleton<RecoveryEngine>(engine);
    } catch (_) {
      await next.reset();
      rethrow;
    }
    _registry = next;
    _generation = generation;
    _services = next;
    _published.value = next;
  }

  /// Stops new ordinary SQL and reminder work before waiting on either drain.
  @override
  Future<RecoveryMaintenance?> acquire(Object expectedLifetime) async {
    if (!recoverySupported ||
        _lease != null ||
        !identical(_generation, expectedLifetime)) {
      return null;
    }
    final registry = _registry!;
    final worker = registry<ReminderCubit>();
    final reminders = worker.suspendForRecovery();
    if (reminders == null) return null;
    final lease = _LocalMaintenance(this, _generation, worker);
    _lease = lease;
    final commands = _generation.suspend();
    await Future.wait([commands, reminders]);
    return lease;
  }

  /// Rebuilds the selected owner's future requests through existing authority.
  @override
  Future<bool> reconcileReminders() async {
    final worker = _registry!<ReminderCubit>();
    await worker.refresh();
    return worker.state.failures == 0 &&
        switch (worker.state.state) {
          ReminderDeliveryState.exactRequested ||
          ReminderDeliveryState.approximateRequested ||
          ReminderDeliveryState.outsideWindow => true,
          _ => false,
        };
  }

  /// Closes SQLite before releasing the process lock, preserving every file.
  Future<void> dispose() async {
    _published.value = null;
    await _database?.close();
    _database = null;
    await _installation?.release();
    if (identical(_installationOwner, this)) _installationOwner = null;
  }
}

/// Production lease. UI publication is held closed through rollback, commit
/// verification and identity reload. The outgoing registry is never reused.
final class _LocalMaintenance implements RecoveryMaintenance {
  /// Binds admission to the precise outgoing graph and reminder worker.
  _LocalMaintenance(this._workspace, this._outgoing, this._worker);

  /// Installation and physical database ownership retained across reload.
  final _LocalWorkspace _workspace;

  /// Outgoing lifetime whose writes and subscriptions have drained.
  final WorkspaceGeneration _outgoing;

  /// Suspended reminder worker belonging to that same lifetime.
  final ReminderCubit _worker;

  /// True after the previous graph can no longer be resumed.
  bool _revoked = false;

  /// Live connection under the installation's still-held native lease.
  @override
  SqlStore get storage => _workspace.storage;

  /// Revokes routes and subscriptions before native cancellation can begin.
  @override
  Future<void> revoke() async {
    _outgoing.revoke();
    _revoked = true;
    _published.value = null;
    _workspace._retiring = true;
    try {
      await _workspace._registry!.reset();
    } finally {
      _workspace._retiring = false;
    }
  }

  /// Reopens only the exact existing store after a lost response. Takes no
  /// SQLite path from the archive and retains the process lock across reopen.
  @override
  Future<void> reopen() async {
    if (!_revoked) throw StateError('Maintenance has not revoked the graph.');
    await _workspace._database?.close();
    _workspace._database = null;
    final db = ZamaanDatabase(await _workspace._installation!.reopen());
    try {
      await db.initialize();
      _workspace._database = db;
    } catch (_) {
      await db.close();
      rethrow;
    }
  }

  /// Resumes the original generation only if it never entered revocation.
  /// After revocation even a rollback uses a newly hydrated workspace.
  @override
  Future<void> release() async {
    if (!identical(_workspace._lease, this)) {
      throw StateError('Maintenance has ended.');
    }
    if (_revoked) {
      await _workspace.publish();
    } else {
      _outgoing.resume();
      _worker.resumeAfterRecovery();
    }
    _workspace._lease = null;
  }
}
