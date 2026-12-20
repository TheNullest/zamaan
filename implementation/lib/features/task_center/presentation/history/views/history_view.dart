// Presents owner-scoped effective records, original segments and correction audits.
// View-only filters never change timer, history or occurrence authority.
//
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/time_accounting.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/preferences/regional_preferences.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';

import '../history_filters.dart';
import '../../../domain/repositories/time_history_queries.dart';
import '../historical_organization_audit.dart';
import '../../../domain/repositories/task/work_insights_repository.dart';

import '../time_history_cubit.dart';
import '../time_entry_editor.dart';
import '../../tasks/bloc/timer_cubit.dart';
import '../../goals/goal_details.dart' show goalNumber;
import '../../tasks/views/timer_controls.dart';
import '../../activity/occurrence_activity_label.dart';
import '../../activity/occurrence_activity_picker.dart';

/// Presents effective history and its original/correction audit. Local display
/// filters and arithmetic summaries do not modify any saved records.
class HistoryView extends StatelessWidget {
  /// Creates HistoryView from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  /// [createCubit]: Factory for a view-owned workflow disposed by its provider.
  /// [loadTargets]: Loader of display choices; writes revalidate owner integrity.
  /// [embedded]: Whether the view is inside the tab shell rather than a pushed route.
  const HistoryView({
    super.key,
    required this.createCubit,
    required this.loadTargets,
    this.embedded = false,
    this.initialFilter,
    this.timer,
    this.openOccurrence,
    this.readReference,
    this.insights,
    this.historyOwner,
  });

  /// Factory for a view-owned workflow disposed by its provider.
  final TimeHistoryCubit Function() createCubit;

  /// Loader of display choices; writes revalidate owner integrity.
  final Future<List<TimeTargetOption>> Function() loadTargets;

  /// Whether the view is inside the tab shell rather than a pushed route.
  final bool embedded;

  /// Optional exact period selected in Reports, copied into this history view.
  final HistoryFilter? initialFilter;

  /// Shared timer workflow; the history view does not own its disposal.
  final TimerCubit? timer;

  /// Shared explicit picker for target-specific or global history.
  final OpenOccurrenceActivity? openOccurrence;

  /// Resolves historical labels for exact saved associations.
  final OccurrenceReferenceReader? readReference;

  /// Optional append-only organization correction service for saved history.
  final WorkInsightsRepository? insights;

  /// Profile captured by the same route as the history Cubit.
  final String? historyOwner;

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => createCubit(),
    child: _HistoryContent(
      loadTargets: loadTargets,
      embedded: embedded,
      initialFilter: initialFilter,
      timer: timer,
      openOccurrence: openOccurrence,
      readReference: readReference,
      insights: insights,
      historyOwner: historyOwner,
    ),
  );
}

/// Internal history content view lifecycle/draft state; resources are released on
/// disposal.
class _HistoryContent extends StatefulWidget {
  /// Creates _HistoryContent from its explicit dependencies and values.
  ///
  /// [loadTargets]: Loader of display choices; writes revalidate owner integrity.
  /// [embedded]: Whether the view is inside the tab shell rather than a pushed route.
  const _HistoryContent({
    required this.loadTargets,
    required this.embedded,
    required this.initialFilter,
    this.timer,
    this.openOccurrence,
    this.readReference,
    this.insights,
    this.historyOwner,
  });

  /// Loader of display choices; writes revalidate owner integrity.
  final Future<List<TimeTargetOption>> Function() loadTargets;

  /// Whether the view is inside the tab shell rather than a pushed route.
  final bool embedded;

  /// Initial report filter applied once; local controls can edit it thereafter.
  final HistoryFilter? initialFilter;

  /// Application-owned timer shown for this history target, if provided.
  final TimerCubit? timer;

  /// Opens the picker without changing the existing history association.
  final OpenOccurrenceActivity? openOccurrence;

  /// Read-only label source for already persisted occurrences.
  final OccurrenceReferenceReader? readReference;

  /// Optional append-only organization correction service for saved history.
  final WorkInsightsRepository? insights;

  /// Profile captured by the same route as the history Cubit.
  final String? historyOwner;

  /// Creates the view-owned draft/controller lifecycle state.
  @override
  State<_HistoryContent> createState() => _HistoryContentState();
}

/// Internal history content state view lifecycle/draft state; resources are released on
/// disposal.
class _HistoryContentState extends State<_HistoryContent> {
  /// Prevents opening concurrent editor dialogs while options load.
  bool _opening = false;

