import 'package:zamaan/core/utils/typedef.dart';

import '../../entities/work_target.dart';

/// Explicit transitions applied to one saved task or subtask.
enum WorkLifecycleAction {
  /// Cancels pending execution.
  cancel,

  /// Returns cancelled work to pending.
  reopen,

  /// Moves a task or subtask into the archive without changing its completion status.
  archive,

  /// Returns a task or subtask to the regular workspace.
  unarchive,
}

/// Committed consequences bound to the exact task or subtask presented for
/// confirmation, even when another target has identical status and counts.
/// Timer count includes occurrence timers and both running and paused sessions.
typedef WorkLifecycleReview = ({
  WorkTarget target,
  String owner,
  String status,
  bool archived,
  int? updatedAt,
  int timers,
  int schedules,
  int independentlyScheduledChildren,
});

/// Owns lifecycle review and its compare-before-write transaction.
abstract interface class WorkLifecycleRepository {
  /// Loads consequences for the exact saved [target].
  EResultFuture<WorkLifecycleReview> review(WorkTarget target);

  /// Commits the chosen [action] if [expected] binds [target] and still matches
  /// its committed consequences while the route remains [current]. Timers must
  /// first be stopped via the timer workflow.
  EResultFuture<void> change(
    WorkTarget target,
    WorkLifecycleAction action,
    WorkLifecycleReview expected, {
    required bool Function() current,
  });
}
