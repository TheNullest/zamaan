import 'package:zamaan/core/utils/typedef.dart';

import '../entities/work_target.dart';
import '../entities/schedule/materialization_window.dart';
import '../entities/schedule/recurrence_rule.dart';
import '../entities/schedule/schedule_definition.dart';
import '../entities/schedule/schedule_edit.dart';

/// One owned calendar source: [WorkTarget] and display title identify the task
/// or subtask. The stable schedule id also covers historical placements whose
/// current legacy intent has no safe expandable definition.
typedef CalendarSource = ({
  String scheduleId,
  WorkTarget target,
  String title,
  ScheduleDefinition? definition,
});

/// One skipped occurrence plus its current, owned schedule and target title.
/// The occurrence retains its last stored placement, not a restored prediction.
typedef SkippedOccurrenceEntry = ({
  ScheduleOccurrence occurrence,
  ScheduleDefinition schedule,
  String title,
});

/// One bounded, immutable page in stable occurrence-ID order. [nextAfterId]
/// is null when no further row existed at this snapshot; it is not a count.
final class SkippedOccurrencePage {
  /// Copies [entries] and retains the exclusive continuation cursor.
  SkippedOccurrencePage(
    Iterable<SkippedOccurrenceEntry> entries, {
    required this.nextAfterId,
  }) : entries = List.unmodifiable(entries);

  /// Hard upper bound on returned rows, excluding one SQL look-ahead row.
  static const maxPageSize = 100;

  /// Committed records in deterministic order, never materialized by discovery.
  final List<SkippedOccurrenceEntry> entries;

