import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:zamaan/features/task_center/presentation/calendar/views/calendar_view.dart';
import 'package:zamaan/features/task_center/presentation/history/views/history_view.dart';
import 'package:zamaan/core/di/init_dependencies.dart' show sl, loadTimeTargets;
import 'package:zamaan/features/task_center/presentation/history/time_history_cubit.dart';
import 'package:zamaan/features/task_center/presentation/organization/organization_view.dart';
import 'package:zamaan/features/task_center/presentation/organization/organization_cubit.dart';
import 'package:zamaan/features/task_center/presentation/reports/views/reports_view.dart';
import 'package:zamaan/features/task_center/presentation/tasks/views/today_tasks_view.dart';

class TabConfig {
  final TabDetails details;
  final WidgetBuilder viewBuilder;
  final String path;

  const TabConfig({
    required this.viewBuilder,
    required this.details,
    required this.path,
  });

  // Helper to convert a Widget constructor into a WidgetBuilder
  static WidgetBuilder _builder<T extends Widget>(T Function() constructor) {
    return (_) => constructor();
  }

  static List<TabConfig> mainTabs = [
    TabConfig(
      path: RoutePaths.tasks,
      details: TabDetails(icon: Icons.check_circle_outline, label: 'Tasks'),
      viewBuilder: _builder(TasksView.new),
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
      viewBuilder: _builder(CalendarView.new),
    ),
    TabConfig(
      path: RoutePaths.history,
      details: TabDetails(icon: Icons.history, label: 'History'),
      viewBuilder: (_) => HistoryView(
        createCubit: () => sl<TimeHistoryCubit>(),
        loadTargets: loadTimeTargets,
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

class TabDetails {
  const TabDetails({required this.icon, required this.label});
  final IconData icon;
  final String label;
}
