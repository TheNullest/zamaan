// Persistent destinations and presentation factories resolved at the composition boundary.
//
import 'package:zamaan/features/task_center/domain/repositories/task/work_lifecycle_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/work_insights_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:zamaan/features/task_center/domain/repositories/deadline_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_editor.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';
import 'package:zamaan/features/task_center/domain/usecases/schedule/schedule_edits.dart';

import 'occurrence_activity_composition.dart';

import 'package:zamaan/features/task_center/presentation/calendar/calendar_cubit.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:zamaan/features/task_center/presentation/calendar/views/calendar_view.dart';
import 'package:zamaan/features/task_center/presentation/history/views/history_view.dart';
import 'package:zamaan/core/di/init_dependencies.dart' show loadTimeTargets;
import 'package:zamaan/features/task_center/presentation/history/time_history_cubit.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/timer_cubit.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/task_form/task_form_cubit.dart';
import 'package:zamaan/features/task_center/presentation/organization/organization_view.dart';
import 'package:zamaan/features/task_center/presentation/organization/organization_cubit.dart';
import 'package:zamaan/features/task_center/presentation/reports/views/reports_view.dart';
import 'package:zamaan/features/task_center/presentation/tasks/views/today_tasks_view.dart';

/// Presentation destination and factory for a persistent router branch.
class TabConfig {
  /// Optional diagnostic detail attached to the local validation failure.
  final TabDetails details;

  /// Retained view builder component of this tab config value.
  final WidgetBuilder viewBuilder;

  /// Retained path component of this tab config value.
  final String path;

  /// Creates TabConfig from its explicit dependencies and values.
  const TabConfig({
    required this.viewBuilder,
    required this.details,
    required this.path,
  });

  /// Builds persistent destinations with factories bound to [services].
  /// Order determines navigation branch indices. Tasks receives the same
  /// calendar engine with an explicit seven-day dashboard preview window.
  static List<TabConfig> forWorkspace(
    GetIt services,
    OccurrenceActivityComposition activities,
  ) => [
    TabConfig(
      path: RoutePaths.tasks,
      details: TabDetails(icon: Icons.check_circle_outline, label: 'Tasks'),
      viewBuilder: (_) => TasksView(
        tasks: services<TaskEditor>(),
        lifecycle: services<WorkLifecycleRepository>(),
        createTaskForm: (id) => services<TaskFormCubit>(param1: id),
        createOrganizations: () => services<OrganizationCubit>(),
        timer: services<TimerCubit>(),
        deadlines: services<DeadlineRepository>(),
        createCalendar: () => services<CalendarCubit>(param1: 7),
        openOccurrence: activities.open,
        readReference: activities.reference,
      ),
    ),
    TabConfig(
      path: RoutePaths.projects,
      details: TabDetails(icon: Icons.folder_outlined, label: 'Organize'),
      viewBuilder: (_) => OrganizationView(
        createCubit: () => services<OrganizationCubit>(),
        embedded: true,
      ),
    ),
    TabConfig(
      path: RoutePaths.calendar,
      details: TabDetails(
        icon: Icons.calendar_today_outlined,
        label: 'Calendar',
      ),
      // Resolve the shared application service and live identity here; each
      // occurrence editor owns its own command Cubit and uses the calendar clock.
      viewBuilder: (_) => CalendarView(
        createCubit: () => services<CalendarCubit>(),
        createOrganizations: () => services<OrganizationCubit>(),
        edits: services<ScheduleEdits>(),
        identity: services<CurrentUserProvider>(),
        // Both calendar and target-first entry points share one command authority.
        activityAuthority: activities.createAuthority(),
        activityBuilder: activities.build,
      ),
    ),
    TabConfig(
      path: RoutePaths.history,
      details: TabDetails(icon: Icons.history, label: 'History'),
      viewBuilder: (_) => HistoryView(
        insights: services<WorkInsightsRepository>(),
        historyOwner: services<CurrentUserProvider>().userId,
        timer: services<TimerCubit>(),
        createCubit: () => services<TimeHistoryCubit>(),
        loadTargets: () => loadTimeTargets(services),
        openOccurrence: activities.open,
        readReference: activities.reference,
        embedded: true,
      ),
    ),
    TabConfig(
      path: RoutePaths.reports,
      details: TabDetails(icon: Icons.bar_chart_outlined, label: 'Reports'),
      viewBuilder: (_) => ReportsView(
        insights: services<WorkInsightsRepository>(),
        repository: services<TimeTrackingRepository>(),
        identity: services<CurrentUserProvider>(),
      ),
    ),
  ];
}

/// Navigation label/icon metadata independent of persisted business records.
class TabDetails {
  /// Creates TabDetails from its explicit dependencies and values.
  const TabDetails({required this.icon, required this.label});

  /// Retained icon component of this tab details value.
  final IconData icon;

  /// Human-readable label; it does not define a measurement conversion.
  final String label;
}
