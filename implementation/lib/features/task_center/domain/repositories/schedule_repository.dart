// Pure contract for schedule operations. Implementations own storage/integrity; legacy
// contracts may remain unregistered.
//
import 'package:zamaan/core/utils/typedef.dart';

import '../entities/work_target.dart';
import '../entities/schedule/recurrence_rule.dart';
import '../entities/schedule/schedule_definition.dart';

/// Contract for schedule storage/queries. Implementations enforce ownership without
/// leaking database rows.
abstract interface class ScheduleRepository {
  /// Persists a new owned record and returns its identity/payload after success;
  /// validation/constraint failures remain explicit results.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  /// [rule]: Validated nominal recurrence intent; storage does not expand it.
  EResultFuture<ScheduleDefinition> create({
    required String id,
    required WorkTarget target,
    required RecurrenceRule rule,
  });

  /// Appends a revision and advances its current pointer only when the supplied revision
  /// is current. Earlier targets/history remain.
  ///
  /// [rule]: Validated nominal recurrence intent; storage does not expand it.
  EResultFuture<ScheduleDefinition> revise(
    ScheduleDefinition schedule,
    RecurrenceRule rule,
  );

  /// Reads current definitions for exactly one owned task/subtask.
  ///
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  EResultFuture<List<ScheduleDefinition>> forTarget(WorkTarget target);

  /// Stores a validated projection, protecting completed occurrence
  /// identity/dates/revision. Does not expand recurrence.
  EResultFuture<void> saveOccurrence(ScheduleOccurrence occurrence);

  /// Marks an owned occurrence complete without rewriting its projection/history.
  ///
  /// [occurrenceId]: Optional occurrence identity validated against the same owner/target.
  EResultFuture<void> completeOccurrence(String occurrenceId);

  /// Observes a half-open occurrence window and organization filters; subtask context
  /// joins through its parent.
  ///
  /// [from]: Inclusive start instant/boundary.
  /// [until]: Exclusive end instant/boundary.
  /// [projectId]: Optional task-owned membership; subtasks derive context through the parent.
  /// [categoryId]: Sole optional task category; no duplicate subtask assignment is stored.
  Stream<List<ScheduleOccurrence>> watchAgenda(
    DateTime from,
    DateTime until, {
    String? projectId,
    String? categoryId,
    String? tagId,
  });
}
