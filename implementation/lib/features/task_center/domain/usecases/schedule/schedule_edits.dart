import 'package:zamaan/core/utils/typedef.dart';

import '../../entities/schedule/recurrence_rule.dart';
import '../../entities/schedule/schedule_definition.dart';
import '../../entities/schedule/schedule_edit.dart';
import '../../repositories/schedule_repository.dart';

/// Application entry point for schedule edits. A caller reads the observed
/// state (or previews a split), then submits it without holding a transaction
/// open while the user is deciding. Persistence owns atomic validation.
final class ScheduleEdits {
  /// Injects the owner-scoped [repository]; this workflow stores no drafts.
  const ScheduleEdits(this.repository);

  /// Source of committed schedule revisions, occurrences and exceptions.
  final ScheduleRepository repository;

  /// Whether the injected adapter supports checked execution commands.
  bool get supportsCompletion => repository is OccurrenceLifecycleRepository;

  /// Submits one explicitly confirmed execution transition with its original
  /// observation and route guard. The adapter owns eligibility and persistence.
  EResultFuture<OccurrenceEditState> setCompletion(
    OccurrenceEditState observed, {
    required bool completed,
    bool Function()? current,
  }) {
    final Object source = repository;
    if (source is OccurrenceLifecycleRepository) {
      return source.setOccurrenceCompletion(
        observed,
        completed: completed,
        current: current,
      );
    }
    throw StateError('Occurrence lifecycle commands are unavailable.');
  }

  /// Whether this adapter can change suppression without reprojecting history.
  bool get supportsHistoricalSuppression =>
      repository is HistoricalOccurrenceSuppressionRepository;

  /// Submits the exact stored-placement suppression or restoration proposal.
  EResultFuture<OccurrenceEditState> setHistoricalSuppression(
    OccurrenceEditState observed, {
    required bool skipped,
    int? civilToday,
    bool Function()? current,
  }) {
    final Object source = repository;
    if (source is HistoricalOccurrenceSuppressionRepository) {
      return source.setHistoricalSuppression(
        observed,
        skipped: skipped,
        civilToday: civilToday,
        current: current,
      );
    }
    throw StateError('Historical suppression commands are unavailable.');
  }

  /// Reads the optimistic edit state for [id] in the observed [schedule].
  EResultFuture<OccurrenceEditState> observe(
    ScheduleDefinition schedule,
    String id,
  ) => repository.occurrenceForEdit(schedule, id);

  /// Moves [observed] to [destination]. Supply [civilToday] for any floating
  /// placement involved in the protection check.
  EResultFuture<OccurrenceEditState> move(
    OccurrenceEditState observed,
    ScheduleDestination destination, {
    int? civilToday,
  }) => repository.editOccurrence(
    observed,
    OccurrenceEditAction.move,
    destination: destination,
    civilToday: civilToday,
  );

  /// Explicitly suppresses [observed]; [civilToday] bounds floating history.
  EResultFuture<OccurrenceEditState> skip(
    OccurrenceEditState observed, {
    int? civilToday,
  }) => repository.editOccurrence(
    observed,
    OccurrenceEditAction.skip,
    civilToday: civilToday,
  );

  /// Removes the active exception from [observed] and restores its effective
  /// base rule without reusing a stale token. [civilToday] bounds floating history.
  EResultFuture<OccurrenceEditState> restore(
    OccurrenceEditState observed, {
    int? civilToday,
  }) => repository.editOccurrence(
    observed,
    OccurrenceEditAction.restore,
    civilToday: civilToday,
  );

  /// Previews remaining termination at [id] in [schedule] for [replacement].
  /// Disable [inheritTermination] to deliberately choose the new suffix limit.
  /// [civilToday] supplies the floating-date boundary for preflight protection.
  EResultFuture<ScheduleSplitPreview> previewFuture(
    ScheduleDefinition schedule,
    String id,
    RecurrenceRule replacement, {
    bool inheritTermination = true,
    int? civilToday,
  }) => repository.previewSplit(
    schedule,
    id,
    replacement,
    inheritTermination: inheritTermination,
    civilToday: civilToday,
  );

  /// Applies the confirmed [preview] with [civilToday] for floating history.
  EResultFuture<ScheduleDefinition> applyFuture(
    ScheduleSplitPreview preview, {
    int? civilToday,
  }) => repository.editFuture(preview, civilToday: civilToday);

  /// Obtains an exact read-only whole-series plan for [replacement], preserving
  /// the explicit floating and historical device-zone context until confirmation.
  EResultFuture<ScheduleWholePreview> previewAll(
    ScheduleDefinition schedule,
    RecurrenceRule replacement, {
    int? civilToday,
    String? historicalDeviceZone,
  }) => repository.previewAll(
    schedule,
    replacement,
    civilToday: civilToday,
    historicalDeviceZone: historicalDeviceZone,
  );

  /// Applies only the reviewed [preview]. An explicitly supplied [civilToday]
  /// must match the captured day; storage rechecks all temporal eligibility.
  EResultFuture<ScheduleDefinition> applyAllConfirmed(
    ScheduleWholePreview preview, {
    int? civilToday,
  }) => repository.editAllConfirmed(preview, civilToday: civilToday);

  /// Applies [rule] to all editable slots of [schedule], preserving protected
  /// history. [civilToday] supplies the floating-day boundary.
  /// [historicalDeviceZone] supplies explicit context for uncached device slots.
  EResultFuture<ScheduleDefinition> applyAll(
    ScheduleDefinition schedule,
    RecurrenceRule rule, {
    int? civilToday,
    String? historicalDeviceZone,
  }) => repository.editAll(
    schedule,
    rule,
    civilToday: civilToday,
    historicalDeviceZone: historicalDeviceZone,
  );
}
