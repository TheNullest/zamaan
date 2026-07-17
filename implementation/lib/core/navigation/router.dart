import 'package:go_router/go_router.dart';
// lightweight router - no widget imports needed here
import 'package:zamaan/core/di/init_dependencies.imports.dart' show sl;
import 'package:zamaan/core/navigation/route_paths.dart';
import 'package:zamaan/features/task_center/presentation/calendar/views/calendar_view.dart';
import 'package:zamaan/features/task_center/presentation/history/views/history_view.dart';
import 'package:zamaan/features/task_center/presentation/projects/views/project_view.dart';
import 'package:zamaan/features/task_center/presentation/reports/views/reports_view.dart';
import 'package:zamaan/features/task_center/presentation/tasks/views/today_tasks_view.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/features/auth/presentation/screens/auth_bootstrap_screen.dart';
import 'package:zamaan/shared/presentation/home/screens/home_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  redirect: (context, state) {
    try {
      final CurrentUserProvider provider = sl<CurrentUserProvider>();
      final user = provider.currentUser;
      final loc = state.uri.toString();
      if (user == null && loc != RoutePaths.root) return RoutePaths.root;
      if (user != null && loc == RoutePaths.root) return RoutePaths.home;
    } catch (_) {
      // If DI not ready, don't redirect
    }
    return null;
  },
  routes: [
    // Sketch — merge into your router.dart manually
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => HomeScreen(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: RoutePaths.tasks, builder: (_, _) => const TodayTasksView())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: RoutePaths.projects, builder: (_, _) => const ProjectsView())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: RoutePaths.calendar, builder: (_, _) => const CalendarView())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: RoutePaths.history, builder: (_, _) => const HistoryView())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: RoutePaths.reports, builder: (_, _) => const ReportsView())],
        ),
      ],
    ),
    GoRoute(path: RoutePaths.root, builder: (ctx, state) => const AuthBootstrapScreen()),
  ],
);
