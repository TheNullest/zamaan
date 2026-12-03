// Exactly one task or subtask identity without generated rows or platform APIs.
//
import 'package:equatable/equatable.dart';

/// Distinguishes top-level tasks from one-level subtasks for explicit foreign-key selection.
enum WorkTargetKind {
  /// Top-level task association.
  task,

  /// One-level child-task association.
  subtask,
}

/// Nonempty stable identity of exactly one task or subtask. Does not verify ownership until a
/// repository command/query validates it.
final class WorkTarget extends Equatable {
  /// Constructs WorkTarget from supplied fields, rejecting the invariant violations below
  /// with ArgumentError before the value is used.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  WorkTarget(this.kind, this.id) {
    if (id.isEmpty) throw ArgumentError('Target ID is required.');
  }

  /// Creates WorkTarget from its explicit dependencies and values.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  WorkTarget.task(String id) : this(WorkTargetKind.task, id);

  /// Creates WorkTarget from its explicit dependencies and values.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  WorkTarget.subtask(String id) : this(WorkTargetKind.subtask, id);

  /// Retained kind component of this work target value.
  final WorkTargetKind kind;

  /// Stable identity retained across edits and rehydration.
  final String id;

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [kind, id];
}
