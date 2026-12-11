// Persistent destinations and presentation factories resolved at the composition boundary.
//
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/usecases/schedule/schedule_edits.dart';

import 'occurrence_activity_composition.dart';

import 'package:zamaan/features/task_center/presentation/calendar/calendar_cubit.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:zamaan/features/task_center/presentation/calendar/views/calendar_view.dart';
import 'package:zamaan/features/task_center/presentation/history/views/history_view.dart';
import 'package:zamaan/core/di/init_dependencies.dart' show sl, loadTimeTargets;
import 'package:zamaan/features/task_center/presentation/history/time_history_cubit.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/timer_cubit.dart';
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

  // Helper to convert a Widget constructor into a WidgetBuilder
  /// Adapts a no-argument widget constructor to WidgetBuilder; construction happens when
  /// the route builds.
  static WidgetBuilder _builder<T extends Widget>(T Function() constructor) {
    return (_) => constructor();
  }

  /// Persistent route destinations and factories; order determines navigation branch indices.
  static List<TabConfig> mainTabs = [
    TabConfig(
      path: RoutePaths.tasks,
      details: TabDetails(icon: Icons.check_circle_outline, label: 'Tasks'),
      viewBuilder: (_) => const TasksView(
        openOccurrence: openOccurrenceActivity,
        readReference: readOccurrenceActivityReference,
      ),
    ),
    TabConfig(
      path: RoutePaths.projects,
      details: TabDetails(icon: Icons.folder_outlined, label: 'Organize'),
      viewBuilder: (_) => OrganizationView(
        createCubit: () => sl<OrganizationCubit>(),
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
        createCubit: () => sl<CalendarCubit>(),
        createOrganizations: () => sl<OrganizationCubit>(),
        edits: sl<ScheduleEdits>(),
        identity: sl<CurrentUserProvider>(),
        // Both calendar and target-first entry points share one command authority.
        activityAuthority: createOccurrenceActivityAuthority(),
        activityBuilder: buildOccurrenceActivity,
      ),
    ),
    TabConfig(
      path: RoutePaths.history,
      details: TabDetails(icon: Icons.history, label: 'History'),
      viewBuilder: (_) => HistoryView(
        timer: sl<TimerCubit>(),
        createCubit: () => sl<TimeHistoryCubit>(),
        loadTargets: loadTimeTargets,
        openOccurrence: openOccurrenceActivity,
        readReference: readOccurrenceActivityReference,
        embedded: true,
      ),
    ),
    TabConfig(
      path: RoutePaths.reports,
      details: TabDetails(icon: Icons.bar_chart_outlined, label: 'Reports'),
      viewBuilder: _builder(ReportsView.new),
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
