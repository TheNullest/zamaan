// Pure contract for task goal operations. Implementations own storage/integrity; legacy
// contracts may remain unregistered.
//
import 'package:zamaan/core/utils/typedef.dart';

import '../entities/task_goal.dart';
import '../entities/occurrence_goal_attribution.dart';
import '../entities/work_target.dart';

/// Bounded newest-first quantity audit page. [rows] contains at most
/// the requested number of original/correction records; [hasOlder] signals an
/// additional matching record without exposing it in this page.
typedef CumulativeQuantityPage = ({
  List<GoalProgressRecord> rows,
  bool hasOlder,
});

/// Contract for task goal storage/queries. Implementations enforce ownership without
/// leaking database rows.
abstract interface class TaskGoalRepository {
  /// Persists a named unit and its decimal precision; no conversion formulas are created.
  ///
  /// [unit]: Selected named unit and fixed decimal precision.
  /// [current] lets the originating route revoke the pending write.
  EResultFuture<void> createUnit(QuantityUnit unit, {bool Function()? current});

  /// Lists owned named units in label/identity order with fixed decimal precision.
  EResultFuture<List<QuantityUnit>> units();

  /// Persists a new owned record and returns its identity/payload after success;
  /// validation/constraint failures remain explicit results.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  /// [scope]: Cumulative progress or progress for one matching occurrence.
  /// [value]: Typed payload for the operation.
  /// [current] lets a route permanently revoke a pending transaction.
  /// Non-route callers may omit it. Ownership checks always apply.
  EResultFuture<TaskGoal> create({
    required String id,
    required WorkTarget target,
    required TaskGoalScope scope,
    required GoalTarget value,
    bool Function()? current,
  });

  /// Appends a revision and advances its current pointer only when the supplied revision
  /// is current. Earlier targets/history remain.
  ///
  /// [goal]: Stored goal/revision whose target and scope are validated before use.
  /// [value]: Typed payload for the operation.
  /// [current] must remain true through the final transactional check when
  /// supplied. Revocation rolls back both the pointer and revision.
  EResultFuture<TaskGoal> revise(
    TaskGoal goal,
    GoalTarget value, {
    bool Function()? current,
  });

  /// Reads current definitions for exactly one owned task/subtask.
  ///
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  EResultFuture<List<TaskGoal>> forTarget(WorkTarget target);

  /// Observes current target goals after goal/revision commits.
  ///
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  Stream<List<TaskGoal>> watchForTarget(WorkTarget target);

  /// Observes goal/time/correction changes and recomputes scoped saved progress. Open
  /// timer segments count only after closure.
  ///
  /// [goal]: Stored goal/revision whose target and scope are validated before use.
  /// [occurrenceId]: Optional occurrence identity validated against the same owner/target.
  Stream<GoalProgressValue> watchProgress(
    TaskGoal goal, {
    String? occurrenceId,
  });

  /// Returns retained targets in ascending revision order; editing never rewrites older
  /// targets.
  ///
  /// [goalId]: Stable goal identity linking its target/progress history.
  EResultFuture<List<TaskGoal>> revisions(String goalId);

  /// Appends scoped quantity progress/corrections. Duration targets reject manual quantity
  /// entries; matching repeated identities are idempotent.
  ///
  /// [progress] identifies the exact revision and original record for a
  /// correction. New cumulative entries must use the current revision; retained
  /// corrections and matching replay retain their original revision.
  /// [current] must remain true through the owning transaction when supplied.
  EResultFuture<void> record(
    GoalProgressRecord progress, {
    bool Function()? current,
  });

  /// Reads retained owner-scoped history using the segment/progress representation in the
  /// return type.
  ///
  /// [goalId]: Stable goal identity linking its target/progress history.
  EResultFuture<List<GoalProgressRecord>> history(String goalId);

  /// Reads at most [limit] (1–100) cumulative quantity audit rows, newest first.
  /// [before] is the last row of the previous page; its timestamp and ID form
  /// an exclusive stable cursor even when several records share a timestamp.
  /// This read never changes progress or historical attribution. Other scopes
  /// and owners are excluded; the full-history contract remains unchanged.
  EResultFuture<CumulativeQuantityPage> cumulativeHistoryPage(
    String goalId, {
    GoalProgressRecord? before,
    int limit = 25,
  });

  /// Reads one newest-first quantity audit page for the exact saved occurrence.
  /// The exclusive [before] cursor must belong to this goal and occurrence.
  EResultFuture<CumulativeQuantityPage> occurrenceHistoryPage(
    String goalId,
    String occurrenceId, {
    GoalProgressRecord? before,
    int limit = 25,
  });

  /// Computes raw scoped quantity or saved effective-time progress. Use
  /// [OccurrenceGoalRepository] for authoritative historical attainment.
  /// Attainment never changes task completion.
  ///
  /// [goal]: Stored goal/revision whose target and scope are validated before use.
  /// [occurrenceId]: Optional occurrence identity validated against the same owner/target.
  EResultFuture<GoalProgressValue> progress(
    TaskGoal goal, {
    String? occurrenceId,
  });
}

/// Occurrence-specific target authority, implemented by the same goal repository.
/// Existing cumulative callers can keep using [TaskGoalRepository].
abstract interface class OccurrenceGoalRepository {
  /// Reads the current preview, bound target or unresolved historical progress
  /// from one committed snapshot. Reads never create a binding.
  EResultFuture<OccurrenceGoalSnapshot> occurrenceProgress(
    String goalId,
    String occurrenceId,
  );

  /// Observes committed changes to the target, binding and effective progress.
  Stream<OccurrenceGoalSnapshot> watchOccurrenceProgress(
    String goalId,
    String occurrenceId,
  );

  /// Explicitly selects a retained revision for existing historical activity.
  /// Matching replay is safe; an existing binding cannot be changed.
  /// [current] guards the initiating route through the transaction when
  /// supplied. It expresses authorization only, never new-activity eligibility.
  EResultFuture<OccurrenceGoalSnapshot> assignHistoricalTarget(
    TaskGoal selected,
    String occurrenceId, {
    bool Function()? current,
  });
}
