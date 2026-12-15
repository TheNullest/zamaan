// Pure contract for time tracking operations. Implementations own storage/integrity; legacy
// contracts may remain unregistered.
//
import 'package:zamaan/core/utils/typedef.dart';

import '../entities/work_target.dart';
import '../entities/time_session.dart';

/// Contract for time tracking storage/queries. Implementations enforce ownership without
/// leaking database rows.
abstract interface class TimeTrackingRepository {
  /// Starts an associated timer; competing running sessions fail. Manual entries do not
  /// occupy the active timer slot.
  ///
  /// [sessionId]: Stable time-session identity grouping pause/resume segments.
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  /// [occurrenceId]: Optional occurrence identity validated against the same owner/target.
  EResultFuture<TimeSession> start({
    required String sessionId,
    required WorkTarget target,
    String? occurrenceId,
  });

  /// Atomically closes the segment and pauses the timer; stopped sessions are rejected.
  ///
  /// [sessionId]: Stable time-session identity grouping pause/resume segments.
  EResultFuture<void> pause(String sessionId);

  /// Resumes a paused session with an open segment; uniqueness prevents competing running
  /// timers. Its new original start must be at or after every prior original
  /// segment end; a reversed clock or inconsistent paused history fails without
  /// changing either session.
  ///
  /// [sessionId]: Stable time-session identity grouping pause/resume segments.
  /// When [switchingFromSessionId] identifies the observed running timer,
  /// pauses it and resumes this session at one atomic boundary. Omitting it
  /// never silently replaces another active timer.
  EResultFuture<void> resume(
    String sessionId, {
    String? switchingFromSessionId,
  });

  /// Atomically closes a running segment and stops its session; already-stopped sessions
  /// add no time.
  ///
  /// [sessionId]: Stable time-session identity grouping pause/resume segments.
  EResultFuture<void> stop(String sessionId);

  /// Atomically pauses the explicitly identified timer and starts the requested target at
  /// the same clock boundary. Failure preserves the original active timer.
  ///
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  /// [occurrenceId]: Optional occurrence identity validated against the same owner/target.
  EResultFuture<TimeSession> switchTo({
    required String currentSessionId,
    required String newSessionId,
    required WorkTarget target,
    String? occurrenceId,
  });

  /// Observes the sole running session or null; paused/manual sessions are not active
  /// timers.
  Stream<TimeSession?> watchActive();

  /// Observes all owned running/paused timers with saved elapsed time and open
  /// boundaries. Stopped/manual sessions remain available through time history.
  Stream<List<TimerSnapshot>> watchTimers();

  /// Reads a complete current snapshot after an awaited command, without
  /// depending on asynchronous stream delivery to unlock the next UI command.
  EResultFuture<List<TimerSnapshot>> timers();

  /// Reads retained owner-scoped history using the segment/progress representation in the
  /// return type.
  ///
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  EResultFuture<List<TimeSegment>> history(WorkTarget target);

  /// Omitting target lists all local history, including standalone manual entries.
  ///
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  Stream<List<TimeHistoryEntry>> watchHistory({WorkTarget? target});

  /// Sums closed effective target/scope intervals arithmetically. This is not a finalized
  /// profile-wide overlap-reporting policy.
  ///
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  /// [occurrenceId]: Optional occurrence identity validated against the same owner/target.
  EResultFuture<Duration> recordedDuration(
    WorkTarget target, {
    String? occurrenceId,
  });

  /// Atomically creates a stopped manual session/positive interval. Null target is
  /// standalone and cannot reference an occurrence. Overlaps remain and are returned as
  /// warnings.
  ///
  /// [sessionId]: Stable time-session identity grouping pause/resume segments.
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  /// [from]: Inclusive start instant/boundary.
  /// [until]: Exclusive end instant/boundary.
  /// [occurrenceId]: Optional occurrence identity validated against the same owner/target.
  EResultFuture<ManualTimeResult> recordManual({
    required String sessionId,
    WorkTarget? target,
    required DateTime from,
    required DateTime until,
    String? occurrenceId,
  });

  /// Appends a reasoned correction without replacing the original segment. Requires a
  /// stopped owned session; expectedRevision rejects stale editors. Returns
  /// retained-overlap warnings.
  ///
  /// [from]: Inclusive start instant/boundary.
  /// [until]: Exclusive end instant/boundary.
  /// [reason]: User explanation retained with the correction audit.
  /// [expectedRevision]: Observed revision; a stale value rejects the correction.
  EResultFuture<ManualTimeResult> correct({
    required String segmentId,
    required DateTime from,
    required DateTime until,
    required String reason,
    int? expectedRevision,
  });
}
