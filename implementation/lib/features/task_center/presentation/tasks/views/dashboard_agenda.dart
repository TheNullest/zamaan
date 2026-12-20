import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';

import '../../../domain/entities/schedule/recurrence_rule.dart';
import '../../../domain/entities/schedule/schedule_definition.dart';
import '../../calendar/calendar_cubit.dart';

/// Translates dashboard copy using the routed app locale.
String dashboardText(BuildContext context, String english, String persian) =>
    Localizations.maybeLocaleOf(context)?.languageCode == 'fa'
    ? persian
    : english;

/// Shows a read-only preview of effective placements in the calendar's next
/// seven civil days. The calendar route remains the entry point for editing.
class DashboardAgenda extends StatefulWidget {
  /// [createCalendar] supplies a new worker with a seven-day explicit window.
  /// The preview owns that worker and closes it when removed.
  const DashboardAgenda({super.key, required this.createCalendar});

  /// Factory supplied by the workspace composition boundary.
  final CalendarCubit Function() createCalendar;

  /// Creates the projection and civil-day refresh lifecycle.
  @override
  State<DashboardAgenda> createState() => _DashboardAgendaState();
}

/// Owns the short calendar projection only while the dashboard is visible.
class _DashboardAgendaState extends State<DashboardAgenda> {
  /// Shares the calendar query engine with the full calendar route.
  late final CalendarCubit _calendar;

  /// Refreshes local boundaries if the user resumes after travel or sleep.
  late final AppLifecycleListener _lifecycle;

  /// Rolls the preview over at the next local midnight while mounted.
  Timer? _midnight;

  /// Updates missed labels within the current window without query writes.
  Timer? _missedRefresh;

