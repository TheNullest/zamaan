import 'package:zamaan/core/utils/typedef.dart';

import '../entities/work_target.dart';
import '../entities/schedule/materialization_window.dart';
import '../entities/schedule/recurrence_rule.dart';
import '../entities/schedule/schedule_definition.dart';

/// Owner-scoped schedule intent, projections and edit commands. Orchestrates
/// bounded materialization without changing task, timer or goal state.
abstract interface class ScheduleRepository {
  /// Stores a new [rule] with stable [id] for the saved [target].
  EResultFuture<ScheduleDefinition> create({
    required String id,
    required WorkTarget target,
    required RecurrenceRule rule,
  });

  /// Replaces editable segments, preserving elapsed and protected records.
  /// [schedule] carries the observed current revision. [civilToday] is the
  /// current civil-day ordinal for floating slots, required if any are affected;
  /// there is no zone from which to infer it. Ambiguous changes fail atomically.
  EResultFuture<ScheduleDefinition> revise(
    ScheduleDefinition schedule,
    RecurrenceRule rule, {
    int? civilToday,
  });

  /// Replaces the suffix at [occurrenceId]'s ORIGINAL position, using the
  /// current token in [schedule]. [rule] carries the already selected suffix
  /// termination; storage does not calculate the remaining valid-slot count.
  /// [civilToday] has the same meaning as in [revise].
  EResultFuture<ScheduleDefinition> reviseFrom(
    ScheduleDefinition schedule,
    String occurrenceId,
    RecurrenceRule rule, {
    int? civilToday,
  });

  /// Reads current definitions for exactly one owned [target].
  EResultFuture<List<ScheduleDefinition>> forTarget(WorkTarget target);

  /// Observes committed current definitions for the selected owner and [target].
  Stream<List<ScheduleDefinition>> watchForTarget(WorkTarget target);

  /// Reads immutable snapshots for the owned [schedule], oldest first,
  /// including revisions referenced only by retained historical slots.
  EResultFuture<List<ScheduleDefinition>> revisionsFor(
    ScheduleDefinition schedule,
  );

  /// Reads the effective segments for [schedule], in timeline order. Legacy
  /// schedules return no segments until separately reconciled.
  EResultFuture<List<ScheduleSegment>> segmentsFor(ScheduleDefinition schedule);

  /// Materializes one observed [schedule] into [window], returning visible
  /// committed occurrences for that series, including stored moves and history.
  ///
  /// Repeating the request refreshes eligible device-zone placements using a
  /// fresh named snapshot. All recurrence pages commit together, or none do.
  /// Stale revisions, ambiguous legacy data, unsupported temporal projections
  /// and work beyond the request budget are explicit failures, not partial
  /// results. A smaller window can reduce dense-window work, but not a counted
  /// recurrence prefix or the number of active segments.
  EResultFuture<List<ScheduleOccurrence>> materialize(
    ScheduleDefinition schedule,
    MaterializationWindow window,
  );

  /// Saves an already calculated slot for its effective revision, returning
  /// the canonical persisted identity on a matching replay. Rejects stale or
  /// conflicting work and does not undo durable overrides or rewrite history.
  EResultFuture<ScheduleOccurrence> saveOccurrence(
    ScheduleOccurrence occurrence,
  );

  /// Reads the override of an owned [occurrenceId], or null if none exists.
  EResultFuture<ScheduleException?> exceptionFor(String occurrenceId);

  /// Skips or moves an existing slot in [schedule] atomically. [expectedVersion]
  /// is null for no prior override. [destination] and its resolved [placement]
  /// must both be provided for a move, or both omitted for a skip.
  EResultFuture<ScheduleException> overrideOccurrence(
    ScheduleDefinition schedule,
    String occurrenceId, {
    required int? expectedVersion,
    ScheduleDestination? destination,
    SchedulePlacement? placement,
  });

  /// Explicitly completes an owned planned [occurrenceId], without performing
  /// any task completion, timer transition, or goal update.
  EResultFuture<void> completeOccurrence(String occurrenceId);

  /// Observes a half-open timed START window with optional organization filters.
  /// Subtask organization context is inherited through its parent.
  Stream<List<ScheduleOccurrence>> watchAgenda(
    DateTime from,
    DateTime until, {
    String? projectId,
    String? categoryId,
    String? tagId,
  });

  /// Observes effective placements with half-open instant and civil bounds.
  /// Timed ranges intersect the instant window; floating dates use only civil
  /// ordinals. Suppressed and obsolete projections are excluded.
  Stream<List<ScheduleOccurrence>> watchPlacements(
    DateTime from,
    DateTime until, {
    required int civilFrom,
    required int civilUntil,
    WorkTarget? target,
    String? projectId,
    String? categoryId,
    String? tagId,
  });
}
