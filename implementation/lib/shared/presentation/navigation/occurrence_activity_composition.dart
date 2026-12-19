// Activity dependencies are resolved only at the navigation composition boundary.
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/di/init_dependencies.dart' show sl, loadTimeTargets;
import 'package:zamaan/features/task_center/data/repositories/drift_occurrence_activity_authority.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';
import 'package:zamaan/features/task_center/domain/repositories/occurrence_activity_authority.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task_goal_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/work_insights_repository.dart';
import 'package:zamaan/features/task_center/presentation/activity/occurrence_activity_page.dart';
import 'package:zamaan/features/task_center/presentation/activity/occurrence_activity_picker.dart';
import 'package:zamaan/features/task_center/presentation/activity/occurrence_activity_selection.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/timer_cubit.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

/// Composes the current activity authority for direct integration checks.
/// Routed callbacks instead retain their own [OccurrenceActivityComposition].
OccurrenceActivityAuthority createOccurrenceActivityAuthority() =>
    OccurrenceActivityComposition(sl).createAuthority();

/// Binds every activity route, deferred picker builder and metadata reader to
/// the registry which created it. Restoration can never rebind these closures.
final class OccurrenceActivityComposition {
  /// Retains only the originating registry [services].
  const OccurrenceActivityComposition(this.services);

  /// Graph-scoped dependencies. The registry is retired with its generation.
  final GetIt services;

  /// Coordinates the existing shared connection and repositories. Each adapter
  /// is stateless and has no independent connection, subscription or disposal.
  OccurrenceActivityAuthority createAuthority() =>
      DriftOccurrenceActivityAuthority(
        services<SqlStore>(),
        services<ScheduleRepository>(),
        services<CurrentUserProvider>(),
      );

  /// Creates the same selected activity page regardless of its entry point.
  Widget build(OccurrenceActivitySelection selection) => OccurrenceActivityPage(
    selection: selection,
    timer: services<TimerCubit>(),
    time: services<TimeTrackingRepository>(),
    goals: services<TaskGoalRepository>(),
    occurrenceGoals: services<OccurrenceGoalRepository>(),
    insights: services<WorkInsightsRepository>(),
  );

  /// Opens an explicit picker for a fixed saved target or a global target choice.
  /// The picker owns its selection and all route-scoped resources until return.
  Future<void> open(BuildContext context, WorkTarget? target) async {
    if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) return;
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => OccurrenceActivityPicker(
          repository: services<ScheduleRepository>(),
          authority: createAuthority(),
          identity: services<CurrentUserProvider>(),
          loadTargets: () => loadTimeTargets(services),
          loadHistory: _historyIds,
          activityBuilder: build,
          fixedTarget: target,
        ),
      ),
    );
  }

  /// Collects stable IDs only from explicitly associated records, including
  /// open sessions and zero-net corrections. No dates or schedules are expanded.
  Future<List<String>> _historyIds(WorkTarget target) async {
    final time = services<TimeTrackingRepository>();
    final goals = services<TaskGoalRepository>();
    final entries = await time.watchHistory(target: target).first;
    final timers = (await time.timers()).fold((f) => throw f, (v) => v);
    final definitions = (await goals.forTarget(target))
        .fold((f) => throw f, (v) => v);
    final ids = <String?>{
      for (final entry in entries) entry.occurrenceId,
      for (final timer in timers)
        if (timer.session.target == target) timer.session.occurrenceId,
    };
    for (final goal in definitions) {
      if (goal.value is QuantityGoalTarget &&
          goal.scope == TaskGoalScope.occurrence) {
        final records = (await goals.history(goal.id))
            .fold((f) => throw f, (v) => v);
        ids.addAll(records.map((row) => row.occurrenceId));
      }
    }
    return ids.whereType<String>().toList();
  }

  /// Resolves exact retained activity metadata without performing materialization.
  Future<OccurrenceActivityReference?> reference(
    WorkTarget target,
    String occurrenceId,
  ) => createAuthority().reference(target, occurrenceId);
}