  /// Last returned ID if another matching record exists, otherwise null.
  final String? nextAfterId;
}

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
  /// explicit current civil-day ordinal for floating slots, checked against
  /// the injected editing clock. A changed day invalidates the plan rather
  /// than advancing the caller's context. Ambiguous changes fail atomically.
  /// [historicalDeviceZone] is required if uncached follow-device history
  /// needs a zone and none was recorded. Never use the current device zone
  /// to fill that gap or change a stored historical placement.
  EResultFuture<ScheduleDefinition> revise(
    ScheduleDefinition schedule,
    RecurrenceRule rule, {
    int? civilToday,
    String? historicalDeviceZone,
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

  /// Loads an owned [occurrenceId] with its active exception and durable edit
  /// token against the observed current [schedule] revision.
  EResultFuture<OccurrenceEditState> occurrenceForEdit(
    ScheduleDefinition schedule,
    String occurrenceId,
  );

  /// Applies one [action] with the [observed] revision and token. Only a
  /// move accepts a [destination]. [civilToday] supplies the floating-day
  /// boundary when needed. Protected/stale rows and invalid projections fail.
  EResultFuture<OccurrenceEditState> editOccurrence(
    OccurrenceEditState observed,
    OccurrenceEditAction action, {
    ScheduleDestination? destination,
    int? civilToday,
  });

  /// Previews editing from [occurrenceId]'s original slot, not its move.
  /// [replacement] supplies new intent. With [inheritTermination], preserve
  /// the remaining valid count or absolute inclusive end. Otherwise an
  /// explicit count describes the new suffix, not the consumed prefix.
  /// [civilToday] supplies the same floating-date boundary as confirmation.
  EResultFuture<ScheduleSplitPreview> previewSplit(
    ScheduleDefinition schedule,
    String occurrenceId,
    RecurrenceRule replacement, {
    bool inheritTermination = true,
    int? civilToday,
  });

  /// Confirms [preview] atomically if its schedule and occurrence token remain
  /// current. [civilToday] supplies the explicit floating-day boundary.
  EResultFuture<ScheduleDefinition> editFuture(
    ScheduleSplitPreview preview, {
    int? civilToday,
  });

  /// Replaces editable intent across [schedule] with [rule], reconciling known
  /// unprotected projections atomically. [civilToday] is required for affected
  /// floating placements. Ambiguous history and exceptions reject the edit.
  /// [historicalDeviceZone] explicitly supplies the named projection context
  /// for old follow-device slots; it never replaces stored placements.
  EResultFuture<ScheduleDefinition> editAll(
    ScheduleDefinition schedule,
    RecurrenceRule rule, {
    int? civilToday,
    String? historicalDeviceZone,
  });

  /// Plans a whole-series replacement without writes or recurrence materialization.
  /// [civilToday] and [historicalDeviceZone] carry the same explicit context as
  /// [editAll]. Returns the exact rule, bounded row-action counts and a token.
  /// The current revision, historical fences and protected state are validated.
  EResultFuture<ScheduleWholePreview> previewAll(
    ScheduleDefinition schedule,
    RecurrenceRule replacement, {
    int? civilToday,
    String? historicalDeviceZone,
  });

  /// Replans and atomically applies [preview] only while its observed state,
  /// rule, temporal boundaries and context still match. An optional [civilToday]
  /// must equal the captured value; omission reuses it. Never silently rebase.
  EResultFuture<ScheduleDefinition> editAllConfirmed(
    ScheduleWholePreview preview, {
    int? civilToday,
  });

  /// Watches one page of active skipped structured placements for [ownerId].
  /// [window] must cover exactly one civil day with independent instant bounds.
  /// [afterId] is exclusive and belongs to the same owner/day/filter scope;
  /// [limit] is 1..100. Page membership uses the last stored placement, with
  /// timed overlap and floating civil membership matching the visible agenda.
  /// This read never materializes, restores, or changes calendar counts.
  /// Committed changes update the page; pages are not a frozen multi-page
  /// snapshot. Reopening from the first page discovers earlier insertions.
  /// Invalid bounds, ownership loss and persistence failures surface as errors.
  Stream<SkippedOccurrencePage> watchSkippedPlacements({
    required String ownerId,
    required MaterializationWindow window,
    String? afterId,
    int limit = SkippedOccurrencePage.maxPageSize,
    String? projectId,
    String? categoryId,
    String? tagId,
  });

  /// Observes owned current definitions matching optional task organization.
  /// Subtasks inherit their parent context. Emits on committed input changes,
  /// including exception restoration, but not materialization cache writes.
  Stream<List<CalendarSource>> watchCalendarInputs({
    String? projectId,
    String? categoryId,
    String? tagId,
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
  /// is null only before any override; after restoration use the token from
  /// [occurrenceForEdit]. [destination] and its resolved [placement]
  /// must both be provided for a move, or both omitted for a skip.
  /// [civilToday] is required if either placement is floating and is checked
  /// against the fresh editing clock inside the transaction.
  EResultFuture<ScheduleException> overrideOccurrence(
    ScheduleDefinition schedule,
    String occurrenceId, {
    required int? expectedVersion,
    ScheduleDestination? destination,
    SchedulePlacement? placement,
    int? civilToday,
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

/// Explicit suppression of missed slots without moving their stored placement.
/// Separate from ordinary future placement edits and execution status changes.
abstract interface class HistoricalOccurrenceSuppressionRepository {
  /// Suppresses a missed, unlinked planned base slot when
  /// [skipped] is true. False restores an elapsed or retained skip to its exact
  /// stored base placement, only when that placement can be safely verified.
  /// Both operations preserve history and advance the exception token.
  /// [civilToday] supplies the captured floating-day context; [current] guards
  /// the route lifetime within the transaction. Neither command changes work.
  EResultFuture<OccurrenceEditState> setHistoricalSuppression(
    OccurrenceEditState observed, {
    required bool skipped,
    int? civilToday,
    bool Function()? current,
  });
}

/// Checked execution commands, independent of placement edits and goal activity.
/// Implemented by production scheduling storage; legacy read/test adapters may
/// support only [ScheduleRepository].
abstract interface class OccurrenceLifecycleRepository {
  /// Changes only the execution state of the exact observed structured slot.
  /// [completed] selects completed or planned (reopen). A completed slot's
  /// placement remains retained even after reopening. Active associated timer
  /// sessions block completion, not reopening. [current] is an optional
  /// route-lifetime guard checked inside the transaction before commit.
  EResultFuture<OccurrenceEditState> setOccurrenceCompletion(
    OccurrenceEditState observed, {
    required bool completed,
    bool Function()? current,
  });
}
