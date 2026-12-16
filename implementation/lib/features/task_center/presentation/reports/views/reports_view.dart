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

/// Period-clipped read-only saved-time reports, bound to the workspace that opened
/// this branch. Existing History and Goals routes remain the editing authority.
class ReportsView extends StatefulWidget {
  /// Injects the owner-scoped history query and identity from composition.
  /// [clock] is optional for deterministic presentation tests.
  const ReportsView({
    required this.repository,
    required this.identity,
    this.clock,
    super.key,
  });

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

/// Owns the observed query lifecycle, not persisted time or progress values.
class _ReportsViewState extends State<ReportsView> {
  /// The originating local profile. A revoked view never rebinds automatically.
  late final String _owner;

  /// Subscription to identity changes, cancelled on disposal.
  late final StreamSubscription<Object?> _profiles;

  /// Stable query instance; replaced only on explicit retry.
  late Stream<List<TimeHistoryEntry>> _history;

  /// Identifies a replacement query so StreamBuilder cannot retain old rows.
  int _generation = 0;

  /// Terminal guard against rendering an old owner's history.
  bool _revoked = false;

  /// View-local date restriction. All choices use History's civil-date rules.
  HistoryPeriod _period = HistoryPeriod.lastSeven;

  /// Last confirmed inclusive custom civil-date range, retained across presets.
  DateTimeRange? _range;

  /// Refreshes the retained view without replacing its committed history stream.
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
    _revoked = _owner.isEmpty;
    _history = _openHistory();
    _civilRefresh = CivilDayRefresh(
      clock: () => widget.clock?.call() ?? DateTime.now(),
      onChange: () {
        if (mounted && _current) setState(() {});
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
      _revoked = true;
    }
  }

  /// Verifies the captured owner both on stream notifications and on rebuilds.
  bool get _current => !_revoked && widget.identity.userId == _owner;

  /// Converts synchronous query initialization errors into observable failures.
  Stream<List<TimeHistoryEntry>> _openHistory() {
    if (!_current) {
      return const Stream<List<TimeHistoryEntry>>.empty();
    }
    try {
      return widget.repository.watchHistory();
    } on Object catch (error, stack) {
      return Stream<List<TimeHistoryEntry>>.error(error, stack);
    }
  }

  /// Clears the rendered stream by removing its builder on the next frame.
  void _revoke() {
    if (mounted && !_revoked) {
      setState(() => _revoked = true);
    }
  }

  /// Retries without carrying an earlier query's data into loading/error UI.
  void _retry() {
    if (!_current) {
      return;
    }
    setState(() {
      _generation++;
      _history = _openHistory();
    });
  }

  /// Cancels civil-day and identity observers; StreamBuilder owns history.
  @override
  void dispose() {
    _civilRefresh.dispose();
    unawaited(_profiles.cancel());
    super.dispose();
  }

  /// Keeps the report bounded on desktop, with one scrollable content viewport.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const MainTabAppBar(title: 'Reports'),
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
          : StreamBuilder<List<TimeHistoryEntry>>(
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
                final report = ReportSummary.fromHistory(
                  snapshot.data!,
                  HistoryFilter(
                    period: _period,
                    range: _range,
                    jalali: _jalali,
                  ),
                  now,
                );
                return _workspace(context, report, now);
              },
            ),
    ),
  );

  /// Shows the exact civil window, coverage metrics, source sums and
  /// lazy target rows. The presentation never derives a goal attainment rate.
  Widget _workspace(
    BuildContext context,
    ReportSummary report,
    DateTime now,
  ) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1220),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final inset = bounds.maxWidth < 600 ? 12.0 : 24.0;
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final split = bounds.maxWidth >= 820 * scale.clamp(1.0, 1.5);
          final summary = _summary(context, report);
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
                      _filters(context, now),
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
  /// Gregorian entry and Jalali labels represent the same interval.
  Widget _filters(BuildContext context, DateTime now) => EditorSection(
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
                    setState(() => _period = period);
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
            Text(_windowLabel(context, now)),
          ],
        ),
      ],
    ),
  );

  /// Opens a Gregorian date range picker. Cancellation preserves the filter;
  /// identity revocation prevents a stale dialog from changing the view.
  Future<void> _chooseRange(BuildContext context) async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
      initialDateRange: _range,
      helpText: historyText(
        context,
        'Gregorian date range',
        'بازهٔ تاریخ میلادی',
      ),
    );
    if (!mounted || !_current || range == null) return;
    setState(() {
      _range = range;
      _period = HistoryPeriod.custom;
    });
  }

  /// Describes the same inclusive local day window used by HistoryFilter.
  String _windowLabel(BuildContext context, DateTime now) {
    if (_period == HistoryPeriod.all) {
      return historyText(context, 'All dates', 'همهٔ تاریخ‌ها');
    }
    if (_period == HistoryPeriod.custom) {
      final range = _range!;
      final first = historyDateLabel(context, range.start, _jalali);
      final last = historyDateLabel(context, range.end, _jalali);
      return '$first — $last';
    }
    final days = _period == HistoryPeriod.today
        ? 1
        : _period == HistoryPeriod.lastSeven
        ? 7
        : 30;
    final start = DateTime(now.year, now.month, now.day - days + 1);
    final first = historyDateLabel(context, start, _jalali);
    final last = historyDateLabel(context, now, _jalali);
    return days == 1 ? last : '$first — $last';
  }

  /// Main summary distinguishes arithmetic, union and repeated coverage.
  /// No open segment contributes to these exact period metrics.
  Widget _summary(BuildContext context, ReportSummary report) => EditorSection(
    title: historyText(
      context,
      'Recorded duration in period',
      'مدت ثبت‌شده در بازه',
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          report.duration,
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
          '${historyText(context, 'Closed records', 'رکوردهای بسته')}: ${report.closedCount}',
          key: const ValueKey('reports-closed-count'),
        ),
        Text(
          '${historyText(context, 'Open records excluded', 'رکوردهای بازِ محاسبه‌نشده')}: ${report.openCount}',
          key: const ValueKey('reports-open-count'),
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
          onPressed: () => context.go(RoutePaths.history),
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
        const Divider(height: 24),
        _sourceLine(
          context,
          Icons.edit_outlined,
          historyText(context, 'Manual records', 'رکوردهای دستی'),
          report.manualDuration,
          'reports-manual-duration',
        ),
      ],
    ),
  );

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
        duration,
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
            group.duration,
            textDirection: TextDirection.ltr,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            '${historyText(context, 'Unique', 'یکتا')}: ${group.uniqueDuration}',
          ),
          Text(
            '${historyText(context, 'Duplicated', 'تکراری')}: ${group.duplicatedDuration}',
          ),
          Text(
            '${historyText(context, 'Closed records', 'رکوردهای بسته')}: ${group.records.length}',
          ),
          if (target != null)
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => context.push(
                    RoutePaths.historyFor(target.kind.name, target.id),
                  ),
                  child: Text(historyText(context, 'History', 'تاریخچه')),
                ),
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
