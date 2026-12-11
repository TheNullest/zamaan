import 'task_goal.dart';

/// Whether an occurrence has an authoritative historical target.
enum OccurrenceGoalAttribution {
  /// No relevant activity exists; the current target is only a preview.
  preview,

  /// An immutable revision has been bound to this goal and occurrence.
  bound,

  /// Relevant activity exists but no historical target has been authorized.
  unresolved,
}

/// How an immutable occurrence-goal revision was selected.
enum OccurrenceGoalBindingSource {
  /// The first qualifying activity committed together with the binding.
  firstActivity,

  /// The user explicitly selected a retained revision for existing activity.
  historicalAssignment,
}

/// Durable target authority, separate from the time and quantity records.
final class OccurrenceGoalBinding {
  /// Identifies one owned goal/occurrence pair and its retained revision.
  const OccurrenceGoalBinding({
    required this.ownerId,
    required this.goalId,
    required this.occurrenceId,
    required this.revision,
    required this.boundAt,
    required this.source,
  });

  /// Local profile owning the goal and occurrence.
  final String ownerId;

  /// Stable goal identity.
  final String goalId;

  /// Stable nominal occurrence identity, independent of placement.
  final String occurrenceId;

  /// Immutable target revision.
  final int revision;

  /// Commit-time UTC audit instant, not an activity date or ordering rule.
  final DateTime boundAt;

  /// Explicit provenance of the target choice.
  final OccurrenceGoalBindingSource source;
}

/// One consistent committed read of progress and target authority.
/// A preview has no binding; unresolved history deliberately has no target.
final class OccurrenceGoalSnapshot {
  /// Constructs the snapshot from a single repository read transaction.
  OccurrenceGoalSnapshot({
    required this.goalId,
    required this.occurrenceId,
    required this.attribution,
    required this.target,
    required this.progress,
    this.binding,
  }) {
    final selected = target;
    final retained = binding;
    if ((attribution == OccurrenceGoalAttribution.unresolved) !=
            (selected == null) ||
        (attribution == OccurrenceGoalAttribution.bound) !=
            (retained != null) ||
        (selected != null &&
            (selected.id != goalId ||
                selected.scope != TaskGoalScope.occurrence)) ||
        (retained != null &&
            (retained.goalId != goalId ||
                retained.occurrenceId != occurrenceId ||
                retained.revision != selected?.revision ||
                retained.ownerId != selected?.ownerId))) {
      throw ArgumentError('Inconsistent occurrence goal attribution.');
    }
  }

  /// Stable identity of the goal whose progress was read.
  final String goalId;

  /// Explicit occurrence identity; no date matching is performed.
  final String occurrenceId;

  /// Distinguishes a preview, a bound target and unresolved history.
  final OccurrenceGoalAttribution attribution;

  /// Retained or preview target; absent for unresolved historical activity.
  final TaskGoal? target;

  /// Exact committed progress, even when the target is unresolved.
  final GoalProgressValue progress;

  /// Durable historical target authority, absent until explicitly bound.
  final OccurrenceGoalBinding? binding;

  /// Exact attainment comparison. Unknown history never reports success or
  /// failure against a guessed target; no completion command is performed.
  bool? get attained {
    final value = target?.value;
    if (value == null) return null;
    return switch ((value, progress)) {
      (DurationGoalTarget t, DurationProgress p) =>
        p.value.inMilliseconds >= t.duration.inMilliseconds,
      (QuantityGoalTarget t, QuantityProgress p) when t.unitId == p.unitId =>
        p.minorUnits >= t.minorUnits,
      _ => throw StateError('Goal and progress types do not match.'),
    };
  }
}
