import 'package:zamaan/features/task_center/domain/entities/time_accounting.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/presentation/history/history_filters.dart';

/// One exact task/subtask association (or standalone bucket) in the selected
/// history window. Only closed effective records contribute to its duration.
final class ReportTargetSummary {
  /// Retains original closed rows and their exact period-clipped coverage.
  ReportTargetSummary(
    List<TimeHistoryEntry> rows, {
    TimeAccountingWindow window = const TimeAccountingWindow(),
  }) : records = List.unmodifiable(rows),
       coverage = TimeCoverage.fromEntries(rows, window: window);

  /// Arithmetic and union coverage for this exact association alone.
  final TimeCoverage coverage;

  /// Nonempty closed rows in effective-start order, newest first.
  final List<TimeHistoryEntry> records;

  /// Exact identity, including kind; null is the standalone bucket.
  WorkTarget? get target => records.first.target;

  /// Label from the newest effective record for this identity.
  String get label => records.first.targetLabel;

  /// Period-clipped arithmetic duration; groups are additive only for this sum.
  String get duration => formatAccountingDuration(coverage.recordedMicros);

  /// Union within this exact association, not additive across associations.
  String get uniqueDuration => formatAccountingDuration(coverage.uniqueMicros);

  /// Repeated coverage within this association.
  String get duplicatedDuration =>
      formatAccountingDuration(coverage.duplicatedMicros);
}

/// Read-only projection of owner-scoped effective closed intervals. TA-P11–17
/// govern the period totals; no aggregate modifies timer or goal authority.
final class ReportSummary {
  /// Computes the selected civil-window intersection and union coverage.
  /// Exact target grouping cannot merge equally named tasks/subtasks.
  factory ReportSummary.fromHistory(
    List<TimeHistoryEntry> history,
    HistoryFilter filter,
    DateTime now,
  ) {
    final rows = filter.apply(history, now);
    final window = filter.window(now);
    final closed = <TimeHistoryEntry>[];
    final timer = <TimeHistoryEntry>[];
    final manual = <TimeHistoryEntry>[];
    final groups = <WorkTarget?, List<TimeHistoryEntry>>{};
    var open = 0;
    var corrected = 0;
    for (final row in rows) {
      if (row.endsAt == null) {
        open++;
        continue;
      }
      closed.add(row);
      if (row.corrections.isNotEmpty) corrected++;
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
      correctedCount: corrected,
      closed: List.unmodifiable(closed),
      coverage: TimeCoverage.fromEntries(closed, window: window),
      timerMicros: TimeCoverage.recordedOnly(timer, window: window),
      manualMicros: TimeCoverage.recordedOnly(manual, window: window),
      groups: List.unmodifiable(
        groups.values.map((rows) => ReportTargetSummary(rows, window: window)),
      ),
    );
  }

  /// Constructs the immutable projection after grouping the selected rows.
  const ReportSummary._({
    required this.closedCount,
    required this.openCount,
    required this.correctedCount,
    required this.closed,
    required this.coverage,
    required this.timerMicros,
    required this.manualMicros,
    required this.groups,
  });

  /// Number of closed effective segments, not the number of sessions/tasks.
  final int closedCount;

  /// Open segments whose elapsed time is excluded from all saved sums.
  final int openCount;

  /// Closed records whose effective interval comes from an appended correction.
  final int correctedCount;

  /// Closed records, retained for drill-down before presentation rounding.
  final List<TimeHistoryEntry> closed;

  /// Exact aggregate before any display rounding or association grouping.
  final TimeCoverage coverage;

  /// Arithmetic recorded duration clipped to the selected civil period.
  String get duration => formatAccountingDuration(coverage.recordedMicros);

  /// Unique coverage across all selected associations, not a sum of groups.
  String get uniqueDuration => formatAccountingDuration(coverage.uniqueMicros);

  /// Arithmetic recorded duration less unique coverage, before rounding.
  String get duplicatedDuration =>
      formatAccountingDuration(coverage.duplicatedMicros);

  /// Exact timer-origin arithmetic duration within the selected period.
  final BigInt timerMicros;

  /// Exact manual-origin arithmetic duration within the selected period.
  final BigInt manualMicros;

  /// Timer-origin time formatted after clipping and summation.
  String get timerDuration => formatAccountingDuration(timerMicros);

  /// Manual-origin time formatted after clipping and summation.
  String get manualDuration => formatAccountingDuration(manualMicros);

  /// Computes one day's arithmetic total using the canonical clip operation.
  /// [day] is a local date and the next midnight can be 23 or 25 hours away.
  BigInt recordedOn(DateTime day) => TimeCoverage.recordedOnly(
    closed,
    window: TimeAccountingWindow(
      start: DateTime(day.year, day.month, day.day).toUtc(),
      end: DateTime(day.year, day.month, day.day + 1).toUtc(),
    ),
  );

  /// Exact association buckets ordered by their latest effective start.
  final List<ReportTargetSummary> groups;
}
