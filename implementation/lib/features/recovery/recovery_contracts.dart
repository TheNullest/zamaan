import 'dart:typed_data';

/// Public recovery outcomes. Boundary exceptions and private values never accompany these codes.
enum RecoveryStatus {
  /// The requested review or preparation succeeded.
  ready,

  /// The published encrypted bytes were read back and matched.
  exported,

  /// The operation ended before replacement or file publication.
  cancelled,

  /// The installation has no profile to export.
  noProfiles,

  /// Any profile has a running session or an open segment.
  runningTimer,

  /// The envelope, content, or candidate violates v1.
  invalidBackup,

  /// The framing, suite, or logical version is unsupported.
  incompatibleBackup,

  /// The password could not authenticate the bytes.
  authenticationFailed,

  /// The candidate exceeds a provisional implementation limit.
  limitExceeded,

  /// The selection could not be read.
  fileReadFailed,

  /// Publication failed before an output could be verified.
  fileWriteFailed,

  /// A provider may have retained a partial newly created document.
  exportPartial,

  /// The output exists but its contents could not be verified.
  exportUnverified,

  /// The confirmed installation scope or lifetime changed.
  destinationChanged,

  /// An operation already owns maintenance or the recovery worker.
  storageBusy,

  /// Local storage could not be opened or read safely.
  storageUnavailable,

  /// Outgoing native cancellation remains uncertain.
  reminderCleanupBlocked,

  /// Replacement failed and the original committed data was verified.
  rolledBack,

  /// The commit or workspace reload has no safe acknowledgement.
  outcomeUnknown,

  /// Replacement and the selected owner's reminder pass completed.
  restored,

  /// Replacement committed and reminder delivery needs independent attention.
  restoredReminderPending,

  /// The native runtime or installation ownership is unavailable.
  unsupportedRuntime,
}

/// A status and its optional immutable success value.
typedef RecoveryResult<T> = ({RecoveryStatus status, T? value});

/// Cooperative cancellation for preparation and pre-commit operations.
/// Once replacement enters its transaction the coordinator resolves its outcome.
final class RecoveryCancellation {
  /// Initially permits the operation to continue.
  RecoveryCancellation();

  /// Monotonic cancellation state for this operation.
  bool _requested = false;

  /// Operation-owned callbacks that release native picker and I/O requests.
  final _listeners = <void Function()>{};

  /// Whether the operation should stop at the next safe checkpoint.
  bool get requested => _requested;

  /// Requests cancellation without interrupting an active transaction.
  void cancel() {
    if (_requested) return;
    _requested = true;
    for (final notify in _listeners.toList()) {
      notify();
    }
    _listeners.clear();
  }

  /// Attaches one native cancellation handler. Returns its disposal callback.
  void Function() onCancel(void Function() notify) {
    if (_requested) {
      notify();
    } else {
      _listeners.add(notify);
    }
    return () => _listeners.remove(notify);
  }
}

/// A selected document. Each call opens a fresh scoped read.
/// The engine calls [openRead] once when preparing a candidate.
abstract interface class RecoveryInput {
  /// Reads bounded chunks until EOF. Cancellation closes the active read.
  Stream<List<int>> openRead(RecoveryCancellation cancellation);
}

/// Scoped input picker was dismissed before reading any document.
final class RecoveryInputCancelled implements Exception {
  /// Signals cancellation without exposing a provider value.
  const RecoveryInputCancelled();
}

/// Selected input exceeded the native adapter's read budget.
final class RecoveryInputTooLarge implements Exception {
  /// Reports a size rejection without exposing the selected path.
  const RecoveryInputTooLarge();
}

/// A destination specifically selected for a new encrypted archive.
abstract interface class RecoveryOutput {
  /// Publishes [encrypted] after verifying exact saved bytes where supported.
  /// Cancellation must preserve previously existing user files.
  Future<RecoveryStatus> publish(
    Uint8List encrypted,
    RecoveryCancellation cancellation,
  );
}

/// Provisional implementation budgets pending representative device measurements.
abstract final class RecoveryLimits {
  /// Maximum authenticated JSON payload size.
  static const payloadBytes = 8 * 1024 * 1024;

  /// Framing occupies 38 bytes and AES-GCM contributes a 16-byte tag.
  static const archiveBytes = payloadBytes + 54;

  /// Maximum total rows across portable sections.
  static const rows = 50000;

  /// Maximum UTF-8 bytes in an individual text scalar.
  static const textBytes = 65536;

  /// Maximum UTF-8 bytes accepted as a password.
  static const passwordBytes = 1024;

  /// Neutral suggested name for a new archive.
  static const defaultFilename = 'zamaan-backup.zamaan';
}