  /// Starts the date refresh lifecycle alongside the projection.
  @override
  void initState() {
    super.initState();
    _calendar = widget.createCalendar();
    _lifecycle = AppLifecycleListener(onResume: _refreshToday);
    _scheduleMidnight();
    _missedRefresh = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  /// Updates the window from the local clock, including same-day zone changes.
  void _refreshToday() {
    final previousDay = _calendar.navigation.day;
    _calendar.navigation.today();
    if (previousDay == _calendar.navigation.day) _calendar.refresh();
    _scheduleMidnight();
  }

  /// Uses the next civil midnight so DST changes do not cause daily drift.
  void _scheduleMidnight() {
    _midnight?.cancel();
    final now = _calendar.navigation.clock().toLocal();
    final next = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(next.difference(now), _refreshToday);
  }

  /// Cancels local callbacks and releases the worker, which drains its query.
  @override
  void dispose() {
    _midnight?.cancel();
    _missedRefresh?.cancel();
    _lifecycle.dispose();
    unawaited(_calendar.close());
    super.dispose();
  }

  /// Finds the displayed civil date. Timed placements use device local time
  /// while floating placements keep their stored day without a time zone.
  int _displayDay(ScheduleOccurrence occurrence) {
    final start = occurrence.startsAt?.toLocal();
    return start == null
        ? occurrence.placement.civilDay!
        : CivilDate(
            start.year,
            start.month,
            start.day,
          ).dayNumber(ScheduleCalendar.gregorian);
  }

  /// Formats the displayed date using the profile calendar where supported.
  String _dateLabel(BuildContext context, int ordinal) {
    final calendar = _calendar.navigation.calendar;
    final material = MaterialLocalizations.of(context);
    if (calendar == ScheduleCalendar.jalali &&
        ordinal >= calendar.firstDayNumber &&
        ordinal <= calendar.lastDayNumber) {
      final date = calendar.dateFromDayNumber(ordinal);
      // Format digits independently to avoid thousands separators in the
      // year. The LTR isolate preserves year/month/day inside Persian copy.
      final digits = date.coordinate.replaceAllMapped(
        RegExp(r'[0-9]'),
        (match) => material.formatDecimal(int.parse(match[0]!)),
      );
      return '\u2066$digits\u2069';
    }
    final date = ScheduleCalendar.gregorian.dateFromDayNumber(ordinal);
    return material.formatMediumDate(DateTime(date.year, date.month, date.day));
  }

  /// Presents bounded Today and Upcoming groups. The calendar shortcut opens
  /// the full agenda and retains access to every occurrence.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return EditorSection(
      child: ListenableBuilder(
        listenable: _calendar.navigation,
        builder: (context, _) => BlocBuilder<CalendarCubit, CalendarResult>(
          bloc: _calendar,
          builder: (context, result) {
            final today = _calendar.navigation.day;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              dashboardText(
                                context,
                                'Schedule',
                                'برنامهٔ زمانی',
                              ),
                              style: theme.textTheme.titleLarge,
                            ),
                          ),
                          Text(_dateLabel(context, today), style: textStyle),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      onPressed: () => context.go(RoutePaths.calendar),
                      tooltip: dashboardText(
                        context,
                        'Open calendar',
                        'باز کردن تقویم',
                      ),
                      color: theme.colorScheme.secondary,
                      icon: const Icon(Icons.calendar_today_outlined, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                switch (result) {
                  CalendarLoading() => Text(
                    dashboardText(
                      context,
                      'Loading schedule…',
                      'در حال بارگیری برنامهٔ زمانی…',
                    ),
                    style: textStyle,
                  ),
                  CalendarFailure() => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dashboardText(
                          context,
                          'Unable to load the schedule.',
                          'بارگیری برنامهٔ زمانی ممکن نیست.',
                        ),
                      ),
                      TextButton(
                        onPressed: _calendar.refresh,
                        child: Text(
                          dashboardText(
                            context,
                            'Retry schedule',
                            'تلاش دوباره',
                          ),
                        ),
                      ),
                    ],
                  ),
                  CalendarRows() => _buildGroups(
                    context,
                    result,
                    today,
                    textStyle,
                  ),
                },
              ],
            );
          },
        ),
      ),
    );
  }

  /// Shows actionable placements before missed and closed work today. Uses
  /// one clock sample and the occurrence's own missed rule for the entire view.
  Widget _buildGroups(
    BuildContext context,
    CalendarRows result,
    int today,
    TextStyle? muted,
  ) {
    final now = _calendar.navigation.clock();
    final rows = [
      for (final occurrence in result.rows)
        if (result.sources[occurrence.scheduleId] case final source?)
          (
            row: occurrence,
            title: source.title,
            day: _displayDay(occurrence),
            missed: occurrence.isMissedAt(now),
          ),
    ];
    final todayEntries = rows.where((entry) => entry.day == today);
    // Keep the repository's placement order within each status group.
    final todayRows = [
      ...todayEntries.where(
        (entry) =>
            entry.row.state == ScheduledOccurrenceState.planned &&
            !entry.missed,
      ),
      ...todayEntries.where((entry) => entry.missed),
      ...todayEntries.where(
        (entry) => entry.row.state != ScheduledOccurrenceState.planned,
      ),
    ];
    final upcoming = rows
        .where(
          (entry) =>
              entry.day > today &&
              entry.row.state == ScheduledOccurrenceState.planned,
        )
        .toList();
    // Floating and timed placements use different storage columns. Preserve
    // the query order for ties while sorting the combined civil days.
    final orderedUpcoming = upcoming.indexed.toList()
      ..sort((a, b) {
        final byDay = a.$2.day.compareTo(b.$2.day);
        return byDay == 0 ? a.$1.compareTo(b.$1) : byDay;
      });
    const previewLimit = 3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (label, entries, empty) in [
          (
            dashboardText(context, 'Today', 'امروز'),
            todayRows,
            dashboardText(
              context,
              'Nothing scheduled today.',
              'برای امروز برنامه‌ای ثبت نشده است.',
            ),
          ),
          (
            dashboardText(
              context,
              'Upcoming · next 6 days',
              'پیش رو · ۶ روز آینده',
            ),
            orderedUpcoming.map((entry) => entry.$2).toList(),
            dashboardText(
              context,
              'Nothing scheduled in the next 6 days.',
              'برای ۶ روز آینده برنامه‌ای ثبت نشده است.',
            ),
          ),
        ]) ...[
          const Divider(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(label, style: Theme.of(context).textTheme.titleSmall),
          ),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(empty, style: muted),
            ),
          for (final entry in entries.take(previewLimit))
            ListTile(
              contentPadding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              dense: true,
              leading: Icon(
                entry.row.state == ScheduledOccurrenceState.completed
                    ? Icons.check_circle_outline
                    : Icons.event_outlined,
                size: 20,
              ),
              title: Text(
                entry.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                [
                  if (entry.day != today) _dateLabel(context, entry.day),
                  _placementTime(context, entry.row),
                  if (entry.row.state == ScheduledOccurrenceState.completed)
                    dashboardText(context, 'Completed', 'انجام‌شده'),
                  if (entry.row.state == ScheduledOccurrenceState.cancelled)
                    dashboardText(context, 'Cancelled', 'لغوشده'),
                  if (entry.missed)
                    dashboardText(context, 'Missed', 'ازدست‌رفته'),
                ].join(' · '),
              ),
            ),
          if (entries.length > previewLimit)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => context.go(RoutePaths.calendar),
                child: Text(
                  dashboardText(
                    context,
                    'View more in Calendar',
                    'دیدن موارد بیشتر در تقویم',
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }

  /// Formats the placement's actual endpoints. Floating placements keep
  /// their civil-day label and do not acquire a time of day.
  String _placementTime(BuildContext context, ScheduleOccurrence row) {
    final start = row.startsAt;
    if (start == null) return dashboardText(context, 'All day', 'تمام روز');
    final first = TimeOfDay.fromDateTime(start.toLocal()).format(context);
    final end = row.placement.endsAt;
    if (end == null) return first;
    final localEnd = end.toLocal();
    final last = TimeOfDay.fromDateTime(localEnd).format(context);
    final endDay = CivilDate(
      localEnd.year,
      localEnd.month,
      localEnd.day,
    ).dayNumber(ScheduleCalendar.gregorian);
    return endDay == _displayDay(row)
        ? '$first – $last'
        : '$first – ${_dateLabel(context, endDay)} $last';
  }
}
