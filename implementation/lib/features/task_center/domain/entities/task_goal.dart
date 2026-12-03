// Pure typed duration/quantity targets, scopes, fixed unit precision and retained
// progress/revisions. Completion remains explicit.
//
import 'package:equatable/equatable.dart';

import 'work_target.dart';

/// The two independently allowed target kinds; each task/subtask can own at most one of each.
enum TaskGoalKind {
  /// Target measured from saved elapsed time.
  duration,

  /// Target measured independently in exact unit-scaled quantities.
  quantity,
}

/// Whether records accumulate across the target or are restricted to one matching occurrence.
enum TaskGoalScope {
  /// Progress accumulates across matching records.
  cumulative,

  /// Progress belongs to one matching scheduled occurrence.
  occurrence,
}

/// Named quantity identity and fixed decimal precision. Supports exact minor units, not
/// arbitrary conversion formulas.
final class QuantityUnit extends Equatable {
  /// Constructs QuantityUnit from supplied fields, rejecting the invariant violations
  /// below with ArgumentError before the value is used.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [decimalPlaces]: Decimal scale from zero through six for exact minor-unit quantities.
  QuantityUnit({
    required this.id,
    required this.label,
    this.decimalPlaces = 0,
  }) {
    if (id.isEmpty ||
        label.trim().isEmpty ||
        decimalPlaces < 0 ||
        decimalPlaces > 6) {
      throw ArgumentError('Invalid measurement unit.');
    }
  }

  /// Stable identity retained across edits and rehydration.
  final String id;

  /// Human-readable label; it does not define a measurement conversion.
  final String label;

  /// Decimal scale from zero through six for exact minor-unit quantities.
  final int decimalPlaces;

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [id, label, decimalPlaces];
}

/// Closed family of duration and quantity target payloads; the kind determines progress
/// storage/derivation.
sealed class GoalTarget extends Equatable {
  /// Creates GoalTarget from its explicit dependencies and values.
  const GoalTarget();

  /// Discriminator for the typed target; callers branch on type/kind rather than a
  /// mutable flag.
  TaskGoalKind get kind;
}

/// Positive millisecond-precision duration target. Progress is derived from associated saved
/// time, not independently entered.
final class DurationGoalTarget extends GoalTarget {
  /// Constructs DurationGoalTarget from supplied fields, rejecting the invariant
  /// violations below with ArgumentError before the value is used.
  DurationGoalTarget(this.duration) {
    if (duration.inMilliseconds <= 0 || duration.inMicroseconds % 1000 != 0) {
      throw ArgumentError(
        'A positive millisecond-precision duration is required.',
      );
    }
  }

  /// Retained duration component of this duration goal target value.
  final Duration duration;

  /// Discriminator for the typed target; callers branch on type/kind rather than a
  /// mutable flag.
  @override
  TaskGoalKind get kind => TaskGoalKind.duration;

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [duration];
}

/// Positive exact minor-unit target associated with one named unit identity.
final class QuantityGoalTarget extends GoalTarget {
  /// Constructs QuantityGoalTarget from supplied fields, rejecting the invariant
  /// violations below with ArgumentError before the value is used.
  ///
  /// [minorUnits]: Exact integer quantity at the unit decimal scale; no conversion formula is
  /// implied.
  /// [unitId]: Stable quantity-unit identity; precision belongs to that unit.
  QuantityGoalTarget({required this.minorUnits, required this.unitId}) {
    if (minorUnits <= 0 || unitId.isEmpty) {
      throw ArgumentError('A positive quantity and unit are required.');
    }
  }

  /// Exact integer quantity at the unit decimal scale; no conversion formula is implied.
  final int minorUnits;

  /// Stable quantity-unit identity; precision belongs to that unit.
  final String unitId;

  /// Discriminator for the typed target; callers branch on type/kind rather than a
  /// mutable flag.
  @override
  TaskGoalKind get kind => TaskGoalKind.quantity;

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [minorUnits, unitId];
}

