import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';
import 'package:zamaan/features/task_center/presentation/history/history_filters.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:zamaan/shared/presentation/preferences/regional_preferences.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';

import '../report_summary.dart';
import '../../../domain/repositories/time_history_queries.dart';
import '../../history/historical_organization_audit.dart';
import '../../tasks/views/work_effort_panel.dart';
import '../../../domain/repositories/task/work_insights_repository.dart';

/// Period-clipped read-only saved-time reports, bound to the workspace that opened
/// this branch. Existing History and Goals routes remain the editing authority.
class ReportsView extends StatefulWidget {
  /// Injects the owner-scoped history query and identity from composition.
  /// [clock] is optional for deterministic presentation tests.
  const ReportsView({
    required this.repository,
    required this.identity,
    this.clock,
    this.insights,
    super.key,
  });

  /// Optional lifetime effort comparison for a selected exact work target.
  final WorkInsightsRepository? insights;

  /// Source of committed original/corrected history; never used for writes here.
  final TimeTrackingRepository repository;

  /// Captures the owner and detects profile revocation while this tab is retained.
  final CurrentUserProvider identity;

  /// Local civil-day reference for presentation-only date filters.
  final DateTime Function()? clock;

  /// Retains filter state and a single observation across adaptive layout changes.
  @override
  State<ReportsView> createState() => _ReportsViewState();
}

/// A report projection and optional raw rows for legacy filter choices.
typedef _ReportObservation = ({
  ReportSummary? summary,
  List<TimeHistoryEntry> entries,
});

/// Owns the observed query lifecycle, not persisted time or progress values.
class _ReportsViewState extends State<ReportsView> {
  /// The originating local profile. A revoked view never rebinds automatically.
  late final String _owner;

  /// Subscription to identity changes, cancelled on disposal.
  late final StreamSubscription<Object?> _profiles;

  /// Stable query instance for the committed filter.
  late Stream<_ReportObservation> _history;

  /// Identifies a replacement query so StreamBuilder cannot retain old rows.
  int _generation = 0;

  /// Terminal guard against rendering an old owner's history.
  final _revoked = ValueNotifier(false);

  /// View-local date restriction. All choices use History's civil-date rules.
  HistoryPeriod _period = HistoryPeriod.lastSeven;

  /// Last confirmed inclusive custom civil-date range, retained across presets.
  DateTimeRange? _range;

  /// Exact association selected from this profile's committed history.
  WorkTarget? _target;

  /// Whether to include only activity with no task or subtask association.
  bool _standalone = false;

  /// Daily detail is calculated only when requested and for bounded periods.
  bool _showDays = false;

  /// Groups potentially large global history only after explicit disclosure.
  bool _showOrganization = false;

  /// Refreshes civil periods when the day changes or the view resumes.
  late final CivilDayRefresh _civilRefresh;

  /// View-local display calendar; it never changes the filter's civil dates.
  bool _jalali = false;

  /// Last observed profile calendar default; a local override survives
  /// language and calendar-page changes.
  (String?, ScheduleCalendar)? _regionalDefault;

