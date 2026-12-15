import 'package:zamaan/core/utils/typedef.dart';

import '../entities/deadline.dart';
import '../entities/work_target.dart';

/// A saved target's exact observed optional deadline and its owning profile.
/// Snapshot equality detects ordinary stale edits, not identical-value ABA.
typedef DeadlineObservation = ({
  String owner,
  WorkTarget target,
  DeadlineValue? value,
});

/// Independent owned deadline authority. No schedule or execution mutation is
/// permitted as a consequence of a deadline edit or of time passing.
abstract interface class DeadlineRepository {
  /// Reads one saved target in the caller's captured profile.
  EResultFuture<DeadlineObservation> observe(String owner, WorkTarget target);

  /// Replaces or removes the exact observed deadline inside one transaction.
  /// [current] is an optional route-lifetime guard checked before and after
  /// the mutation. Null [intent] explicitly removes the deadline.
  EResultFuture<DeadlineObservation> replace(
    DeadlineObservation observed,
    DeadlineIntent? intent, {
    bool Function()? current,
  });

  /// Watches the currently selected profile's committed deadlines as one
  /// query for task-list presentation (no per-row queries).
  Stream<Map<WorkTarget, DeadlineValue>> watchSelected();

  /// Shares the application's injected clock with deadline display.
  DateTime now();

  /// Captures the device's named timezone for an explicit fixed-zone choice.
  Future<String> captureDeviceZone();
}
