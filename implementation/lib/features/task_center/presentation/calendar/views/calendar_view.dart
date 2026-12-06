import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';

import '../../../domain/entities/schedule/recurrence_rule.dart';
import '../../../domain/entities/schedule/schedule_definition.dart';
import '../../../domain/repositories/schedule_repository.dart';
import '../../organization/organization_cubit.dart';
import '../calendar_cubit.dart';
import '../calendar_navigation.dart';

part 'calendar_cells.dart';
part 'calendar_filters.dart';

/// Read-only calendar branch; owns the E1 worker, never a second schedule store.
final class CalendarView extends StatefulWidget {
  /// Factories are resolved at the composition boundary. Filter options are
  /// observed only while the organization controls are open.
  const CalendarView({
    super.key,
    required this.createCubit,
    required this.createOrganizations,
  });

  /// Creates the owned calendar workflow.
  final CalendarCubit Function() createCubit;

  /// Creates an owner-scoped organization reader for the filter sheet.
  final OrganizationCubit Function() createOrganizations;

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
                maxWidth: ZamaanDesign.editorWidth,
              ),
              child: LayoutBuilder(
                builder: (context, box) =>
                    _workspace(context, state, box.maxWidth),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// Keep dense occurrence lists lazy on both sides of the layout breakpoint.
  Widget _workspace(BuildContext context, CalendarResult state, double width) {
    final workspace = EditorSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
    final agenda = _agenda(context, state);
    if (width >=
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
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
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
                child: Text(
                  nav.calendar == ScheduleCalendar.jalali
                      ? 'Jalali ▾'
                      : 'Gregorian ▾',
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

  /// A selected day includes carry-in ranges; agenda shows each window row once.
  List<Widget> _agenda(BuildContext context, CalendarResult state) {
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
            if (state is CalendarLoading)
              const LinearProgressIndicator(
                semanticsLabel: 'Loading occurrences',
              ),
            if (state is CalendarFailure) ...[
              Text(
                'Calendar unavailable',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(state.message),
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
            ],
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
            return _OccurrenceTile(
              key: ValueKey(row.id),
              row: row,
              source: state.sources[row.scheduleId]!,
              nav: nav,
              showDate: all,
            );
          },
        ),
      const SliverToBoxAdapter(child: SizedBox(height: 24)),
    ];
  }
}
