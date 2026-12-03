// Future synchronization contract only. No implementation is registered and active
// repositories do not enqueue remote writes.
//
import 'package:zamaan/core/utils/typedef.dart';

/// Remote mutation that must eventually be synchronized.
enum PendingSyncAction {
  /// Create variant of PendingSyncAction.
  create,

  /// Update variant of PendingSyncAction.
  update,

  /// Delete variant of PendingSyncAction.
  delete,
}

/// Future contract for storing/flushing remote mutations; currently unregistered.
///
/// This describes a possible later integration. Current Drift repositories write
/// locally and do not call this contract; no outbox processor is implemented.
///
/// A concrete implementation may persist full payloads, entity IDs, operation
/// metadata, retries, timestamps, device IDs, or conflict information. This base
/// contract only captures the minimum needed by shared repositories.
abstract class SyncOutbox {
  /// Adds a pending sync operation for one entity.
  ///
  /// [entityType] lets a shared outbox route work to the correct concrete
  /// repository or remote endpoint later.
  ///
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [action]: Asynchronous operation executed within this helper boundary.
  EResultFutureVoid add({
    required String entityType,
    required String entityId,
    required String userId,
    required PendingSyncAction action,
  });

  /// Attempts to push pending operations for [userId] to the remote source.
  ///
  /// Implementations should keep failed operations queued so they can be
  /// retried later.
  EResultFutureVoid flush({required String userId});
}
