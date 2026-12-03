import 'package:equatable/equatable.dart';

import 'work_target.dart';

enum TaskGoalKind { duration, quantity }

enum TaskGoalScope { cumulative, occurrence }

final class QuantityUnit extends Equatable {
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
  final String id;
  final String label;
  final int decimalPlaces;
  @override
  List<Object?> get props => [id, label, decimalPlaces];
}

sealed class GoalTarget extends Equatable {
  const GoalTarget();
  TaskGoalKind get kind;
}

final class DurationGoalTarget extends GoalTarget {
  DurationGoalTarget(this.duration) {
    if (duration.inMilliseconds <= 0 || duration.inMicroseconds % 1000 != 0) {
      throw ArgumentError(
        'A positive millisecond-precision duration is required.',
      );
    }
  }
  final Duration duration;
  @override
  TaskGoalKind get kind => TaskGoalKind.duration;
  @override
  List<Object?> get props => [duration];
}

final class QuantityGoalTarget extends GoalTarget {
  QuantityGoalTarget({required this.minorUnits, required this.unitId}) {
    if (minorUnits <= 0 || unitId.isEmpty) {
      throw ArgumentError('A positive quantity and unit are required.');
    }
  }
  final int minorUnits;
  final String unitId;
  @override
  TaskGoalKind get kind => TaskGoalKind.quantity;
  @override
  List<Object?> get props => [minorUnits, unitId];
}

final class TaskGoal extends Equatable {
  const TaskGoal({
    required this.id,
    required this.ownerId,
    required this.target,
    required this.scope,
    required this.value,
    required this.revision,
  });
  final String id;
  final String ownerId;
  final WorkTarget target;
  final TaskGoalScope scope;
  final GoalTarget value;
  final int revision;
  @override
  List<Object?> get props => [id, ownerId, target, scope, value, revision];
}

final class GoalProgressRecord extends Equatable {
  const GoalProgressRecord({
    required this.id,
    required this.goalId,
    required this.goalRevision,
    required this.delta,
    required this.recordedAt,
    this.occurrenceId,
    this.correctionOf,
  });
  final String id, goalId;
  final int goalRevision, delta;
  final DateTime recordedAt;
  final String? occurrenceId, correctionOf;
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

sealed class GoalProgressValue {
  const GoalProgressValue();
}

final class DurationProgress extends GoalProgressValue {
  const DurationProgress(this.value);
  final Duration value;
}

final class QuantityProgress extends GoalProgressValue {
  const QuantityProgress(this.minorUnits, this.unitId);
  final int minorUnits;
  final String unitId;
}
