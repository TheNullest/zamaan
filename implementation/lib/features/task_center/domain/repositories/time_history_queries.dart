import '../entities/time_accounting.dart';
import '../entities/time_session.dart';
import '../entities/work_target.dart';

/// Exact association and effective civil-period boundaries for a history read.
typedef TimeHistoryScope = ({
  WorkTarget? target,
  bool standalone,
  String? occurrenceId,
  TimeAccountingWindow window,
  DateTime now,
});

/// Owner-scoped summary and one page of records with complete audit details.
typedef TimeHistoryPage = ({
  List<TimeHistoryEntry> entries,
  int page,
  int pageSize,
  int count,
  int closedCount,
  BigInt recordedMicros,
});

/// An exact saved association and its current display name.
typedef TimeHistoryAssociation = ({WorkTarget target, String label});

/// Read models for interactive History and Reports.
abstract interface class TimeHistoryQueries {
  /// Current owner used by retained views to fence subsequent reads.
  String get historyOwner;

  /// Profile-selection changes, used to revoke retained views.
  Stream<String> get historyOwners;

  /// Observes a fixed-size page and exact totals from one committed snapshot.
  /// If the requested [page] disappears, returns the last available page.
  Stream<TimeHistoryPage> watchHistoryPage(TimeHistoryScope scope, int page);

  /// Returns every matching effective interval with only the latest time and
  /// organization revisions. Use [watchHistoryPage] to review complete audits.
  Stream<List<TimeHistoryEntry>> watchReportHistory(TimeHistoryScope scope);

  /// Lists exact associations with retained time, independent of period/page.
  Future<List<TimeHistoryAssociation>> historyAssociations();
}
