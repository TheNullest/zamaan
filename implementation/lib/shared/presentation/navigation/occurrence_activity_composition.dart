// Activity dependencies are resolved only at the navigation composition boundary.
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/di/init_dependencies.dart' show sl, loadTimeTargets;
import 'package:zamaan/features/task_center/data/repositories/drift_occurrence_activity_authority.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/occurrence_activity_authority.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task_goal_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';
import 'package:zamaan/features/task_center/presentation/activity/occurrence_activity_page.dart';
import 'package:zamaan/features/task_center/presentation/activity/occurrence_activity_picker.dart';
import 'package:zamaan/features/task_center/presentation/activity/occurrence_activity_selection.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/timer_cubit.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

/// Coordinates the existing shared connection and repositories. Each adapter
/// is stateless and has no independent connection, subscription or disposal.
OccurrenceActivityAuthority createOccurrenceActivityAuthority() =>
    DriftOccurrenceActivityAuthority(
      sl<SqlStore>(),
      sl<ScheduleRepository>(),
      sl<CurrentUserProvider>(),
    );

/// Creates the same selected activity page regardless of its entry point.
Widget buildOccurrenceActivity(OccurrenceActivitySelection selection) =>
    OccurrenceActivityPage(
      selection: selection,
      timer: sl<TimerCubit>(),
      time: sl<TimeTrackingRepository>(),
      goals: sl<TaskGoalRepository>(),
      occurrenceGoals: sl<OccurrenceGoalRepository>(),
    );

/// Opens an explicit picker for a fixed saved target or a global target choice.
/// The picker owns its selection and all route-scoped resources until return.
Future<void> openOccurrenceActivity(
  BuildContext context,
  WorkTarget? target,
) async {
  if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) return;
  await Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => OccurrenceActivityPicker(
        repository: sl<ScheduleRepository>(),
        authority: createOccurrenceActivityAuthority(),
        identity: sl<CurrentUserProvider>(),
        loadTargets: loadTimeTargets,
        activityBuilder: buildOccurrenceActivity,
        fixedTarget: target,
      ),
    ),
  );
}

/// Resolves exact retained activity metadata without performing materialization.
Future<OccurrenceActivityReference?> readOccurrenceActivityReference(
  WorkTarget target,
  String occurrenceId,
) => createOccurrenceActivityAuthority().reference(target, occurrenceId);
