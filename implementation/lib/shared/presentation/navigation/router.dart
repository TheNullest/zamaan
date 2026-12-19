// Composes local-profile redirects, target routes and persistent tab navigation. Dependency
// lookup is confined to this composition boundary.
//
import 'package:zamaan/features/task_center/domain/repositories/task/work_lifecycle_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/work_insights_repository.dart';
import 'package:go_router/go_router.dart';
import 'package:get_it/get_it.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:zamaan/features/task_center/presentation/tasks/views/task_form_view.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/features/auth/presentation/screens/auth_bootstrap_screen.dart';
import 'package:zamaan/shared/presentation/navigation/router_refresh_notifier.dart';
import 'package:zamaan/shared/presentation/navigation/tab_config.dart';
import 'package:zamaan/shared/presentation/home/screens/home_screen.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/task_form/task_form_cubit.dart';
import 'package:zamaan/features/auth/presentation/viewmodels/auth_bootstrap_viewmodel.dart';
import 'package:zamaan/features/auth/presentation/screens/local_profile_screen.dart';
import 'package:zamaan/features/auth/domain/repositories/user_repository.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/deadline_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule_repository.dart';
import 'package:zamaan/features/task_center/presentation/goals/task_goals_cubit.dart';
import 'package:zamaan/features/task_center/presentation/goals/task_goals_view.dart';
import 'package:zamaan/features/task_center/presentation/organization/organization_view.dart';
import 'package:zamaan/features/task_center/presentation/organization/organization_cubit.dart';
import 'package:zamaan/features/task_center/presentation/history/time_history_cubit.dart';
import 'package:zamaan/features/task_center/presentation/history/history_filters.dart';
import 'package:zamaan/features/task_center/presentation/history/views/history_view.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/timer_cubit.dart';
import 'package:zamaan/features/task_center/presentation/tasks/views/workspace_timer_strip.dart';
import 'package:zamaan/core/di/init_dependencies.dart' show loadTimeTargets;

import 'occurrence_activity_composition.dart';

/// Builds profile redirects/target routes from injected profile and refresh
/// dependencies and the originating [services]. Deferred builders keep that
/// registry even when recovery publishes another workspace.
GoRouter createAppRouter(
  CurrentUserProvider provider,
  RouterRefreshNotifier refresh,
  GetIt services,
) {
  final activities = OccurrenceActivityComposition(services);
  final tabs = TabConfig.forWorkspace(services, activities);
  return GoRouter(
    initialLocation: RoutePaths.root,
    refreshListenable: refresh,
    redirect: (context, state) {
      try {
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
      GoRoute(
        path: RoutePaths.reportHistory,
        builder: (_, state) => HistoryView(
          insights: services<WorkInsightsRepository>(),
          historyOwner: provider.userId,
          initialFilter: state.extra is HistoryFilter
              ? state.extra as HistoryFilter
              : null,
          timer: services<TimerCubit>(),
          createCubit: () => services<TimeHistoryCubit>(),
          loadTargets: () => loadTimeTargets(services),
          openOccurrence: activities.open,
          readReference: activities.reference,
        ),
      ),
      GoRoute(
        path: RoutePaths.targetHistory,
        redirect: (_, state) =>
            WorkTargetKind.values.any(
              (kind) => kind.name == state.pathParameters['kind'],
            )
            ? null
            : RoutePaths.home,
        builder: (_, state) => HistoryView(
          insights: services<WorkInsightsRepository>(),
          historyOwner: provider.userId,
          initialFilter: state.extra is HistoryFilter
              ? state.extra as HistoryFilter
              : null,
          timer: services<TimerCubit>(),
          createCubit: () => services<TimeHistoryCubit>(
            param1: WorkTarget(
              WorkTargetKind.values.byName(state.pathParameters['kind']!),
              state.pathParameters['id']!,
            ),
          ),
          loadTargets: () => loadTimeTargets(services),
          openOccurrence: activities.open,
          readReference: activities.reference,
        ),
      ),
      GoRoute(
        path: RoutePaths.organization,
        builder: (_, _) =>
            OrganizationView(createCubit: () => services<OrganizationCubit>()),
      ),
      GoRoute(
        path: RoutePaths.goals,
        redirect: (_, state) =>
            WorkTargetKind.values.any(
              (kind) => kind.name == state.pathParameters['kind'],
            )
            ? null
            : RoutePaths.home,
        builder: (_, state) => TaskGoalsView(
          openOccurrence: activities.open,
          createCubit: () => services<TaskGoalsCubit>(
            param1: WorkTarget(
              WorkTargetKind.values.byName(state.pathParameters['kind']!),
              state.pathParameters['id']!,
            ),
          ),
        ),
      ),
      GoRoute(
        path: RoutePaths.settings,
        builder: (_, _) => LocalProfileScreen(
          repository: services<UserRepository>(),
          identity: provider,
        ),
      ),
      // Indexed branches retain tab state during task navigation.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => HomeScreen(
          navigationShell: navigationShell,
          tabs: tabs,
          timerStrip: WorkspaceTimerStrip(
            timer: services<TimerCubit>(),
            identity: provider,
            readReference: activities.reference,
          ),
        ),
        branches: tabs.map((tab) {
          return StatefulShellBranch(
            routes: [
              GoRoute(
                path: tab.path,
                builder: (context, state) => tab.viewBuilder(context),
              ),
            ],
          );
        }).toList(),
      ),
      GoRoute(
        path: RoutePaths.taskForm,
        builder: (context, state) {
          final taskId = state.uri.queryParameters['id'];
          return TaskFormView(
            timer: services<TimerCubit>(),
            openOccurrence: activities.open,
            readReference: activities.reference,
            taskId: taskId,
            schedules: services<ScheduleRepository>(),
            lifecycle: services<WorkLifecycleRepository>(),
            insights: services<WorkInsightsRepository>(),
            deadlines: services<DeadlineRepository>(),
            deadlineIdentity: provider,
            createCubit: (id) => services<TaskFormCubit>(param1: id),
            createOrganizationCubit: () => services<OrganizationCubit>(),
            openGoals: (target) =>
                context.push(RoutePaths.goalsFor(target.kind.name, target.id)),
            openHistory: (target) => context.push(
              RoutePaths.historyFor(target.kind.name, target.id),
            ),
          );
        },
      ),
      GoRoute(
        path: RoutePaths.root,
        builder: (_, _) =>
            AuthBootstrapScreen(viewModel: services<AuthBootstrapViewModel>()),
      ),
    ],
  );
}
