import 'package:zamaan/core/utils/typedef.dart';

import '../entities/work_target.dart';
import '../entities/time_session.dart';

abstract interface class TimeTrackingRepository {
  EResultFuture<TimeSession> start({
    required String sessionId,
    required WorkTarget target,
    String? occurrenceId,
  });
  EResultFuture<void> pause(String sessionId);
  EResultFuture<void> resume(String sessionId);
  EResultFuture<void> stop(String sessionId);
  EResultFuture<TimeSession> switchTo({
    required String currentSessionId,
    required String newSessionId,
    required WorkTarget target,
    String? occurrenceId,
  });
  Stream<TimeSession?> watchActive();
  EResultFuture<List<TimeSegment>> history(WorkTarget target);

  /// Omitting target lists all local history, including standalone manual entries.
  Stream<List<TimeHistoryEntry>> watchHistory({WorkTarget? target});
  EResultFuture<Duration> recordedDuration(
    WorkTarget target, {
    String? occurrenceId,
  });
  EResultFuture<ManualTimeResult> recordManual({
    required String sessionId,
    WorkTarget? target,
    required DateTime from,
    required DateTime until,
    String? occurrenceId,
  });
  EResultFuture<ManualTimeResult> correct({
    required String segmentId,
    required DateTime from,
    required DateTime until,
    required String reason,
    int? expectedRevision,
  });
}
