import 'package:zamaan/core/utils/typedef.dart';

import '../../entities/work_target.dart';

/// Current optional estimate and lifetime actual for one exact work target.
typedef WorkEffort = ({int? minutes, Duration actual, int revision});

/// One explicit estimate save with its prior value and effective instant.
/// A first lifetime revision can preserve an undated legacy prior estimate.
typedef EffortRevision = ({
  int revision,
  DateTime effectiveAt,
  int? previousMinutes,
  int? minutes,
});

/// Explicit civil-day allocations within a period. No allocations stays unknown.
typedef PeriodPlan = ({int? minutes, int allocatedDays});

/// Work estimates and explicit, append-only historical organization correction.
abstract interface class WorkInsightsRepository {
  /// Observes an exact [target] for [owner] without including descendant time.
  Stream<WorkEffort> watchEffort(
    WorkTarget target,
    String owner, {
    int? civilDay,
    String? occurrenceId,
  });

  /// Reads at most the 25 most recent saves for this exact scope.
  Future<List<EffortRevision>> estimateHistory(
    WorkTarget target,
    String owner, {
    int? civilDay,
    String? occurrenceId,
  });

  /// Observes the sum of explicit date allocations for one exact target.
  /// [firstDay] and [lastDay] are inclusive Gregorian day ordinals.
  Stream<PeriodPlan> watchPeriodPlan(
    WorkTarget target,
    String owner,
    int firstDay,
    int lastDay,
  );

  /// Writes [minutes] or clears the estimate with null. [expected] prevents
  /// replacing a more recent edit, and [current] guards navigation authority.
  /// [expectedRevision] also detects changes that returned to the same value.
  /// [civilDay] or [occurrenceId] selects a separate explicit allocation.
  EResultFuture<void> setEstimate(
    WorkTarget target, {
    required String owner,
    required int? expected,
    required int? minutes,
    int? expectedRevision,
    int? civilDay,
    String? occurrenceId,
    required bool Function() current,
  });

  /// Applies the target's current membership to closed historical time and
  /// records the [reason] and prior [expectedRevision] for stale-write checks.
  EResultFuture<void> reassociateTime(
    String segmentId, {
    required String owner,
    required int expectedRevision,
    required String reason,
    required bool Function() current,
  });
}
