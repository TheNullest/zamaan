import 'package:zamaan/core/utils/typedef.dart';

import '../../entities/work_target.dart';

/// Current optional estimate and lifetime actual for one exact work target.
typedef WorkEffort = ({int? minutes, Duration actual});

/// Work estimates and explicit, append-only historical organization correction.
abstract interface class WorkInsightsRepository {
  /// Observes an exact [target] for [owner] without including descendant time.
  Stream<WorkEffort> watchEffort(WorkTarget target, String owner);

  /// Writes [minutes] or clears the estimate with null. [expected] prevents
  /// replacing a more recent edit, and [current] guards navigation authority.
  EResultFuture<void> setEstimate(
    WorkTarget target, {
    required String owner,
    required int? expected,
    required int? minutes,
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
