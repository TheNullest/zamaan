import '../entities/time_organization_attribution.dart';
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

/// Totals for closed segments of one exact work target or standalone activity.
typedef ReportAssociation = ({
  WorkTarget? target,
  String label,
  int count,
  TimeCoverage coverage,
});

/// Historical rollup using the latest effective segment label.
typedef ReportOrganization = ({
  bool standalone,
  TimeOrganizationAttribution? organization,
  BigInt micros,
});

/// Committed totals, with optional historical and local civil-day detail.
typedef TimeReport = ({
  int closedCount,
  int openCount,
  int correctedCount,
  TimeCoverage coverage,
  BigInt timerMicros,
  BigInt manualMicros,
  List<ReportAssociation> groups,
  List<ReportOrganization> organizations,
  Map<DateTime, BigInt> daily,
});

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

  /// Observes full-filter accounting and optional detail for up to 31 local
  /// civil days without transferring audit entries.
  Stream<TimeReport> watchTimeReport(
    TimeHistoryScope scope, {
    bool organization = false,
    List<DateTime> days = const [],
  });

  /// Lists exact associations with retained time, independent of period/page.
  /// [includeEffort] includes work with an estimate or a dated allocation.
  Future<List<TimeHistoryAssociation>> historyAssociations({
    bool includeEffort = false,
  });
}
