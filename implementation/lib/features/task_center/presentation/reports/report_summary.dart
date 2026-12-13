import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/presentation/history/history_filters.dart';

/// One exact task/subtask association (or standalone bucket) in the selected
/// history window. Only closed effective records contribute to its duration.
final class ReportTargetSummary {
  /// Retains the latest observed label and an immutable set of closed rows.
  ReportTargetSummary(List<TimeHistoryEntry> rows)
    : records = List.unmodifiable(rows);

  /// Nonempty closed rows in effective-start order, newest first.
  final List<TimeHistoryEntry> records;

  /// Exact identity, including kind; null is the standalone bucket.
  WorkTarget? get target => records.first.target;

  /// Label from the newest effective record for this identity.
  String get label => records.first.targetLabel;

  /// Arithmetic saved-record duration, with overlaps counted separately.
  String get duration => historyClosedDuration(records);
}

/// Read-only projection of already observed owner-scoped time history. This
/// is basic FR-HIST-01 reporting, not a profile-wide unique-time policy.
final class ReportSummary {
  /// Computes the same effective-start window as History; grouping cannot
  /// merge equally named tasks/subtasks or double count a parent association.
  factory ReportSummary.fromHistory(
    List<TimeHistoryEntry> history,
    HistoryFilter filter,
    DateTime now,
  ) {
    final rows = filter.apply(history, now);
    final closed = <TimeHistoryEntry>[];
    final timer = <TimeHistoryEntry>[];
    final manual = <TimeHistoryEntry>[];
    final groups = <WorkTarget?, List<TimeHistoryEntry>>{};
    var open = 0;
    for (final row in rows) {
      if (row.duration == null) {
        open++;
        continue;
      }
      closed.add(row);
      // Sources are mutually exclusive. Paused/running sessions may already
      // have closed segments, which are saved records even before stop.
      switch (row.source) {
        case TimeRecordSource.timer:
          timer.add(row);
        case TimeRecordSource.manual:
          manual.add(row);
      }
      (groups[row.target] ??= []).add(row);
    }
    return ReportSummary._(
      closedCount: closed.length,
      openCount: open,
      duration: historyClosedDuration(closed),
      timerDuration: historyClosedDuration(timer),
      manualDuration: historyClosedDuration(manual),
      groups: List.unmodifiable(groups.values.map(ReportTargetSummary.new)),
    );
  }

  /// Constructs the immutable projection after grouping the selected rows.
  const ReportSummary._({
    required this.closedCount,
    required this.openCount,
    required this.duration,
    required this.timerDuration,
    required this.manualDuration,
    required this.groups,
  });

  /// Number of closed effective segments, not the number of sessions/tasks.
  final int closedCount;

  /// Open segments whose elapsed time is excluded from all saved sums.
  final int openCount;

  /// Sum of full closed durations; cross-midnight intervals are not clipped.
  final String duration;

  /// Closed timer-origin durations within the same effective-start window.
  final String timerDuration;

  /// Closed manual-origin durations within the same effective-start window.
  final String manualDuration;

  /// Exact association buckets ordered by their latest effective start.
  final List<ReportTargetSummary> groups;
}