  /// View-local restrictions and calendar display choice; never persisted as
  /// business data or applied to timer commands.
  late HistoryFilter _filter = widget.initialFilter ?? const HistoryFilter();

  /// Last observed profile calendar default. Route-local overrides survive
  /// unrelated preference notifications and retained filter/viewport changes.
  (String?, ScheduleCalendar)? _regionalDefault;

  /// Applies a newly selected default without changing the existing period,
  /// target restrictions, history query or expansion identities.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final regional = RegionalPreferenceScope.watch(context);
    if (regional == null || !regional.available || regional.busy) return;
    final next = (regional.owner, regional.calendar);
    if (next == _regionalDefault) return;
    final keepReportCalendar =
        _regionalDefault == null && widget.initialFilter != null;
    _regionalDefault = next;
    if (keepReportCalendar) return;
    _filter = HistoryFilter(
      period: _filter.period,
      range: _filter.range,
      target: _filter.target,
      standaloneOnly: _filter.standaloneOnly,
      jalali: regional.calendar == ScheduleCalendar.jalali,
    );
  }

  /// Controls row-list position when moving between pages.
  final _recordsScroll = ScrollController();

  /// Expansion identities survive a responsive layout change or list filtering.
  final Set<String> _expanded = {};

  /// Civil-day observation for retained History views; no query replacement.
  late final CivilDayRefresh _civilRefresh;

  /// Refreshes relative filters at midnight or after app resume.
  @override
  void initState() {
    super.initState();
    _civilRefresh = CivilDayRefresh(
      clock: DateTime.now,
      onChange: () {
        if (mounted) _applyFilter(_filter);
      },
    );
    if (widget.initialFilter case final filter?) {
      context.read<TimeHistoryCubit>().filter(filter.scope(DateTime.now()));
    }
  }

  /// Updates the rendered filter and replaces its owner-scoped page query.
  void _applyFilter(HistoryFilter filter) {
    setState(() => _filter = filter);
    context.read<TimeHistoryCubit>().filter(filter.scope(DateTime.now()));
  }

  /// Releases the view-owned timer/observer before disposing this State.
  @override
  void dispose() {
    _civilRefresh.dispose();
    _recordsScroll.dispose();
    super.dispose();
  }

  /// Applies a draft transformation while editable, or opens the component draft dialog;
  /// persistence is deferred to save.
  Future<void> _edit([TimeHistoryEntry? entry]) async {
    if (_opening) return;
    final cubit = context.read<TimeHistoryCubit>();
    setState(() => _opening = true);
    try {
      final options = entry == null && cubit.target == null
          ? await widget.loadTargets()
          : <TimeTargetOption>[];
      if (!mounted || !cubit.available) return;
      final selection = cubit.selection;
      if (selection?.current == false) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialog) {
          final editor = BlocProvider.value(
            value: cubit,
            child: TimeEntryEditor(
              options: options,
              fixedTarget: cubit.target,
              correcting: entry,
              jalaliDisplay: _filter.jalali,
            ),
          );
          if (selection == null) return editor;
          return ListenableBuilder(
            listenable: selection,
            builder: (_, child) => selection.current
                ? child!
                : AlertDialog(
                    content: Text(
                      historyText(
                        dialog,
                        'Profile changed. Close this editor.',
                        'نمایه تغییر کرده است. این ویرایشگر را ببندید.',
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialog),
                        child: Text(historyText(dialog, 'Close', 'بستن')),
                      ),
                    ],
                  ),
            child: editor,
          );
        },
      );
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              historyText(
                context,
                'Unable to load time-entry options. Please retry.',
                'بارگیری گزینه‌های ثبت زمان ممکن نیست. دوباره تلاش کنید.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  /// Opens a cancellable filter draft against the observed, scoped snapshot.
  Future<void> _changeFilters(TimeHistoryState state) async {
    final cubit = context.read<TimeHistoryCubit>();
    if (!cubit.available) return;
    List<TimeHistoryAssociation>? associations;
    if (cubit.target == null &&
        cubit.selection == null &&
        cubit.queries != null) {
      try {
        associations = await cubit.queries!.historyAssociations();
      } on Object {
        if (mounted) _filterFailure();
        return;
      }
    }
    if (!mounted || cubit.isClosed) return;
    final result = await showHistoryFilters(
      context: context,
      associations: associations,
      current: _filter,
      entries: state.entries,
      scoped: cubit.target != null || cubit.selection != null,
    );
    if (!mounted || result == null || !cubit.available) {
      return;
    }
    _applyFilter(result);
  }

  /// Reports a failed option read while retaining the current query.
  void _filterFailure() => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        _text('Unable to load associations.', 'بارگذاری ارتباط‌ها ممکن نیست.'),
      ),
    ),
  );

  /// Translates only history-owned labels; repository errors and saved text
  /// retain their original meaning and are not rewritten.
  String _text(String english, String persian) =>
      historyText(context, english, persian);

  /// Renders a bounded, scrollable history. Wide windows separate the activity
  /// panel from records; compact windows use one content scroll. The existing
  /// Cubit, timer, correction editor and occurrence contracts remain unchanged.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: widget.embedded
        ? MainTabAppBar(title: _text('Time history', 'تاریخچهٔ زمان'))
        : AppBar(title: Text(_text('Time history', 'تاریخچهٔ زمان'))),
    body: BlocBuilder<TimeHistoryCubit, TimeHistoryState>(
      builder: (context, state) {
        final cubit = context.read<TimeHistoryCubit>();
        if (!cubit.available) {
          return Center(
            child: Text(
              _text('Workspace unavailable.', 'فضای کاری در دسترس نیست.'),
            ),
          );
        }
        final now = DateTime.now();
        final rows = state.page == null
            ? _filter.apply(state.entries, now)
            : state.entries;
        final window = _filter.window(now);
        return SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1360),
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final wide =
                      bounds.maxWidth >=
                      900 * MediaQuery.textScalerOf(context).scale(14) / 14;
                  final panel = _activityPanel(state, rows, cubit, window);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _toolbar(state, cubit),
                      if (!_filter.availableAt(now))
                        Text(
                          _text(
                            'Jalali month unavailable for this date.',
                            'ماه جلالی برای این تاریخ در دسترس نیست.',
                          ),
                        ),
                      Expanded(
                        child: wide
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 320,
                                    child: ListView(
                                      padding:
                                          const EdgeInsetsDirectional.fromSTEB(
                                            16,
                                            4,
                                            8,
                                            24,
                                          ),
                                      children: [panel],
                                    ),
                                  ),
                                  Expanded(child: _records(state, rows, cubit)),
                                ],
                              )
                            : _records(state, rows, cubit, leading: panel),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    ),
  );

  /// Keeps creation, filtering and refresh reachable without covering records.
  /// Filters only change the visible list, never the default write target.
  Widget _toolbar(TimeHistoryState state, TimeHistoryCubit cubit) {
    final selection = cubit.selection;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed:
                  state.loading ||
                      state.saving ||
                      _opening ||
                      selection?.allowNew == false ||
                      selection?.current == false
                  ? null
                  : () => _edit(),
              icon: const Icon(Icons.add),
              label: Text(_text('Add manual entry', 'ثبت دستی زمان')),
            ),
          ),
          IconButton(
            key: const ValueKey('history-filter-action'),
            tooltip: _text('History filters', 'فیلترهای تاریخچه'),
            isSelected: _filter.restricted,
            selectedIcon: const Icon(Icons.filter_alt),
            icon: const Icon(Icons.filter_list),
            onPressed:
                state.saving ||
                    _opening ||
                    state.loading ||
                    selection?.current == false
                ? null
                : () => _changeFilters(state),
          ),
          IconButton(
            tooltip: _text('Refresh history', 'تازه‌سازی تاریخچه'),
            onPressed: state.saving ? null : cubit.load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
    );
  }

  /// Activity controls keep their original write scope. The summary clips
  /// all matching closed records to the period while details are paged. Fixed
  /// ranges inherited from Reports show their exact inclusive date bounds.
  /// Overlap results announce the committed outcome with a localized count.
  Widget _activityPanel(
    TimeHistoryState state,
    List<TimeHistoryEntry> rows,
    TimeHistoryCubit cubit,
    TimeAccountingWindow window,
  ) {
    final theme = Theme.of(context);
    final selection = cubit.selection;
    final result = state.lastResult;
    final customDates = _filter.period == HistoryPeriod.custom
        ? _filter.range
        : null;
    final closed =
        state.page?.closedCount ??
        rows.where((row) => row.duration != null).length;
    final count = MaterialLocalizations.of(context)
        .formatDecimal(state.page?.count ?? rows.length);
    final closedCount = MaterialLocalizations.of(context).formatDecimal(closed);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (selection != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              '${_text('Selected occurrence:', 'رخداد انتخاب‌شده:')} ${selection.label}',
            ),
          ),
        if (widget.timer != null)
          TimerOverview(
            timer: widget.timer!,
            target: cubit.target,
            occurrenceId: selection?.occurrence.id,
            canAct: selection == null ? null : () => selection.current,
            readReference: widget.readReference,
            bilingual: true,
            prominent: true,
          ),
        if (selection == null && widget.openOccurrence != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('history-select-occurrence'),
              onPressed: state.saving || _opening
                  ? null
                  : () => widget.openOccurrence!(context, cubit.target),
              icon: const Icon(Icons.event_available),
              label: Text(
                _text('Select occurrence activity', 'انتخاب فعالیت رخداد'),
              ),
            ),
          ),
        if (result != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                result.overlappingSegmentIds.isEmpty
                    ? _text('Time saved.', 'زمان ذخیره شد.')
                    : _text(
                        'Saved with overlaps: ${result.overlappingSegmentIds.length} other record(s). Overlapping intervals were retained.',
                        'با هم‌پوشانی ذخیره شد: ${MaterialLocalizations.of(context).formatDecimal(result.overlappingSegmentIds.length)} رکورد دیگر. بازه‌های هم‌پوشان حفظ شدند.',
                      ),
                key: const ValueKey('time-save-result'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ),
        if (state.error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              state.error!,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
        EditorSection(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    historyPeriodLabel(context, _filter.period),
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    _text(
                      '$count records · $closedCount closed',
                      '$count رکورد · $closedCount بسته',
                    ),
                  ),
                  if (_filter.restricted)
                    TextButton(
                      onPressed: state.saving
                          ? null
                          : () => _applyFilter(
                              HistoryFilter(jalali: _filter.jalali),
                            ),
                      child: Text(_text('Clear filters', 'پاک کردن فیلترها')),
                    ),
                ],
              ),
              if (customDates case final dates?)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 4),
                  child: Text(
                    dates.start == dates.end
                        ? historyDateLabel(context, dates.start, _filter.jalali)
                        : '${historyDateLabel(context, dates.start, _filter.jalali)}'
                              ' – ${historyDateLabel(context, dates.end, _filter.jalali)}',
                    key: const ValueKey('history-filter-date-range'),
                  ),
                ),
              if (_filter.period == HistoryPeriod.custom &&
                  _filter.range != null)
                Text(
                  '${historyDateLabel(context, _filter.range!.start, _filter.jalali)} – ${historyDateLabel(context, _filter.range!.end, _filter.jalali)}',
                ),
              if (_filter.target != null || _filter.standaloneOnly)
                Text(
                  _filter.standaloneOnly
                      ? _text('Standalone records', 'رکوردهای مستقل')
                      : state.entries
                                .where(
                                  (entry) => entry.target == _filter.target,
                                )
                                .firstOrNull
                                ?.targetLabel ??
                            _text('Selected target', 'فعالیت انتخاب‌شده'),
                ),
              Text(
                state.loading
                    ? '—'
                    : goalNumber(
                        context,
                        state.page != null
                            ? formatAccountingDuration(
                                state.page!.recordedMicros,
                              )
                            : historyClosedDuration(rows, window: window),
                      ),
                key: const ValueKey('history-closed-duration'),
                style: theme.textTheme.headlineSmall,
              ),
              Text(
                _text(
                  'Recorded in period · overlaps counted · rows show full intervals',
                  'زمان ثبت‌شده در بازه · با احتساب هم‌پوشانی · نمایش کامل رکوردها',
                ),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Displays newest effective start dates first. The list builds records
  /// lazily, preserving row identity and the audit expansion across filters.
  Widget _records(
    TimeHistoryState state,
    List<TimeHistoryEntry> rows,
    TimeHistoryCubit cubit, {
    Widget? leading,
  }) {
    final theme = Theme.of(context);
    return CustomScrollView(
      key: const PageStorageKey('time-history-records'),
      controller: _recordsScroll,
      slivers: [
        if (leading != null)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
            sliver: SliverToBoxAdapter(child: leading),
          ),
        if (state.loading)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (rows.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.history,
                    size: 36,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    state.entries.isEmpty
                        ? _text(
                            'No time records yet.',
                            'هنوز رکورد زمانی وجود ندارد.',
                          )
                        : _text(
                            'No records match these filters.',
                            'رکوردی با این فیلترها منطبق نیست.',
                          ),
                  ),
                ],
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            sliver: SliverList.builder(
              itemCount: rows.length,
              itemBuilder: (context, index) {
                final entry = rows[index];
                final date = DateUtils.dateOnly(entry.startsAt.toLocal());
                final startsDay =
                    index == 0 ||
                    !DateUtils.isSameDay(
                      date,
                      rows[index - 1].startsAt.toLocal(),
                    );
                return Column(
                  key: ValueKey(('history-row', entry.original.id)),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (startsDay)
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          4,
                          8,
                          4,
                          6,
                        ),
                        child: Semantics(
                          header: true,
                          child: Text(
                            historyDateLabel(
                              context,
                              entry.startsAt,
                              _filter.jalali,
                            ),
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                      ),
                    _record(entry, state, cubit),
                  ],
                );
              },
            ),
          ),
        if (state.page case final page?
            when !state.loading && page.count > page.pageSize)
          SliverToBoxAdapter(child: _pageControls(page, state, cubit)),
        const SliverToBoxAdapter(child: SizedBox(height: 88)),
      ],
    );
  }

  /// Keeps both page directions keyboard reachable with localized row ranges.
  Widget _pageControls(
    TimeHistoryPage page,
    TimeHistoryState state,
    TimeHistoryCubit cubit,
  ) {
    final format = MaterialLocalizations.of(context).formatDecimal;
    final first = page.page * page.pageSize;
    final range = '${format(first + 1)}–${format(first + page.entries.length)}';
    final total = format(page.count);
    void browse(int change) {
      cubit.browse(change);
      // The page starts at its first record, including after a backward step.
      if (_recordsScroll.hasClients) _recordsScroll.jumpTo(0);
    }

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        TextButton(
          onPressed: state.saving || page.page == 0 ? null : () => browse(-1),
          child: Text(_text('Previous', 'قبلی')),
        ),
        Text(_text('$range of $total', '$range از $total')),
        TextButton(
          onPressed: state.saving || first + page.entries.length >= page.count
              ? null
              : () => browse(1),
          child: Text(_text('Next', 'بعدی')),
        ),
      ],
    );
  }

  /// Formats observed clock readings separately from effective interval timestamps.
  /// Explicitly labels reconstructed and user-confirmed time as evidence, not
  /// a verified monotonic measurement of an interrupted interval.
  String _clockEvidence(TimerClockEvent event) {
    final label = switch (event.resolution) {
      TimerClockResolution.revalidated => _text(
        'Original clock anchor revalidated',
        'اعتبارسنجی دوبارهٔ ساعت اصلی',
      ),
      TimerClockResolution.discarded => _text(
        'Stopped without uncertain time',
        'پایان بدون ثبت زمان نامطمئن',
      ),
      TimerClockResolution.confirmed => _text(
        'User-confirmed interval',
        'بازهٔ تأییدشده توسط کاربر',
      ),
      null =>
        event.kind == TimerClockEventKind.reconstructed
            ? _text(
                'Reconstructed wall-clock estimate',
                'برآورد بازسازی‌شده از ساعت دستگاه',
              )
            : _text('Unresolved clock anomaly', 'ناهنجاری حل‌نشدهٔ ساعت'),
    };
    return [
      label,
      '${_text('Observed UTC', 'زمان مشاهده‌شده UTC')}: ${event.observedAt.toIso8601String()}',
      if (event.expectedAt != null)
        '${_text('Expected UTC', 'زمان مورد انتظار UTC')}: ${event.expectedAt!.toIso8601String()}',
      if (event.resolvedAt != null)
        '${_text('Resolution clock reading', 'خوانش ساعت هنگام رفع ابهام')}: ${event.resolvedAt!.toIso8601String()}',
      if (event.creditedEnd != null)
        '${_text('Confirmed original end', 'پایان اصلی تأییدشده')}: ${event.creditedEnd!.toIso8601String()}',
      if (event.reason != null) event.reason!,
    ].join('\n');
  }

  /// A record's original identity, effective interval, exact association and
  /// every retained correction remain available. The correction action is
  /// reachable before the potentially long clock and correction histories.
  Widget _record(
    TimeHistoryEntry entry,
    TimeHistoryState state,
    TimeHistoryCubit cubit,
  ) {
    final theme = Theme.of(context);
    final selection = cubit.selection;
    final duration = entry.duration;
    return Card(
      elevation: 0,
      color: theme.colorScheme.surface,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ZamaanDesign.radius),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: ExpansionTile(
        key: ValueKey('time-record-${entry.original.id}'),
        initiallyExpanded: _expanded.contains(entry.original.id),
        onExpansionChanged: (expanded) {
          if (expanded) {
            _expanded.add(entry.original.id);
          } else {
            _expanded.remove(entry.original.id);
          }
        },
        title: Text(entry.targetLabel, style: theme.textTheme.titleMedium),
        subtitle: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 4,
              children: [
                Text(
                  duration == null
                      ? _text('Running', 'در حال اجرا')
                      : formatTimerDuration(duration, context: context),
                  style: theme.textTheme.titleMedium,
                ),
                Text(
                  entry.source == TimeRecordSource.manual
                      ? _text('Manual', 'دستی')
                      : _text('Timer', 'زمان‌سنج'),
                ),
                if (entry.corrections.isNotEmpty)
                  Text(_text('Corrected', 'اصلاح‌شده')),
                if (entry.clockEvents.isNotEmpty)
                  Text(_text('Clock evidence', 'شواهد ساعت')),
              ],
            ),
            Text(_instant(entry.startsAt)),
            if (entry.occurrenceId case final id?)
              if (selection != null)
                Text('${_text('Occurrence:', 'رخداد:')} ${selection.label}')
              else if (entry.target != null)
                OccurrenceActivityLabel(
                  target: entry.target!,
                  occurrenceId: id,
                  readReference: widget.readReference,
                ),
          ],
        ),
        childrenPadding: const EdgeInsets.all(12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (entry.corrections.isNotEmpty)
            if (entry.original.recordedDuration case final original?)
              Text(
                _text(
                  'Originally recorded: ${formatTimerDuration(original, context: context)}',
                  'مدت اولیهٔ ثبت‌شده: ${formatTimerDuration(original, context: context)}',
                ),
              ),
          Text(
            '${_text('Effective:', 'مؤثر:')} ${_instant(entry.startsAt)} ${_text('to', 'تا')} ${entry.endsAt == null ? _text('Running', 'در حال اجرا') : _instant(entry.endsAt!)}',
          ),
          Text(
            entry.occurrenceId != null
                ? _text(
                    'Association: selected occurrence (retained)',
                    'ارتباط: رخداد انتخاب‌شده (حفظ شده)',
                  )
                : entry.target == null
                ? _text('Standalone entry', 'ثبت مستقل')
                : entry.target!.kind == WorkTargetKind.subtask
                ? _text('Subtask only', 'فقط زیرکار')
                : _text('Task only', 'فقط کار'),
          ),
          if (!entry.canCorrect)
            Text(
              _text(
                'Stop this session before correcting its history.',
                'پیش از اصلاح تاریخچه، این جلسه را پایان دهید.',
              ),
            ),
          TextButton.icon(
            onPressed:
                !entry.canCorrect ||
                    state.saving ||
                    _opening ||
                    selection?.current == false
                ? null
                : () => _edit(entry),
            icon: const Icon(Icons.edit_outlined),
            label: Text(_text('Correct record', 'اصلاح رکورد')),
          ),
          Text(
            '${_text('Original:', 'اصلی:')} ${entry.original.startsAt.toIso8601String()} ${_text('to', 'تا')} ${entry.original.endsAt?.toIso8601String() ?? _text('Open', 'باز')}',
          ),
          if (entry.target != null && widget.insights != null)
            HistoricalOrganizationAudit(
              entry: entry,
              repository: widget.insights,
              owner: widget.historyOwner,
              current: () =>
                  mounted && !cubit.isClosed && selection?.current != false,
            ),
          for (final event in entry.clockEvents)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_clockEvidence(event)),
            ),
          for (final correction in entry.corrections)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '${_text('Correction', 'اصلاح')} ${correction.revision}: ${correction.startsAt.toIso8601String()} ${_text('to', 'تا')} ${correction.endsAt.toIso8601String()}\n${correction.reason}\n${_text('Recorded', 'ثبت‌شده')} ${correction.createdAt.toIso8601String()}',
              ),
            ),
        ],
      ),
    );
  }

  /// Formats a stored instant in the selected display calendar, with the
  /// actual local time and UTC offset. Changing the label does not change it.
  String _instant(DateTime instant) {
    final value = instant.toLocal();
    final locale = MaterialLocalizations.of(context);
    return '${historyDateLabel(context, instant, _filter.jalali)} ${locale.formatTimeOfDay(TimeOfDay.fromDateTime(value), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context))} ${offsetLabel(value)}';
  }
}
