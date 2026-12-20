import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';
import 'package:zamaan/shared/presentation/navigation/workspace_navigator.dart';

import '../../../../reminders/application/reminder_contracts.dart';
import '../../../../reminders/presentation/reminder_scope.dart';
import '../../../../reminders/presentation/reminder_text.dart';
import '../../../domain/entities/schedule/recurrence_rule.dart';
import '../../../domain/entities/schedule/schedule_definition.dart';
import '../../../domain/entities/schedule/schedule_edit.dart';
import '../../../domain/entities/work_target.dart';
import '../../../domain/repositories/occurrence_activity_authority.dart';
import '../../../domain/repositories/schedule_repository.dart';
import '../../../domain/usecases/schedule/schedule_edits.dart';
import '../../organization/organization_cubit.dart';
import '../../activity/occurrence_activity_selection.dart';
import '../../history/history_filters.dart'
    show historyLocalDay, showHistoryRange;
import '../../scheduling/occurrence_editor.dart';
import '../../scheduling/schedule_text.dart';
import '../../scheduling/series_editor.dart';
import '../calendar_cubit.dart';
import '../calendar_navigation.dart';
import 'skipped_occurrences_view.dart';

part 'calendar_cells.dart';
part 'calendar_filters.dart';

/// Calendar branch owning the E1 worker and opening sibling edit routes.
/// Persisted placement streams, not route results, determine agenda membership.
final class CalendarView extends StatefulWidget {
  /// Factories and the composition-owned [edits] and [identity] are injected.
  /// Filter options are observed only while organization controls are open.
  /// An editor receives the same civil clock as the calendar and repository.
  const CalendarView({
    super.key,
    required this.createCubit,
    required this.createOrganizations,
    required this.edits,
    required this.identity,
    this.activityBuilder,
    this.activityAuthority,
  }) : assert(activityBuilder == null || activityAuthority != null);

  /// Creates the owned calendar workflow.
  final CalendarCubit Function() createCubit;

  /// Creates an owner-scoped organization reader for the filter sheet.
  final OrganizationCubit Function() createOrganizations;

  /// Existing application workflow shared by independently owned edit routes.
  final ScheduleEdits edits;

  /// Live profile identity used to guard route entry and revoke old-owner editors.
  final CurrentUserProvider identity;

  /// Optional activity route factory supplied only at the composition boundary.
  /// Existing independently constructed calendars can omit activity integration.
  final Widget Function(OccurrenceActivitySelection)? activityBuilder;

  /// Transaction authority required for all production occurrence activity routes.
  final OccurrenceActivityAuthority? activityAuthority;

  /// Creates the branch lifecycle owner.
  @override
  State<CalendarView> createState() => _CalendarViewState();
}

/// Hosts either one scrolling workspace or two independent desktop panes.
final class _CalendarViewState extends State<CalendarView> {
  /// Retained across width, theme, mode and civil selection changes.
  late final cubit = widget.createCubit();

  /// Recaptures the device zone after returning from the background.
  late final AppLifecycleListener lifecycle;

  /// Foreground presentation clock; never rematerializes on these ticks.
  Timer? _missedRefresh;

  /// One outstanding editor push per workspace, including its opening frame.
  bool _editorOpen = false;

  /// Reminders observe the accepted calendar output without invalidating or
  /// rematerializing it. Scope changes drop the previous marker snapshot.
  (CalendarRows, String, ReminderManagement)? _markerScope;

  /// Reused across width, display calendar and presentation mode changes.
  Stream<Map<String, ReminderMarker>>? _markers;

  /// Sole owner of civil selection and query controls.
  CalendarNavigation get nav => cubit.navigation;

