import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';

import '../../../../reminders/application/reminder_contracts.dart';
import '../../../../reminders/presentation/reminder_scope.dart';
import '../../../../reminders/presentation/reminder_text.dart';
import '../../../domain/entities/schedule/recurrence_rule.dart';
import '../../../domain/entities/schedule/schedule_definition.dart';
import '../../../domain/entities/schedule/schedule_edit.dart';
import '../../../domain/repositories/occurrence_activity_authority.dart';
import '../../../domain/repositories/schedule_repository.dart';
import '../../../domain/usecases/schedule/schedule_edits.dart';
import '../../organization/organization_cubit.dart';
import '../../activity/occurrence_activity_selection.dart';
import '../../scheduling/occurrence_editor.dart';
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
  }

  /// Stop platform callbacks before closing the worker.
  @override
  void dispose() {
    lifecycle.dispose();
    unawaited(cubit.close());
    super.dispose();
  }

  /// Observe both navigation-only changes and committed query snapshots.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const MainTabAppBar(title: 'Calendar'),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: nav,
        builder: (context, _) => BlocBuilder<CalendarCubit, CalendarResult>(
          bloc: cubit,
          builder: (context, state) => Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                // The calendar has two independent content panes on desktop.
                maxWidth: 1440,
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
    final agenda = _agenda(context, state, markers, markerFailure);
    // The split decision uses the usable width, not the outer window.
    if (width - 2 * ZamaanDesign.space >=
        ZamaanDesign.splitWidth * MediaQuery.textScalerOf(context).scale(1)) {
      return Padding(
        padding: const EdgeInsets.all(16),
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
            padding: const EdgeInsets.symmetric(horizontal: 12),
            sliver: s,
          ),
        ),
      ],
    );
  }

  /// Page controls change navigation only; month steps use actual month lengths.
  Widget _controls(BuildContext context) {
    final date = nav.selected;
    final page = nav.visiblePage;
    final unit = _pageName(page);
    final previous = nav.step(-1);
    final next = nav.step(1);
    final months = nav.calendar == ScheduleCalendar.jalali
        ? _jalaliMonths
        : _gregorianMonths;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${months[date.month - 1]} ${date.year}',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IconButton(
              tooltip: 'Previous $unit',
              onPressed: previous == null
                  ? null
                  : () => nav.navigate(previous - nav.day),
              icon: const Icon(Icons.chevron_left),
            ),
            TextButton(onPressed: nav.today, child: const Text('Today')),
            IconButton(
              tooltip: 'Next $unit',
              onPressed: next == null
                  ? null
                  : () => nav.navigate(next - nav.day),
              icon: const Icon(Icons.chevron_right),
            ),
            PopupMenuButton<ScheduleCalendar>(
              tooltip: 'Display calendar',
              enabled: !nav.busy,
              onSelected: (c) => nav.display(c, nav.page),
              itemBuilder: (_) => [
                for (final c in ScheduleCalendar.values)
                  PopupMenuItem(
                    value: c,
                    enabled:
                        nav.day >= c.firstDayNumber &&
                        nav.day <= c.lastDayNumber,
                    child: Text(c.name),
                  ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 14,
                ),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  children: [
                    Text(
                      nav.calendar == ScheduleCalendar.jalali
                          ? 'Jalali'
                          : 'Gregorian',
                    ),
                    // A Material icon avoids dependence on a font's arrow glyph.
                    const Icon(Icons.arrow_drop_down),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (nav.advanced)
          Wrap(
            spacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final p in [
                CalendarPage.day,
                CalendarPage.week,
                CalendarPage.calendar,
                CalendarPage.agenda,
              ])
                ChoiceChip(
                  label: Text(_pageName(p)),
                  selected: page == p,
                  onSelected: nav.busy
                      ? null
                      : (_) => nav.display(nav.calendar, p),
                ),
              IconButton(
                tooltip: 'Organization filters',
                isSelected:
                    nav.filters != (project: null, category: null, tag: null),
                onPressed: () =>
                    _openFilters(context, nav, widget.createOrganizations),
                icon: const Icon(Icons.filter_list),
              ),
              IconButton(
                tooltip: nav.descending ? 'Sort ascending' : 'Sort descending',
                onPressed: () => nav.sortDescending(!nav.descending),
                icon: Icon(
                  nav.descending ? Icons.arrow_upward : Icons.arrow_downward,
                ),
              ),
            ],
          ),
        if (!nav.advanced && page == CalendarPage.day)
          TextButton(
            onPressed: nav.restoreWindow,
            child: const Text('Return to month'),
          ),
        if (nav.preferenceError case final error?) ...[
          Text(error),
          TextButton(
            onPressed: nav.retryPreferences,
            child: const Text('Reload calendar preference'),
          ),
        ],
        if (nav.preferences?.error case final error?) ...[
          Text(error),
          TextButton(
            onPressed: nav.preferences!.retry,
            child: const Text('Reload display mode'),
          ),
        ],
      ],
    );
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
  /// The editor owns its Cubit; persistence streams alone update the calendar.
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
      await Navigator.of(context, rootNavigator: true).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) {
            if (series) {
              if (seriesPage case final page?) return page;
              if (revoked || identity.userId != owner) {
                return seriesPage = Scaffold(
                  appBar: AppBar(title: const Text('Edit series')),
                  body: const Center(
                    child: Text(
                      'Profile changed. Close and reopen the editor.',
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

  /// Opens the selected activity context without reusing the editing command.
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
    final date = displayCalendar.dateFromDayNumber(day).coordinate;
    // Render the exclusive end in the same display calendar without changing
    // either UTC boundary or interpreting floating ordinals as instants.
    String endLabel(DateTime instant) {
      final ordinal = _ordinal(instant);
      final calendar =
          ordinal < nav.calendar.firstDayNumber ||
              ordinal > nav.calendar.lastDayNumber
          ? ScheduleCalendar.gregorian
          : nav.calendar;
      return '${calendar.dateFromDayNumber(ordinal).coordinate} (${calendar.name}) ${TimeOfDay.fromDateTime(instant).format(context)}';
    }

    final timing = start == null
        ? 'All day'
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
          const SnackBar(content: Text('Occurrence changed. Select it again.')),
        );
        return;
      }
      final captured = OccurrenceActivitySelection(
        repository: widget.edits.repository,
        authority: authority,
        identity: widget.identity,
        observed: observed,
        label:
            '${source.title} · $date (${displayCalendar.name}) · $timing · ${row.state.name}${row.moved ? ' · Moved' : ''}',
      );
      selection = captured;
      if (!captured.current) return;
      await Navigator.of(
        context,
        rootNavigator: true,
      ).push<void>(MaterialPageRoute<void>(builder: (_) => builder(captured)));
    } finally {
      unawaited(guard.cancel());
      selection?.dispose();
      _editorOpen = false;
    }
  }

  /// Opens a separate recovery query even if normal materialization failed.
  /// Capture selected day and effective filters, not the wider calendar window.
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
    final dateLabel = '${nav.selected.coordinate} (${calendar.name})';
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
      await Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute<void>(
          builder: (_) {
            if (revoked || identity.userId != owner) {
              return Scaffold(
                appBar: AppBar(title: const Text('Skipped occurrences')),
                body: const Center(
                  child: Text('Profile changed. Close recovery and reopen it.'),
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
                'Calendar unavailable',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Text(failure.message),
            Wrap(
              children: [
                TextButton(
                  onPressed: cubit.refresh,
                  child: const Text('Retry'),
                ),
                if (nav.span > 1)
                  TextButton(
                    onPressed: nav.narrow,
                    child: const Text('Load selected day'),
                  ),
              ],
            ),
            const Divider(),
          ],
        ),
      );

  /// A selected day includes carry-in ranges; agenda shows each window row once.
  List<Widget> _agenda(
    BuildContext context,
    CalendarResult state,
    Map<String, ReminderMarker> markers,
    bool markerFailure,
  ) {
    final all = nav.visiblePage == CalendarPage.agenda;
    final heading = all ? 'Week agenda' : 'Selected day';
    final rows = state is CalendarRows
        ? state.ordered(nav).where((r) => all || _covers(r, nav.day)).toList()
        : const <ScheduleOccurrence>[];
    return [
      SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(heading, style: Theme.of(context).textTheme.titleLarge),
            if (markerFailure) Text(ReminderText.markerFailed.of(context)),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  all
                      ? '${nav.selected.coordinate} – ${nav.calendar.dateFromDayNumber(nav.first + nav.span - 1).coordinate}'
                      : nav.selected.coordinate,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (nav.visiblePage != CalendarPage.day) ...[
                  IconButton(
                    tooltip: 'Previous day',
                    onPressed: nav.day > nav.calendar.firstDayNumber
                        ? () => nav.navigate(-1)
                        : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  IconButton(
                    tooltip: 'Next day',
                    onPressed: nav.day < nav.calendar.lastDayNumber
                        ? () => nav.navigate(1)
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ],
            ),
            if (state is CalendarRows)
              Text(
                "${rows.length} ${rows.length == 1 ? 'occurrence' : 'occurrences'}",
                style: Theme.of(context).textTheme.bodySmall,
              ),
            // Available in both modes and on query failure. It does not
            // contribute a hidden row to agenda membership or day counts.
            TextButton.icon(
              onPressed: nav.owner == null
                  ? null
                  : () => unawaited(_openSkipped()),
              icon: const Icon(Icons.history),
              label: const Text('Skipped occurrences'),
            ),
            if (state is CalendarLoading)
              const LinearProgressIndicator(
                semanticsLabel: 'Loading occurrences',
              ),
            if (state is CalendarRows && rows.isEmpty)
              if (nav.filters !=
                  (project: null, category: null, tag: null)) ...[
                const Text('No matching occurrences'),
                TextButton(
                  onPressed: () =>
                      nav.filter((project: null, category: null, tag: null)),
                  child: const Text('Clear filters'),
                ),
              ] else
                const Text('No occurrences'),
          ],
        ),
      ),
      if (state is CalendarRows)
        SliverList.builder(
          itemCount: rows.length,
          itemBuilder: (context, index) {
            final row = rows[index];
            final source = state.sources[row.scheduleId]!;
            final tile = _OccurrenceTile(
              key: ValueKey(('calendar-row', row.id)),
              row: row,
              source: source,
              nav: nav,
              showDate: all,
              reminder: markers[row.id],
              onOpen: source.definition == null || row.original == null
                  ? null
                  : () => unawaited(_openRowEditor(state, row, series: false)),
              onEditSeries:
                  source.definition == null ||
                      row.original == null ||
                      source.definition!.rule.time.shape == ScheduleShape.legacy
                  ? null
                  : () => unawaited(_openRowEditor(state, row, series: true)),
            );
            if (widget.activityBuilder == null ||
                source.definition == null ||
                row.original == null) {
              return tile;
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tile,
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    key: ValueKey(('occurrence-activity', row.id)),
                    onPressed: () => unawaited(_openActivity(state, row)),
                    icon: const Icon(Icons.timer_outlined),
                    label: const Text('Occurrence activity'),
                  ),
                ),
              ],
            );
          },
        ),
      const SliverToBoxAdapter(child: SizedBox(height: 24)),
    ];
  }
}