/// One target definition at a retained revision, with explicit owner, work target and
/// progress scope.
final class TaskGoal extends Equatable {
  /// Creates TaskGoal from its explicit dependencies and values.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [ownerId]: Stable local-profile owner used by scoped relationships.
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  /// [scope]: Cumulative progress or progress for one matching occurrence.
  /// [value]: Typed payload for the operation.
  /// [revision]: Persisted revision number used for history and stale-edit checks.
  const TaskGoal({
    required this.id,
    required this.ownerId,
    required this.target,
    required this.scope,
    required this.value,
    required this.revision,
  });

  /// Stable identity retained across edits and rehydration.
  final String id;

  /// Stable local-profile owner used by scoped relationships.
  final String ownerId;

  /// Associated task/subtask; where nullable, null denotes a standalone manual record.
  final WorkTarget target;

  /// Cumulative progress or progress for one matching occurrence.
  final TaskGoalScope scope;

  /// Typed goal target payload.
  final GoalTarget value;

  /// Persisted revision number used for history and stale-edit checks.
  final int revision;

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [id, ownerId, target, scope, value, revision];
}

/// Append-only signed quantity entry attributed to a goal revision/scope; corrections
/// identify earlier records.
final class GoalProgressRecord extends Equatable {
  /// Creates GoalProgressRecord from its explicit dependencies and values.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [goalId]: Stable goal identity linking its target/progress history.
  /// [goalRevision]: Target revision to which this progress entry is historically attributed.
  /// [delta]: Signed quantity change; negative corrections identify an earlier progress
  /// record.
  /// [recordedAt]: Recorded instant serialized as UTC epoch milliseconds.
  /// [occurrenceId]: Optional occurrence identity validated against the same owner/target.
  /// [correctionOf]: Original quantity-progress identity corrected by this entry, when
  /// present.
  const GoalProgressRecord({
    required this.id,
    required this.goalId,
    required this.goalRevision,
    required this.delta,
    required this.recordedAt,
    this.occurrenceId,
    this.correctionOf,
  });

  /// [id]: Stable identity retained across edits and rehydration.
  /// [goalId]: Stable goal identity linking its target/progress history.
  final String id, goalId;

  /// [goalRevision]: Target revision to which this progress entry is historically attributed.
  /// [delta]: Signed quantity change; negative corrections identify an earlier progress
  /// record.
  final int goalRevision, delta;

  /// Recorded instant serialized as UTC epoch milliseconds.
  final DateTime recordedAt;

  /// [occurrenceId]: Optional occurrence identity validated against the same owner/target.
  /// [correctionOf]: Original quantity-progress identity corrected by this entry, when
  /// present.
  final String? occurrenceId, correctionOf;

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [
    id,
    goalId,
    goalRevision,
    delta,
    recordedAt,
    occurrenceId,
    correctionOf,
  ];
}

/// Read-only computed goal progress returned independently of explicit task completion.
sealed class GoalProgressValue {
  /// Creates GoalProgressValue from its explicit dependencies and values.
  const GoalProgressValue();
}

/// Effective saved elapsed time for a validated goal/scope. Open timer segments are excluded.
final class DurationProgress extends GoalProgressValue {
  /// Creates DurationProgress from its explicit dependencies and values.
  ///
  /// [value]: Typed payload for the operation.
  const DurationProgress(this.value);

  /// Computed elapsed duration.
  final Duration value;
}

/// Exact accumulated minor units paired with the original named unit identity.
final class QuantityProgress extends GoalProgressValue {
  /// Creates QuantityProgress from its explicit dependencies and values.
  ///
  /// [minorUnits]: Exact integer quantity at the unit decimal scale; no conversion formula is
  /// implied.
  /// [unitId]: Stable quantity-unit identity; precision belongs to that unit.
  const QuantityProgress(this.minorUnits, this.unitId);

  /// Exact integer quantity at the unit decimal scale; no conversion formula is implied.
  final int minorUnits;

  /// Stable quantity-unit identity; precision belongs to that unit.
  final String unitId;
}