  /// Register exactly once; layout rebuilds never start projection.
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: cubit.refresh);
    _missedRefresh = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  /// Stop platform callbacks before closing the worker.
  @override
  void dispose() {
    lifecycle.dispose();
    _missedRefresh?.cancel();
    unawaited(cubit.close());
    super.dispose();
  }

  /// Observe both navigation-only changes and committed query snapshots.
  /// The app bar keeps the shared Settings route and follows the current locale.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: MainTabAppBar(title: _calendarText(context, 'Calendar', 'تقویم')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: nav,
        builder: (context, _) => BlocBuilder<CalendarCubit, CalendarResult>(
          bloc: cubit,
          builder: (context, state) => Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                // Match the dashboard's bounded width while keeping two
                // independently scrolling panes on desktop.
                maxWidth: 1220,
              ),
              child: LayoutBuilder(
                builder: (context, box) =>
                    _withReminderMarkers(context, state, box.maxWidth),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// Queries the existing bounded calendar window in one read. Between owners
  /// or query windows, no old marker data is rendered for a new snapshot.
  Widget _withReminderMarkers(
    BuildContext context,
    CalendarResult state,
    double width,
  ) {
    final scope = ReminderScope.maybeOf(context);
    final owner = nav.owner;
    if (scope == null ||
        owner == null ||
        scope.identity.userId != owner ||
        state is! CalendarRows ||
        state.rows.isEmpty) {
      _markerScope = null;
      _markers = null;
      return _workspace(context, state, width, const {}, false);
    }
    final key = (state, owner, scope.repository);
    if (_markerScope != key) {
      _markerScope = key;
      _markers = scope.repository.watchMarkers(owner, [
        for (final row in state.rows) row.id,
      ]);
    }
    return StreamBuilder<Map<String, ReminderMarker>>(
      stream: _markers,
      builder: (context, snapshot) => _workspace(
        context,
        state,
        width,
        snapshot.connectionState == ConnectionState.active
            ? snapshot.data ?? const {}
            : const {},
        snapshot.connectionState == ConnectionState.active && snapshot.hasError,
      ),
    );
  }

  /// Keep dense occurrence lists lazy on both sides of the layout breakpoint.
  /// Use the actual padded width so large type never forces a narrow split.
  /// Compact calendar insets retain the seven minimum-width date targets.
  /// Keep failed-query recovery ahead of the potentially tall date matrix.
  Widget _workspace(
    BuildContext context,
    CalendarResult state,
    double width,
    Map<String, ReminderMarker> markers,
    bool markerFailure,
  ) {
    final workspace = EditorSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state is CalendarFailure) _failureNotice(context, state),
          _controls(context),
          if (nav.visiblePage == CalendarPage.calendar ||
              nav.visiblePage == CalendarPage.week)
            _DateGrid(
              nav: nav,
              rows: state is CalendarRows ? state.rows : const [],
              known: state is CalendarRows,
            ),
          if (nav.visiblePage == CalendarPage.day && state is CalendarRows)
            _DayProfile(nav: nav, rows: state.rows),
        ],
      ),
    );
    // At 780 dp the left pane still fits seven 48 dp dates after insets.
    // Scaled text needs additional room for the neighboring agenda.
    final split = width - 48 >= 732 * MediaQuery.textScalerOf(context).scale(1);
    final agenda = _agenda(
      context,
      state,
      markers,
      markerFailure,
      pinHeader: split,
    );
    if (split) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 6, child: ListView(children: [workspace])),
            const SizedBox(width: ZamaanDesign.gutter),
            Expanded(flex: 5, child: CustomScrollView(slivers: agenda)),
          ],
        ),
      );
    }
    return CustomScrollView(
      slivers: [
        SliverPadding(
          // Keep the full seven-column grid within 390 dp phones.
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
          sliver: SliverToBoxAdapter(child: workspace),
        ),
        ...agenda.map(
          (s) => SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            sliver: s,
          ),
        ),
      ],
    );
  }

  /// Groups the page title, civil navigation and display controls. The same
  /// commands remain reachable when the toolbar wraps at large text sizes.
  Widget _controls(BuildContext context) {
    final theme = Theme.of(context);
    final date = nav.selected;
    final page = nav.visiblePage;
    final previous = nav.step(-1);
    final next = nav.step(1);
    final unit = _pageName(context, page);
    final calendar = PopupMenuButton<ScheduleCalendar>(
      tooltip: _calendarText(context, 'Display calendar', 'نوع تقویم'),
      enabled: !nav.busy,
      onSelected: (value) => nav.display(value, nav.page),
      itemBuilder: (context) => [
        for (final value in ScheduleCalendar.values)
          PopupMenuItem(
            value: value,
            enabled:
                nav.day >= value.firstDayNumber &&
                nav.day <= value.lastDayNumber,
            child: Text(_calendarName(context, value, menu: true)),
          ),
      ],
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(ZamaanDesign.radius),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              Text(_calendarName(context, nav.calendar)),
              const Icon(Icons.expand_more, size: 18),
            ],
          ),
        ),
      ),
    );
    final dateNavigation = Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        IconButton.outlined(
          tooltip: _calendarText(context, 'Previous $unit', '$unit قبل'),
          onPressed: previous == null
              ? null
              : () => nav.navigate(previous - nav.day),
          icon: const Icon(Icons.chevron_left),
        ),
        TextButton(
          style: TextButton.styleFrom(
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          onPressed: nav.today,
          child: Text(_calendarText(context, 'Today', 'امروز')),
        ),
        IconButton.outlined(
          tooltip: _calendarText(context, 'Next $unit', '$unit بعد'),
          onPressed: next == null ? null : () => nav.navigate(next - nav.day),
          icon: const Icon(Icons.chevron_right),
        ),
        IconButton.outlined(
          key: const ValueKey('calendar-jump-to-date'),
          tooltip: _calendarText(context, 'Jump to date', 'رفتن به تاریخ'),
          onPressed: nav.busy || nav.owner == null ? null : _jumpToDate,
          icon: const Icon(Icons.event_outlined),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final title = Semantics(
              header: true,
              child: Text(
                _monthHeading(context, date, nav.calendar),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            );
            // Keep the title and calendar selector from competing for width
            // when a translated title or accessibility scaling needs two lines.
            return constraints.maxWidth <
                    290 * MediaQuery.textScalerOf(context).scale(1)
                ? Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [title, calendar],
                  )
                : Row(
                    children: [
                      Expanded(child: title),
                      const SizedBox(width: 8),
                      calendar,
                    ],
                  );
          },
        ),
        const SizedBox(height: 8),
        dateNavigation,
        if (nav.advanced) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final value in [
                CalendarPage.day,
                CalendarPage.week,
                CalendarPage.calendar,
                CalendarPage.agenda,
              ])
                ChoiceChip(
                  label: Text(_pageName(context, value)),
                  selected: page == value,
                  onSelected: nav.busy
                      ? null
                      : (_) => nav.display(nav.preferredCalendar, value),
                ),
              IconButton(
                tooltip: _calendarText(
                  context,
                  'Organization filters',
                  'فیلترهای سازمان‌دهی',
                ),
                isSelected:
                    nav.filters != (project: null, category: null, tag: null),
                onPressed: () =>
                    _openFilters(context, nav, widget.createOrganizations),
                icon: const Icon(Icons.filter_list),
              ),
              IconButton(
                tooltip: nav.descending
                    ? _calendarText(
                        context,
                        'Sort ascending',
                        'مرتب‌سازی صعودی',
                      )
                    : _calendarText(
                        context,
                        'Sort descending',
                        'مرتب‌سازی نزولی',
                      ),
                onPressed: () => nav.sortDescending(!nav.descending),
                icon: Icon(
                  nav.descending ? Icons.arrow_upward : Icons.arrow_downward,
                ),
              ),
            ],
          ),
        ],
        if (!nav.advanced && page == CalendarPage.day)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: nav.restoreWindow,
              child: Text(
                _calendarText(context, 'Return to month', 'بازگشت به ماه'),
              ),
            ),
          ),
        if (nav.calendar != nav.preferredCalendar)
          Text(
            _calendarText(
              context,
              'Selected date is outside the preferred calendar. Gregorian is shown without moving the date.',
              'تاریخ انتخاب‌شده خارج از محدودهٔ تقویم دلخواه است. تاریخ بدون جابه‌جایی به‌صورت میلادی نمایش داده می‌شود.',
            ),
          ),
        if (nav.preferenceError case final error?) ...[
          Text(_calendarText(context, error, 'تنظیم تقویم در دسترس نیست.')),
          TextButton(
            onPressed: nav.retryPreferences,
            child: Text(
              _calendarText(
                context,
                'Reload calendar preference',
                'بارگیری دوبارهٔ تنظیم تقویم',
              ),
            ),
          ),
        ],
        if (nav.preferences?.error case final error?) ...[
          Text(
            _calendarText(context, error, 'تنظیم حالت نمایش در دسترس نیست.'),
          ),
          TextButton(
            onPressed: nav.preferences!.retry,
            child: Text(
              _calendarText(
                context,
                'Reload display mode',
                'بارگیری دوبارهٔ حالت نمایش',
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Opens the existing calendar-specific picker and applies only a civil
  /// selection. The selected display mode and stored preferences stay intact.
  Future<void> _jumpToDate() async {
    final owner = nav.owner;
    final calendar = nav.calendar;
    final day = historyLocalDay(nav.day);
    // Keep an open picker from updating a replacement profile, even if the
    // original profile is selected again before the dialog closes.
    var revoked = false;
    void observeOwner() => revoked |= nav.owner != owner;
    final navigation = nav;
    navigation.addListener(observeOwner);
    try {
      final selected = await showHistoryRange(
        context,
        current: DateTimeRange(start: day, end: day),
        jalali: calendar == ScheduleCalendar.jalali,
        singleDay: true,
      );
      if (!mounted || revoked || selected == null || nav.calendar != calendar) {
        return;
      }
      final ordinal = _ordinal(selected.start);
      nav.select(calendar.dateFromDayNumber(ordinal));
    } finally {
      navigation.removeListener(observeOwner);
    }
  }

  /// Verifies the captured row and definition against the still-current
  /// calendar snapshot, profile and visible day. Never substitutes a revision.
  bool _currentRow(
    CalendarRows snapshot,
    ScheduleOccurrence row,
    CalendarSource source,
    ScheduleDefinition definition,
  ) =>
      mounted &&
      identical(cubit.state, snapshot) &&
      row.original != null &&
      definition.id == row.scheduleId &&
      definition.target == source.target &&
      definition.ownerId == nav.owner &&
      definition.ownerId == widget.identity.userId &&
      (nav.visiblePage == CalendarPage.agenda || _covers(row, nav.day));

  /// Resolves only the route's initial scope, not edit eligibility. An exact
  /// once-only or frozen segment opens whole-only. Unknown context retains
  /// the original cut so the editor can report its own typed failure.
  Future<String?> _seriesCut(
    ScheduleDefinition definition,
    ScheduleOccurrence row,
  ) async {
    try {
      final result = await widget.edits.repository.segmentsFor(definition);
      return result.fold<String?>((_) => row.id, (segments) {
        final matches = segments
            .where((segment) => segment.contains(row.original!))
            .toList();
        if (matches.length != 1) return row.id;
        final segment = matches.single;
        final effective = segment.definition;
        if (effective.id != definition.id ||
            effective.ownerId != definition.ownerId ||
            effective.target != definition.target ||
            effective.revision > definition.revision ||
            effective.rule.time.shape == ScheduleShape.legacy) {
          return row.id;
        }
        return segment.historical || effective.rule.frequency == null
            ? null
            : row.id;
      });
    } catch (_) {
      // A read failure is not permission to invent a cut or a replacement
      // revision. Let the existing route perform its own authoritative reads.
      return row.id;
    }
  }

  /// Opens one sibling edit route from the captured structured calendar row.
  /// Both actions share the same latch, ownership checks and return behavior.
  /// The editor inherits workspace preferences and reminders. Persistence
  /// streams alone update the calendar after the editor's checked commands.
  Future<void> _openRowEditor(
    CalendarRows snapshot,
    ScheduleOccurrence row, {
    required bool series,
  }) async {
    if (!mounted || _editorOpen) return;
    final source = snapshot.sources[row.scheduleId];
    final definition = source?.definition;
    if (source == null ||
        definition == null ||
        !_currentRow(snapshot, row, source, definition) ||
        (series && definition.rule.time.shape == ScheduleShape.legacy)) {
      return;
    }

    final edits = widget.edits;
    final identity = widget.identity;
    final clock = nav.clock;
    final owner = definition.ownerId;
    final displayCalendar = nav.calendar;
    _editorOpen = true;
    // Cover the async scope read and the interval before the editor subscribes.
    // Even an away-and-back profile transition permanently revokes this push.
    var revoked = false;
    StreamSubscription<Object?>? guard;
    try {
      if (series) {
        guard = identity.userChanges.listen(
          (user) {
            if (user?.id != owner) revoked = true;
          },
          onError: (Object _) => revoked = true,
          onDone: () => revoked = true,
        );
      }
      final cut = series ? await _seriesCut(definition, row) : row.id;
      if (!mounted ||
          revoked ||
          !_currentRow(snapshot, row, source, definition)) {
        return;
      }
      // Cache the first route widget so subsequent route rebuilds do not
      // replace an already-mounted editor; it owns profile revocation.
      Widget? seriesPage;
      await workspaceNavigator(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (routeContext) {
            if (series) {
              if (seriesPage case final page?) return page;
              if (revoked || identity.userId != owner) {
                return seriesPage = Scaffold(
                  appBar: AppBar(
                    title: Text(ScheduleText.editSeries.of(routeContext)),
                  ),
                  body: Center(
                    child: Text(
                      scheduleCopy(
                        routeContext,
                        'Profile changed. Close and reopen the editor.',
                        'نمایه تغییر کرد. ویرایشگر را ببندید و دوباره باز کنید.',
                      ),
                    ),
                  ),
                );
              }
              return seriesPage = SeriesEditor(
                edits: edits,
                schedule: definition,
                occurrenceId: cut,
                identity: identity,
                clock: clock,
              );
            }
            return OccurrenceEditor(
              edits: edits,
              schedule: definition,
              occurrenceId: row.id,
              title: source.title,
              identity: identity,
              clock: clock,
              displayCalendar: displayCalendar,
            );
          },
        ),
      );
    } finally {
      if (guard != null) unawaited(guard.cancel());
      // Never infer success from a pop result, refresh explicitly or patch rows
      // optimistically. The committed streams cover Done and Back alike.
      _editorOpen = false;
    }
  }

  /// Opens an exact activity context below the workspace's regional scopes.
  /// A captured row cannot silently turn into another occurrence or profile.
  Future<void> _openActivity(
    CalendarRows snapshot,
    ScheduleOccurrence row,
  ) async {
    final source = snapshot.sources[row.scheduleId];
    final definition = source?.definition;
    final builder = widget.activityBuilder;
    final authority = widget.activityAuthority;
    if (_editorOpen ||
        builder == null ||
        authority == null ||
        source == null ||
        definition == null ||
        !_currentRow(snapshot, row, source, definition)) {
      return;
    }
    final start = row.startsAt?.toLocal();
    final end = row.placement.endsAt?.toLocal();
    final day = start == null ? row.placement.civilDay! : _ordinal(start);
    final displayCalendar =
        day < nav.calendar.firstDayNumber || day > nav.calendar.lastDayNumber
        ? ScheduleCalendar.gregorian
        : nav.calendar;
    final date = _civilLabel(context, displayCalendar.dateFromDayNumber(day));
    // Render the exclusive end in the same display calendar without changing
    // either UTC boundary or interpreting floating ordinals as instants.
    String endLabel(DateTime instant) {
      final ordinal = _ordinal(instant);
      final calendar =
          ordinal < nav.calendar.firstDayNumber ||
              ordinal > nav.calendar.lastDayNumber
          ? ScheduleCalendar.gregorian
          : nav.calendar;
      return '${scheduleDateLabel(context, calendar.dateFromDayNumber(ordinal), calendar)} ${TimeOfDay.fromDateTime(instant).format(context)}';
    }

    final timing = start == null
        ? scheduleCopy(context, 'All day', 'تمام روز')
        : '${TimeOfDay.fromDateTime(start).format(context)}${end == null || end == start ? '' : ' – ${endLabel(end)}'}';
    _editorOpen = true;
    OccurrenceActivitySelection? selection;
    var revoked = false;
    final guard = widget.identity.userChanges.listen(
      (user) {
        if (user?.id != definition.ownerId) revoked = true;
      },
      onError: (Object _) {
        revoked = true;
      },
      onDone: () {
        revoked = true;
      },
    );
    try {
      // Capture the durable exception version at route entry. A moved or
      // restored slot cannot acquire a newer token from an old open page.
      final result = await widget.edits.repository.occurrenceForEdit(
        definition,
        row.id,
      );
      if (!mounted ||
          revoked ||
          !_currentRow(snapshot, row, source, definition)) {
        return;
      }
      final observed = result.fold<OccurrenceEditState?>(
        (_) => null,
        (value) => value,
      );
      if (observed == null ||
          observed.occurrence != row ||
          observed.occurrence.moved != row.moved ||
          (observed.exception != null &&
              observed.exception!.destination == null)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              scheduleCopy(
                context,
                'Occurrence changed. Select it again.',
                'رخداد تغییر کرد. دوباره آن را انتخاب کنید.',
              ),
            ),
          ),
        );
        return;
      }
      final captured = OccurrenceActivitySelection(
        repository: widget.edits.repository,
        authority: authority,
        identity: widget.identity,
        observed: observed,
        label:
            '${source.title} · $date (${scheduleCalendarName(context, displayCalendar)}) · $timing · ${scheduleExecutionName(context, row.state)}${row.moved ? ' · ${scheduleCopy(context, 'Moved', 'جابه‌جاشده')}' : ''}',
      );
      selection = captured;
      if (!captured.current) return;
      await workspaceNavigator(
        context,
      ).push<void>(MaterialPageRoute<void>(builder: (_) => builder(captured)));
    } finally {
      unawaited(guard.cancel());
      selection?.dispose();
      _editorOpen = false;
    }
  }

  /// Opens a separate recovery query even if normal materialization failed.
  /// Captures the selected day and filters and retains the workspace scopes.
  Future<void> _openSkipped() async {
    final owner = nav.owner;
    if (!mounted ||
        _editorOpen ||
        owner == null ||
        owner != widget.identity.userId) {
      return;
    }
    final day = nav.day;
    final calendar = nav.calendar;
    final dateLabel = scheduleDateLabel(context, nav.selected, calendar);
    final filters = nav.filters;
    final identity = widget.identity;
    final edits = widget.edits;
    final clock = nav.clock;
    final repository = cubit.repository;
    _editorOpen = true;
    // Cover the transition before the new route's own identity listener mounts.
    var revoked = false;
    final guard = identity.userChanges.listen(
      (user) {
        if (user?.id != owner) revoked = true;
      },
      onError: (Object _) => revoked = true,
      onDone: () => revoked = true,
    );
    try {
      await workspaceNavigator(context).push<void>(
        MaterialPageRoute<void>(
          builder: (routeContext) {
            if (revoked || identity.userId != owner) {
              return Scaffold(
                appBar: AppBar(
                  title: Text(ScheduleText.skipped.of(routeContext)),
                ),
                body: Center(
                  child: Text(
                    scheduleCopy(
                      routeContext,
                      'Profile changed. Close recovery and reopen it.',
                      'نمایه تغییر کرد. صفحهٔ بازیابی را ببندید و دوباره باز کنید.',
                    ),
                  ),
                ),
              );
            }
            return SkippedOccurrencesView(
              repository: repository,
              edits: edits,
              identity: identity,
              ownerId: owner,
              day: day,
              calendar: calendar,
              dateLabel: dateLabel,
              filters: filters,
              clock: clock,
            );
          },
        ),
      );
    } finally {
      unawaited(guard.cancel());
      // Normal calendar subscriptions remain the only placement authority.
      _editorOpen = false;
    }
  }

  /// Presents an unavailable query before the date matrix, including when
  /// the agenda sliver has not been materialized in a compact viewport.
  /// Recovery still delegates to the existing refresh and narrowing commands.
  Widget _failureNotice(BuildContext context, CalendarFailure failure) =>
      Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                _calendarText(
                  context,
                  'Calendar unavailable',
                  'تقویم در دسترس نیست',
                ),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Text(
              scheduleCopy(
                context,
                failure.message,
                'بارگیری رخدادهای تقویم ممکن نیست.',
              ),
            ),
            Wrap(
              children: [
                TextButton(
                  onPressed: cubit.refresh,
                  child: Text(_calendarText(context, 'Retry', 'تلاش دوباره')),
                ),
                if (nav.span > 1)
                  TextButton(
                    onPressed: nav.narrow,
                    child: Text(
                      _calendarText(
                        context,
                        'Load selected day',
                        'بارگیری روز انتخاب‌شده',
                      ),
                    ),
                  ),
              ],
            ),
            const Divider(),
          ],
        ),
      );

  /// A selected day includes carry-in ranges; agenda shows each window row once.
  /// Cards keep the repository's existing order and are built lazily.
  /// [pinHeader] keeps the date and controls visible in the desktop pane.
  List<Widget> _agenda(
    BuildContext context,
    CalendarResult state,
    Map<String, ReminderMarker> markers,
    bool markerFailure, {
    required bool pinHeader,
  }) {
    final theme = Theme.of(context);
    final all = nav.visiblePage == CalendarPage.agenda;
    final today = nav.day == _ordinal(nav.clock());
    final heading = all
        ? _calendarText(context, 'Week agenda', 'برنامهٔ هفته')
        : today
        ? _calendarText(context, 'Today’s agenda', 'برنامهٔ امروز')
        : _calendarText(context, 'Selected day', 'روز انتخاب‌شده');
    final rows = state is CalendarRows
        ? state
              .ordered(nav)
              .where((row) => all || _covers(row, nav.day))
              .toList()
        : const <ScheduleOccurrence>[];
    final date = _civilLabel(context, nav.selected);
    final period = all
        ? '$date – ${_civilLabel(context, nav.calendar.dateFromDayNumber(nav.first + nav.span - 1))}'
        : date;
    final filtered = nav.filters != (project: null, category: null, tag: null);
    final header = EditorSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    heading,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (state is CalendarRows) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: _CalendarBadge(
                      text: _occurrenceCount(context, rows.length),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            period,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              if (nav.visiblePage != CalendarPage.day) ...[
                IconButton(
                  tooltip: _calendarText(context, 'Previous day', 'روز قبل'),
                  onPressed: nav.day > nav.calendar.firstDayNumber
                      ? () => nav.navigate(-1)
                      : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                IconButton(
                  tooltip: _calendarText(context, 'Next day', 'روز بعد'),
                  onPressed: nav.day < nav.calendar.lastDayNumber
                      ? () => nav.navigate(1)
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
              // Skipped rows stay reachable without entering normal day counts.
              TextButton.icon(
                onPressed: nav.owner == null
                    ? null
                    : () => unawaited(_openSkipped()),
                icon: const Icon(Icons.history, size: 20),
                label: Text(
                  _calendarText(
                    context,
                    'Skipped occurrences',
                    'رخدادهای ردشده',
                  ),
                ),
              ),
            ],
          ),
          if (markerFailure) Text(ReminderText.markerFailed.of(context)),
          if (state is CalendarLoading)
            LinearProgressIndicator(
              semanticsLabel: _calendarText(
                context,
                'Loading occurrences',
                'در حال بارگیری رخدادها',
              ),
            ),
          if (state is CalendarRows && rows.isEmpty) ...[
            const Divider(),
            Text(
              filtered
                  ? _calendarText(
                      context,
                      'No matching occurrences',
                      'رخداد مطابق فیلترها پیدا نشد',
                    )
                  : _calendarText(
                      context,
                      'No occurrences',
                      'رخدادی ثبت نشده است',
                    ),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (filtered)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () =>
                      nav.filter((project: null, category: null, tag: null)),
                  child: Text(
                    _calendarText(context, 'Clear filters', 'پاک کردن فیلترها'),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
    return [
      if (pinHeader)
        PinnedHeaderSliver(
          child: ColoredBox(
            color: theme.scaffoldBackgroundColor,
            child: header,
          ),
        )
      else
        SliverToBoxAdapter(child: header),
      if (state is CalendarRows)
        SliverList.builder(
          itemCount: rows.length,
          itemBuilder: (context, index) {
            final row = rows[index];
            final source = state.sources[row.scheduleId]!;
            final structured =
                source.definition != null && row.original != null;
            return _OccurrenceTile(
              key: ValueKey(('calendar-row', row.id)),
              row: row,
              source: source,
              nav: nav,
              showDate: all,
              reminder: markers[row.id],
              onOpen: structured
                  ? () => unawaited(_openRowEditor(state, row, series: false))
                  : null,
              onEditSeries:
                  structured &&
                      source.definition!.rule.time.shape != ScheduleShape.legacy
                  ? () => unawaited(_openRowEditor(state, row, series: true))
                  : null,
              onActivity: structured && widget.activityBuilder != null
                  ? () => unawaited(_openActivity(state, row))
                  : null,
            );
          },
        ),
      const SliverToBoxAdapter(child: SizedBox(height: 24)),
    ];
  }
}