  /// Changes only date labels on a new committed calendar choice. The report
  /// interval, observed query and arithmetic totals remain unchanged.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final regional = RegionalPreferenceScope.watch(context);
    if (regional == null ||
        !regional.available ||
        regional.busy ||
        regional.owner != _owner) {
      return;
    }
    final next = (regional.owner, regional.calendar);
    if (next == _regionalDefault) return;
    _regionalDefault = next;
    _jalali = regional.calendar == ScheduleCalendar.jalali;
  }

  /// Captures identity before binding to the repository. Even a rapid away/back
  /// identity change invalidates this branch's observed data.
  @override
  void initState() {
    super.initState();
    _owner = widget.identity.userId;
    _revoked.value = _owner.isEmpty;
    _history = _observeHistory();
    _civilRefresh = CivilDayRefresh(
      clock: () => widget.clock?.call() ?? DateTime.now(),
      onChange: () {
        if (mounted && _current) _setFilter(() {});
      },
    );
    _profiles = widget.identity.userChanges.listen(
      (user) {
        if (user?.id != _owner) {
          _revoke();
        }
      },
      onError: (Object _) => _revoke(),
      onDone: _revoke,
    );
  }

  /// Rejects replacement dependencies on a retained State. A fresh workspace
  /// must construct a fresh report view rather than reveal stale query rows.
  @override
  void didUpdateWidget(covariant ReportsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.repository, oldWidget.repository) ||
        !identical(widget.identity, oldWidget.identity)) {
      _revoked.value = true;
    }
  }

  /// Verifies the captured owner both on stream notifications and on rebuilds.
  bool get _current => !_revoked.value && widget.identity.userId == _owner;

  /// Uses the optimized report projection when offered by the repository.
  TimeHistoryQueries? get _queries => widget.repository is TimeHistoryQueries
      ? widget.repository as TimeHistoryQueries
      : null;

  /// Active period and exact association shared between the query and display.
  HistoryFilter get _filter => HistoryFilter(
    period: _period,
    range: _range,
    target: _target,
    standaloneOnly: _standalone,
    jalali: _jalali,
  );

  /// Converts synchronous query initialization errors into observable failures.
  Stream<_ReportObservation> _observeHistory() {
    if (!_current) {
      return const Stream<_ReportObservation>.empty();
    }
    try {
      final now = (widget.clock?.call() ?? DateTime.now()).toLocal();
      final filter = _filter;
      final query = _queries;
      return query == null
          ? widget.repository.watchHistory().map(
              (entries) => (summary: null, entries: entries),
            )
          : query
                .watchTimeReport(
                  filter.scope(now),
                  organization: true,
                  days: _dailyDates(filter, now),
                )
                .map(
                  (totals) => (
                    summary: ReportSummary.fromTotals(totals),
                    entries: const <TimeHistoryEntry>[],
                  ),
                );
    } on Object catch (error, stack) {
      return Stream<_ReportObservation>.error(error, stack);
    }
  }

  /// Clears the rendered stream by removing its builder on the next frame.
  void _revoke() {
    if (mounted && !_revoked.value) {
      setState(() => _revoked.value = true);
    }
  }

  /// Applies a confirmed SQL filter and discards rows from the prior query.
  void _setFilter(VoidCallback update) => setState(() {
    update();
    if (_queries != null) {
      _generation++;
      _history = _observeHistory();
    }
  });

  /// Retries without carrying an earlier query's data into loading/error UI.
  void _retry() {
    if (!_current) {
      return;
    }
    setState(() {
      _generation++;
      _history = _observeHistory();
    });
  }

  /// Cancels civil-day and identity observers; StreamBuilder owns history.
  @override
  void dispose() {
    _civilRefresh.dispose();
    _revoked.dispose();
    unawaited(_profiles.cancel());
    super.dispose();
  }

  /// Keeps the report bounded on desktop, with one scrollable content viewport.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: MainTabAppBar(title: historyText(context, 'Reports', 'گزارش‌ها')),
    body: SafeArea(
      top: false,
      child: !_current
          ? Center(
              child: Text(
                historyText(
                  context,
                  'Workspace unavailable.',
                  'فضای کاری در دسترس نیست.',
                ),
              ),
            )
          : StreamBuilder<_ReportObservation>(
              key: ValueKey(_generation),
              stream: _history,
              builder: (context, snapshot) {
                // The indexed router may retain the branch during profile
                // transitions; never display old-owner data on any rebuild.
                if (!_current) {
                  return Center(
                    child: Text(
                      historyText(
                        context,
                        'Workspace unavailable.',
                        'فضای کاری در دسترس نیست.',
                      ),
                    ),
                  );
                }
                if (snapshot.hasError ||
                    snapshot.connectionState == ConnectionState.done) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            historyText(
                              context,
                              'Unable to load reports.',
                              'بارگذاری گزارش‌ها ممکن نیست.',
                            ),
                          ),
                          TextButton(
                            onPressed: _retry,
                            child: Text(
                              historyText(context, 'Retry', 'تلاش دوباره'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData ||
                    snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final now = (widget.clock?.call() ?? DateTime.now()).toLocal();
                final filter = _filter;
                final value = snapshot.data!;
                return _workspace(
                  context,
                  value.summary ??
                      ReportSummary.fromHistory(value.entries, filter, now),
                  value.entries,
                  filter,
                  now,
                );
              },
            ),
    ),
  );

  /// Shows the exact civil window, coverage metrics, source sums and
  /// lazy target rows. The presentation never derives a goal attainment rate.
  Widget _workspace(
    BuildContext context,
    ReportSummary report,
    List<TimeHistoryEntry> entries,
    HistoryFilter filter,
    DateTime now,
  ) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1220),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final inset = bounds.maxWidth < 600 ? 12.0 : 24.0;
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final split = bounds.maxWidth >= 820 * scale.clamp(1.0, 1.5);
          final summary = _summary(context, report, filter, now);
          final sources = _sources(context, report);
          // Distinguish duplicate display names with the stable identity only
          // when needed. Group membership never depends on translated labels.
          final labels = <String, int>{};
          for (final group in report.groups) {
            final label = _targetLabel(context, group);
            labels[label] = (labels[label] ?? 0) + 1;
          }
          return CustomScrollView(
            key: const PageStorageKey('reports-scroll'),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(inset, 8, inset, 16),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        historyText(context, 'Recorded time', 'زمان ثبت‌شده'),
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      _filters(context, now, entries, filter),
                      if (_target case final target?
                          when widget.insights != null)
                        if (filter.inclusiveDates(now) case final dates?)
                          _PeriodEffort(
                            key: ValueKey((target, dates.start, dates.end)),
                            repository: widget.insights!,
                            target: target,
                            owner: _owner,
                            dates: dates,
                            actual: report.coverage.recordedMicros,
                          ),
                      if (_target case final target?
                          when widget.insights != null)
                        WorkEffortPanel(
                          key: ValueKey(('report-effort', target)),
                          repository: widget.insights!,
                          owner: _owner,
                          target: target,
                          editable: false,
                        ),
                      if (report.closedCount > 0 && widget.insights != null)
                        _historicalOrganization(context, report, filter, now),
                      const SizedBox(height: 16),
                      if (split)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: summary),
                            const SizedBox(width: 16),
                            Expanded(child: sources),
                          ],
                        )
                      else ...[
                        summary,
                        const SizedBox(height: 12),
                        sources,
                      ],
                      const SizedBox(height: 12),
                      _dailyDetail(context, report, filter, now),
                      const SizedBox(height: 20),
                      Text(
                        historyText(
                          context,
                          'By association',
                          'بر اساس ارتباط',
                        ),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        historyText(
                          context,
                          'Recorded sums by association are additive. Unique coverage by association may overlap other associations.',
                          'جمع زمان ثبت‌شدهٔ ارتباط‌ها قابل جمع است. پوشش یکتای هر ارتباط ممکن است با ارتباط‌های دیگر هم‌پوشانی داشته باشد.',
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (report.groups.isEmpty)
                        EditorSection(
                          child: Text(
                            historyText(
                              context,
                              'No closed records in this period.',
                              'رکورد بسته‌ای در این بازه وجود ندارد.',
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(inset, 0, inset, 88),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final group = report.groups[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _targetCard(
                        context,
                        group,
                        labels[_targetLabel(context, group)]! > 1,
                        filter,
                        now,
                      ),
                    );
                  }, childCount: report.groups.length),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );

  /// Offers bounded presets, all dates and a cancellable custom civil range.
  /// Full filters include exact association and explicit calendar month presets.
  Widget _filters(
    BuildContext context,
    DateTime now,
    List<TimeHistoryEntry> entries,
    HistoryFilter filter,
  ) => EditorSection(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final period in const [
              HistoryPeriod.today,
              HistoryPeriod.lastSeven,
              HistoryPeriod.lastThirty,
              HistoryPeriod.all,
              HistoryPeriod.custom,
            ])
              ChoiceChip(
                key: ValueKey('reports-period-${period.name}'),
                label: Text(historyPeriodLabel(context, period)),
                selected: _period == period,
                onSelected: (_) {
                  if (period == HistoryPeriod.custom) {
                    unawaited(_chooseRange(context));
                  } else {
                    _setFilter(() => _period = period);
                  }
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilterChip(
              key: const ValueKey('reports-jalali'),
              label: Text(historyText(context, 'Jalali dates', 'تاریخ جلالی')),
              selected: _jalali,
              onSelected: (value) => setState(() => _jalali = value),
            ),
            Text(_windowLabel(context, filter, now)),
            TextButton.icon(
              key: const ValueKey('reports-more-filters'),
              onPressed: () => _moreFilters(context, entries, filter),
              icon: const Icon(Icons.filter_list),
              label: Text(
                historyText(context, 'Filters and months', 'فیلترها و ماه‌ها'),
              ),
            ),
            if (_target != null || _standalone)
              Text(
                historyText(
                  context,
                  'Association filter applied',
                  'فیلتر ارتباط اعمال شده است',
                ),
              ),
          ],
        ),
      ],
    ),
  );

  /// Selects a custom civil range, leaving the previous period on cancellation.
  Future<void> _chooseRange(BuildContext context) async {
    final range = await showHistoryRange(
      context,
      current: _range,
      jalali: _jalali,
    );
    if (!mounted || !_current || range == null) return;
    _setFilter(() {
      _range = range;
      _period = HistoryPeriod.custom;
    });
  }

  /// Uses the same association and civil-period editor as history.
  Future<void> _moreFilters(
    BuildContext context,
    List<TimeHistoryEntry> entries,
    HistoryFilter filter,
  ) async {
    List<TimeHistoryAssociation>? associations;
    try {
      associations = await _queries?.historyAssociations(includeEffort: true);
    } on Object {
      if (context.mounted && _current) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              historyText(
                context,
                'Unable to load associations.',
                'بارگذاری ارتباط‌ها ممکن نیست.',
              ),
            ),
          ),
        );
      }
      return;
    }
    if (!context.mounted || !_current) return;
    final result = await showHistoryFilters(
      context: context,
      associations: associations,
      current: filter,
      entries: entries,
      scoped: false,
      revoked: _revoked,
    );
    if (!mounted || !_current || result == null) return;
    _setFilter(() {
      _period = result.period;
      _range = result.range;
      _target = result.target;
      _standalone = result.standaloneOnly;
      _jalali = result.jalali;
    });
  }

  /// Shows the period-clipped arithmetic total by captured organization.
  /// Groups use stable IDs and retain the newest recorded label per group.
  Widget _historicalOrganization(
    BuildContext context,
    ReportSummary report,
    HistoryFilter filter,
    DateTime now,
  ) {
    final totals = _showOrganization
        ? report.organizations(filter.window(now))
        : const <ReportOrganization>[];
    final max = totals.firstOrNull?.micros ?? BigInt.zero;
    return ExpansionTile(
      key: const PageStorageKey('report-historical-organization'),
      initiallyExpanded: _showOrganization,
      onExpansionChanged: (value) => setState(() => _showOrganization = value),
      title: Text(
        historyText(context, 'Historical organization', 'سازمان‌دهی تاریخی'),
      ),
      children: [
        for (final row in totals)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 5, 16, 9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  row.standalone
                      ? historyText(context, 'Standalone', 'مستقل')
                      : historicalOrganizationLabel(context, row.organization),
                ),
                Text(
                  _reportDigits(context, formatAccountingDuration(row.micros)),
                ),
                const SizedBox(height: 4),
                _distributionBar(context, row.micros, max),
              ],
            ),
          ),
      ],
    );
  }

  /// Describes exactly the inclusive local dates selected for accounting.
  String _windowLabel(
    BuildContext context,
    HistoryFilter filter,
    DateTime now,
  ) {
    final dates = filter.inclusiveDates(now);
    if (dates == null) {
      return filter.availableAt(now)
          ? historyText(context, 'All dates', 'همهٔ تاریخ‌ها')
          : historyText(
              context,
              'Jalali month unavailable for this date.',
              'ماه جلالی برای این تاریخ در دسترس نیست.',
            );
    }
    final first = historyDateLabel(context, dates.start, filter.jalali);
    final last = historyDateLabel(context, dates.end, filter.jalali);
    return dates.start == dates.end ? first : '$first — $last';
  }

  /// Displays the exact period totals and the unique share of recorded time.
  /// Open segments do not contribute to either metric.
  Widget _summary(
    BuildContext context,
    ReportSummary report,
    HistoryFilter filter,
    DateTime now,
  ) => EditorSection(
    title: historyText(
      context,
      'Recorded duration in period',
      'مدت ثبت‌شده در بازه',
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _reportDigits(context, report.duration),
          key: const ValueKey('reports-duration'),
          textDirection: TextDirection.ltr,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        _sourceLine(
          context,
          Icons.schedule,
          historyText(context, 'Unique time coverage', 'پوشش زمانی یکتا'),
          report.uniqueDuration,
          'reports-unique-duration',
        ),
        if (report.coverage.recordedMicros > BigInt.zero &&
            report.coverage.duplicatedMicros > BigInt.zero)
          _distributionBar(
            context,
            report.coverage.uniqueMicros,
            report.coverage.recordedMicros,
          ),
        const SizedBox(height: 8),
        _sourceLine(
          context,
          Icons.layers_outlined,
          historyText(context, 'Duplicated duration', 'مدت تکراری'),
          report.duplicatedDuration,
          'reports-duplicated-duration',
        ),
        const SizedBox(height: 12),
        Text(
          '${historyText(context, 'Closed records', 'رکوردهای بسته')}: ${MaterialLocalizations.of(context).formatDecimal(report.closedCount)}',
          key: const ValueKey('reports-closed-count'),
        ),
        Text(
          '${historyText(context, 'Open records excluded', 'رکوردهای بازِ محاسبه‌نشده')}: ${MaterialLocalizations.of(context).formatDecimal(report.openCount)}',
          key: const ValueKey('reports-open-count'),
        ),
        if (report.correctedCount > 0)
          Text(
            '${historyText(context, 'Corrected records', 'رکوردهای اصلاح‌شده')}: ${MaterialLocalizations.of(context).formatDecimal(report.correctedCount)}',
            key: const ValueKey('reports-corrected-count'),
          ),
        const SizedBox(height: 12),
        Text(
          historyText(
            context,
            'Recorded counts every closed interval in the period. Unique counts covered time once; duplicated is the difference before rounding. Each value is rounded down to seconds. Open time and goal progress are separate.',
            'مدت ثبت‌شده همهٔ بازه‌های بسته در دوره را جمع می‌کند. پوشش یکتا هر زمان را یک‌بار می‌شمارد؛ مدت تکراری اختلاف پیش از گرد کردن است. هر مقدار به ثانیهٔ کامل پایین گرد می‌شود. زمان باز و پیشرفت هدف جدا هستند.',
          ),
        ),
        TextButton.icon(
          onPressed: filter.availableAt(now)
              ? () => _openHistory(context, filter, now)
              : null,
          icon: const Icon(Icons.history),
          label: Text(
            historyText(context, 'Open time history', 'باز کردن تاریخچهٔ زمان'),
          ),
        ),
      ],
    ),
  );

  /// Source categories are exclusive; no new scoring or analytics policy.
  Widget _sources(BuildContext context, ReportSummary report) => EditorSection(
    title: historyText(
      context,
      'Recorded time by source',
      'زمان ثبت‌شده بر اساس منبع',
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sourceLine(
          context,
          Icons.timer_outlined,
          historyText(context, 'Timer records', 'رکوردهای زمان‌سنج'),
          report.timerDuration,
          'reports-timer-duration',
        ),
        _distributionBar(
          context,
          report.timerMicros,
          report.coverage.recordedMicros,
        ),
        const Divider(height: 24),
        _sourceLine(
          context,
          Icons.edit_outlined,
          historyText(context, 'Manual records', 'رکوردهای دستی'),
          report.manualDuration,
          'reports-manual-duration',
        ),
        _distributionBar(
          context,
          report.manualMicros,
          report.coverage.recordedMicros,
        ),
      ],
    ),
  );

  /// Supplies bounded local-midnight buckets without assuming 24-hour days.
  List<DateTime> _dailyDates(HistoryFilter filter, DateTime now) {
    final dates = filter.inclusiveDates(now);
    if (dates == null ||
        dates.end.isAfter(
          DateTime(dates.start.year, dates.start.month, dates.start.day + 30),
        )) {
      return const [];
    }
    return [
      for (
        var day = dates.start;
        !day.isAfter(dates.end);
        day = DateTime(day.year, day.month, day.day + 1)
      )
        day,
    ];
  }

  /// Shows saved arithmetic coverage by civil day only for ranges up to 31
  /// days. Day labels and drill-down use the same local date boundaries.
  Widget _dailyDetail(
    BuildContext context,
    ReportSummary report,
    HistoryFilter filter,
    DateTime now,
  ) {
    final dates = _dailyDates(filter, now);
    if (dates.isEmpty) {
      return Text(
        historyText(
          context,
          'Select up to 31 days to see the daily breakdown.',
          'برای جزئیات روزانه، حداکثر ۳۱ روز انتخاب کنید.',
        ),
      );
    }
    final days = [
      if (_showDays)
        for (final day in dates) (day: day, amount: report.recordedOn(day)),
    ];
    final peak = days.fold(
      BigInt.zero,
      (max, row) => row.amount > max ? row.amount : max,
    );
    return Material(
      child: ExpansionTile(
        key: const PageStorageKey('reports-daily-breakdown'),
        title: Text(
          historyText(
            context,
            'Recorded time by day',
            'زمان ثبت‌شده بر اساس روز',
          ),
        ),
        initiallyExpanded: _showDays,
        onExpansionChanged: (value) => setState(() => _showDays = value),
        children: [
          for (final row in days)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextButton(
                    key: ValueKey(('report-day', row.day)),
                    onPressed: () =>
                        _openHistory(context, filter, now, day: row.day),
                    child: Text(
                      '${historyDateLabel(context, row.day, filter.jalali)} · ${_reportDigits(context, formatAccountingDuration(row.amount))}',
                    ),
                  ),
                  _distributionBar(context, row.amount, peak),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Visualizes a ratio using integer arithmetic until the final paint value.
  /// Adjacent text exposes the exact duration without relying on the bar length.
  Widget _distributionBar(BuildContext context, BigInt amount, BigInt total) {
    final ratio = total == BigInt.zero
        ? 0.0
        : (amount * BigInt.from(1000) ~/ total).toInt() / 1000;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ExcludeSemantics(
        child: LinearProgressIndicator(
          value: ratio,
          minHeight: 5,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }

  /// Preserves the report's absolute dates and exact association in history.
  void _openHistory(
    BuildContext context,
    HistoryFilter filter,
    DateTime now, {
    DateTime? day,
    ReportTargetSummary? group,
  }) {
    if (!_current || !filter.availableAt(now)) return;
    final dates = day == null
        ? filter.inclusiveDates(now)
        : DateTimeRange(start: day, end: day);
    final target = group?.target;
    final path = target == null
        ? RoutePaths.reportHistory
        : RoutePaths.historyFor(target.kind.name, target.id);
    context.push(
      path,
      extra: HistoryFilter(
        period: dates == null ? HistoryPeriod.all : HistoryPeriod.custom,
        range: dates,
        jalali: filter.jalali,
        target: group == null ? filter.target : null,
        standaloneOnly: group == null ? filter.standaloneOnly : target == null,
      ),
    );
  }

  /// A bounded wrapping source row stays readable with scaled or RTL text.
  Widget _sourceLine(
    BuildContext context,
    IconData icon,
    String label,
    String duration,
    String key,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [Icon(icon, size: 20), Text(label)],
      ),
      const SizedBox(height: 6),
      Text(
        _reportDigits(context, duration),
        key: ValueKey(key),
        textDirection: TextDirection.ltr,
        style: Theme.of(context).textTheme.titleLarge,
      ),
    ],
  );

  /// Provides a localized association label without substituting task identity.
  String _targetLabel(BuildContext context, ReportTargetSummary group) =>
      group.target == null
      ? historyText(context, 'Standalone records', 'رکوردهای مستقل')
      : group.label;

  /// Shows period-clipped association metrics and links existing scoped routes.
  /// Standalone rows have no goal owner; union coverage is not additive.
  Widget _targetCard(
    BuildContext context,
    ReportTargetSummary group,
    bool duplicate,
    HistoryFilter filter,
    DateTime now,
  ) {
    final target = group.target;
    final kind = switch (target?.kind) {
      WorkTargetKind.task => historyText(context, 'Task', 'کار'),
      WorkTargetKind.subtask => historyText(context, 'Subtask', 'زیرکار'),
      null => historyText(context, 'No association', 'بدون ارتباط'),
    };
    final label = _targetLabel(context, group);
    final subtitle = duplicate && target != null
        ? '$kind · ${target.id}'
        : kind;
    return EditorSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleMedium),
          Text(subtitle),
          const SizedBox(height: 8),
          Text(historyText(context, 'Recorded duration', 'مدت ثبت‌شده')),
          Text(
            _reportDigits(context, group.duration),
            textDirection: TextDirection.ltr,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            '${historyText(context, 'Unique', 'یکتا')}: ${_reportDigits(context, group.uniqueDuration)}',
          ),
          Text(
            '${historyText(context, 'Duplicated', 'تکراری')}: ${_reportDigits(context, group.duplicatedDuration)}',
          ),
          Text(
            '${historyText(context, 'Closed records', 'رکوردهای بسته')}: ${MaterialLocalizations.of(context).formatDecimal(group.count)}',
          ),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: () =>
                    _openHistory(context, filter, now, group: group),
                child: Text(historyText(context, 'History', 'تاریخچه')),
              ),
              if (target != null &&
                  widget.insights != null &&
                  target != _target)
                TextButton(
                  onPressed: () {
                    _setFilter(() {
                      _target = target;
                      _standalone = false;
                    });
                  },
                  child: Text(
                    historyText(context, 'Compare effort', 'مقایسهٔ تلاش'),
                  ),
                ),
              if (target != null)
                TextButton(
                  onPressed: () => context.push(
                    RoutePaths.goalsFor(target.kind.name, target.id),
                  ),
                  child: Text(historyText(context, 'Goals', 'اهداف')),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Localizes individual digits of a duration while preserving clock positions.
String _reportDigits(BuildContext context, String value) =>
    Localizations.maybeLocaleOf(context)?.languageCode == 'fa'
    ? value.replaceAllMapped(
        RegExp(r'[0-9]'),
        (digit) =>
            MaterialLocalizations.of(context)
                .formatDecimal(int.parse(digit[0]!)),
      )
    : value;

/// Exact-target dated budget and canonical closed time for the same civil span.
class _PeriodEffort extends StatefulWidget {
  /// [dates] has inclusive local bounds. [actual] comes from the full report.
  const _PeriodEffort({
    super.key,
    required this.repository,
    required this.target,
    required this.owner,
    required this.dates,
    required this.actual,
  });

  /// Source of committed explicit civil-day allocations.
  final WorkInsightsRepository repository;

  /// Exact task or child, independent of the family hierarchy.
  final WorkTarget target;

  /// Captured owner of the enclosing report.
  final String owner;

  /// Inclusive civil dates matching the report.
  final DateTimeRange dates;

  /// Corrected closed time in this full period, prior to display rounding.
  final BigInt actual;

  @override
  State<_PeriodEffort> createState() => _PeriodEffortState();
}

/// Holds one plan subscription while exact owner, target and bounds are retained.
class _PeriodEffortState extends State<_PeriodEffort> {
  /// Converts local date coordinates without using timezone offsets or UTC days.
  int _ordinal(DateTime day) => CivilDate(
    day.year,
    day.month,
    day.day,
  ).dayNumber(ScheduleCalendar.gregorian);

  /// Budget changes refresh independently from the canonical time projection.
  late final Stream<PeriodPlan> _plan = widget.repository.watchPeriodPlan(
    widget.target,
    widget.owner,
    _ordinal(widget.dates.start),
    _ordinal(widget.dates.end),
  );

  /// Shows the dated plan and recorded time before lifetime effort.
  /// Only complete day coverage supports a period progress indicator.
  @override
  Widget build(BuildContext context) => EditorSection(
    title: historyText(
      context,
      'Planned and recorded effort',
      'تلاش برنامه‌ریزی‌شده و ثبت‌شده',
    ),
    child: StreamBuilder<PeriodPlan>(
      stream: _plan,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text(
            historyText(
              context,
              'Dated plan unavailable.',
              'برنامهٔ تاریخ‌دار در دسترس نیست.',
            ),
          );
        }
        final plan = snapshot.data;
        if (plan == null) return const LinearProgressIndicator();
        final days =
            _ordinal(widget.dates.end) - _ordinal(widget.dates.start) + 1;
        final material = MaterialLocalizations.of(context);
        final actual = _reportDigits(
          context,
          formatAccountingDuration(widget.actual),
        );
        final allocation = material.formatDecimal(plan.allocatedDays);
        final totalDays = material.formatDecimal(days);
        final plannedMicros = plan.minutes == null
            ? null
            : BigInt.from(plan.minutes!) * BigInt.from(60000000);
        final planned = plannedMicros == null
            ? historyText(context, 'Unknown', 'نامشخص')
            : _reportDigits(context, formatAccountingDuration(plannedMicros));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              historyText(
                context,
                'Dated plan · $planned',
                'برنامهٔ تاریخ‌دار · $planned',
              ),
            ),
            Text(
              historyText(
                context,
                'Recorded throughout period · $actual',
                'ثبت‌شده در کل بازه · $actual',
              ),
            ),
            Text(
              historyText(
                context,
                'Allocated days · $allocation of $totalDays',
                'روزهای برنامه‌ریزی‌شده · $allocation از $totalDays',
              ),
            ),
            if (plan.allocatedDays > 0 && plan.allocatedDays < days)
              Text(
                historyText(
                  context,
                  'The plan covers only the allocated days.',
                  'برنامه فقط روزهای دارای تخصیص را پوشش می‌دهد.',
                ),
              ),
            if (plan.allocatedDays == days && plannedMicros != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(
                  value: widget.actual >= plannedMicros
                      ? 1
                      : (widget.actual * BigInt.from(1000) ~/ plannedMicros)
                                .toInt() /
                            1000,
                  semanticsLabel: historyText(
                    context,
                    'Recorded relative to planned effort',
                    'تلاش ثبت‌شده نسبت به برنامه',
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
