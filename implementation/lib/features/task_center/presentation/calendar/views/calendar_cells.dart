part of 'calendar_view.dart';

/// English month labels are presentation only, independent of rule locale.
const _gregorianMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Transliterated names keep Jalali coordinates readable before localization.
const _jalaliMonths = [
  'Farvardin',
  'Ordibehesht',
  'Khordad',
  'Tir',
  'Mordad',
  'Shahrivar',
  'Mehr',
  'Aban',
  'Azar',
  'Dey',
  'Bahman',
  'Esfand',
];

/// User-facing name of an E1-compatible persisted page.
String _pageName(CalendarPage p) =>
    p == CalendarPage.calendar ? 'month' : p.name;

/// Device-local calendar coordinate of an instant, not an elapsed-day count.
int _ordinal(DateTime instant) {
  final date = instant.toLocal();
  return CivilDate(
    date.year,
    date.month,
    date.day,
  ).dayNumber(ScheduleCalendar.gregorian);
}

/// Inclusive local-day interval touched by one effective placement. Subtract
/// one millisecond from a positive exclusive end before converting to local
/// coordinates, so a midnight end does not occupy the following day.
(int, int) _bounds(ScheduleOccurrence row) {
  final start = row.startsAt;
  if (start == null) return (row.placement.civilDay!, row.placement.civilDay!);
  final end = row.placement.endsAt;
  return (
    _ordinal(start),
    end != null && end.isAfter(start)
        ? _ordinal(end.subtract(const Duration(milliseconds: 1)))
        : _ordinal(start),
  );
}

/// Whether a selected civil day intersects an effective row, including legacy points.
bool _covers(ScheduleOccurrence row, int day) {
  final (start, end) = _bounds(row);
  return start <= day && day <= end;
}

/// Month/week matrix of real dates; blank gutters are not selectable dates.
class _DateGrid extends StatelessWidget {
  /// [nav] owns selection; [rows] are the current window's committed membership.
  const _DateGrid({required this.nav, required this.rows, required this.known});

  /// False while loading or failed: membership is unknown, not zero.
  final bool known;

  /// Coordinate transform and navigation commands.
  final CalendarNavigation nav;

  /// Snapshot used only to count visible indicators.
  final List<ScheduleOccurrence> rows;

  /// A difference array counts carry-in and multi-day rows in O(rows + days).
  /// Narrow panes scroll the date matrix to retain 48 dp targets and full date semantics.
  @override
  Widget build(BuildContext context) {
    final days = nav.span;
    final first = nav.first;
    // Capture today once for the complete grid; it is a civil day, not a slot.
    final today = _ordinal(nav.clock());
    final counts = List<int>.filled(days + 1, 0);
    for (final r in rows) {
      final (a, b) = _bounds(r);
      counts[(a - first).clamp(0, days)]++;
      counts[(b - first + 1).clamp(0, days)]--;
    }
    for (var i = 1; i < days; i++) {
      counts[i] += counts[i - 1];
    }
    final offset = nav.offset(first);
    final labels = nav.calendar == ScheduleCalendar.jalali
        ? ['Sa', 'Su', 'Mo', 'Tu', 'We', 'Th', 'Fr']
        : ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
    final theme = Theme.of(context);
    final grid = Column(
      children: [
        const Divider(),
        Row(
          children: [
            for (final label in labels)
              Expanded(
                child: Center(
                  child: Text(label, style: theme.textTheme.labelSmall),
                ),
              ),
          ],
        ),
        for (var week = 0; week * 7 < offset + days; week++)
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: _cell(context, week * 7 + col - offset, counts, today),
                ),
            ],
          ),
      ],
    );
    // Seven dates must each retain a 48 dp touch target. The usual phone
    // layout fits without scrolling; a genuinely narrow pane can scroll only
    // the date matrix, leaving navigation and the agenda in the vertical pane.
    return LayoutBuilder(
      builder: (context, constraints) {
        const minimumGridWidth = 7 * 48.0;
        if (constraints.maxWidth >= minimumGridWidth) {
          return grid;
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Scroll horizontally to see all dates',
              style: theme.textTheme.bodySmall,
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(width: minimumGridWidth, child: grid),
            ),
          ],
        );
      },
    );
  }

  /// Material ink supplies keyboard activation, focus and pointer feedback.
  /// [today] marks the current civil date independently of selection.
  Widget _cell(BuildContext context, int index, List<int> counts, int today) {
    if (index < 0 || index >= nav.span) return const SizedBox.shrink();
    final ordinal = nav.first + index;
    final date = nav.calendar.dateFromDayNumber(ordinal);
    final selected = ordinal == nav.day;
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      value: ordinal == today ? 'Today' : null,
      label: known
          ? '${date.coordinate}, ${counts[index]} occurrences'
          : date.coordinate,
      child: Material(
        color: selected ? scheme.primary : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: ordinal == today
              ? BorderSide(
                  color: selected ? scheme.onPrimary : scheme.secondary,
                )
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => nav.select(date),
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${date.day}',
                    style: TextStyle(
                      color: selected ? scheme.onPrimary : scheme.onSurface,
                    ),
                  ),
                  if (nav.visiblePage == CalendarPage.week && known)
                    Text(
                      '${counts[index]}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: selected ? scheme.onPrimary : scheme.secondary,
                      ),
                    )
                  else
                    SizedBox(
                      height: 6,
                      child: counts[index] == 0
                          ? null
                          : Center(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: selected
                                      ? scheme.onPrimary
                                      : scheme.secondary,
                                ),
                                child: const SizedBox.square(dimension: 5),
                              ),
                            ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Four local six-hour bands summarize timed occupancy, including carry-ins.
/// Row identities stay separate in the adjacent list even when times overlap.
class _DayProfile extends StatelessWidget {
  /// [rows] are the complete single-day result of the shared worker.
  const _DayProfile({required this.nav, required this.rows});

  /// Selected ordinal; Gregorian components are used only for device boundaries.
  final CalendarNavigation nav;

  /// Snapshot from which the four intersection counts are derived.
  final List<ScheduleOccurrence> rows;

  /// Build each civil boundary independently so DST days need not last 24h.
  @override
  Widget build(BuildContext context) {
    final date = ScheduleCalendar.gregorian.dateFromDayNumber(nav.day);
    final counts = <int>[];
    for (var hour = 0; hour < 24; hour += 6) {
      final start = DateTime(date.year, date.month, date.day, hour);
      final end = DateTime(date.year, date.month, date.day, hour + 6);
      counts.add(
        rows.where((row) {
          final at = row.startsAt;
          if (at == null || !at.isBefore(end)) return false;
          final until = row.placement.endsAt;
          return until == null || until == at
              ? !at.isBefore(start)
              : until.isAfter(start);
        }).length,
      );
    }
    final peak = counts.fold(1, (a, b) => a > b ? a : b);
    const labels = ['00:00–06:00', '06:00–12:00', '12:00–18:00', '18:00–24:00'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        Text(
          'Timed occurrences',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        for (var i = 0; i < counts.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${labels[i]}  ·  ${counts[i]}'),
                LinearProgressIndicator(
                  value: counts[i] / peak,
                  semanticsLabel:
                      '${counts[i]} timed occurrences, ${labels[i]}',
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// One stable agenda row with independent occurrence and series activation.
class _OccurrenceTile extends StatelessWidget {
  /// [showDate] includes the civil start in a multi-day list. [onOpen] is
  /// absent for opaque legacy records, whose stored details remain visible.
  /// [onEditSeries] opens a separate route only for structured series context.
  /// [reminder] describes committed configuration for this exact row.
  const _OccurrenceTile({
    super.key,
    required this.row,
    required this.source,
    required this.nav,
    required this.showDate,
    required this.onOpen,
    required this.onEditSeries,
    required this.reminder,
  });

  /// Persisted execution state and effective boundaries.
  final ScheduleOccurrence row;

  /// Owner-scoped title and target kind captured with this snapshot.
  final CalendarSource source;

  /// Display preferences and calendar, never used to recalculate recurrence.
  final CalendarNavigation nav;

  /// Whether this list spans multiple start dates.
  final bool showDate;

  /// Opens the structured occurrence details; never mutates persistence itself.
  final VoidCallback? onOpen;

  /// Opens series editing without triggering the occurrence action.
  final VoidCallback? onEditSeries;

  /// Portable reminder intent marker, independent of platform acceptance.
  final ReminderMarker? reminder;

  /// Use Gregorian explicitly if a carry-in endpoint exceeds Jalali coverage.
  String _date(int day) =>
      day < nav.calendar.firstDayNumber || day > nav.calendar.lastDayNumber
      ? '${ScheduleCalendar.gregorian.dateFromDayNumber(day).coordinate} (Gregorian)'
      : nav.calendar.dateFromDayNumber(day).coordinate;

  /// Formats local instants with both dates for overnight ranges; floating
  /// records never pass through DateTime. Labels are in the device timezone.
  String _timing(BuildContext context) {
    final start = row.startsAt?.toLocal();
    if (start == null) {
      return showDate
          ? '${_date(row.placement.civilDay!)} · All day'
          : 'All day';
    }
    final end = row.placement.endsAt?.toLocal();
    final overnight = end != null && _ordinal(start) != _ordinal(end);
    String label(DateTime t) =>
        '${showDate || overnight ? "${_date(_ordinal(t))} " : ""}${TimeOfDay.fromDateTime(t).format(context)}';
    return end == null || end == start
        ? label(start)
        : '${label(start)} – ${label(end)}';
  }

  /// Truthful metadata comes from the same SQL snapshot. Do not label an old
  /// revision using the frequency of a newer definition. Both independent
  /// actions remain labeled and accessible across narrow and wide tiles.
  @override
  Widget build(BuildContext context) {
    final rule = source.definition;
    final details = [
      source.target.kind.name,
      if (row.state != ScheduledOccurrenceState.planned || nav.advanced)
        row.state.name,
      if (nav.advanced &&
          rule?.revision == row.scheduleRevision &&
          rule?.rule.frequency != null)
        'Recurring',
      if (nav.advanced && row.moved) 'Moved',
      if (nav.advanced && row.protected) 'Protected',
      if (onOpen == null) 'Legacy · Read-only',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: EditorSection(
        child: LayoutBuilder(
          builder: (context, box) {
            // Keep the content and its original key separate from the series
            // action, even when both controls fit on the same row.
            final content = KeyedSubtree(
              key: ValueKey(row.id),
              child: onOpen == null
                  ? _content(context, details)
                  : Tooltip(
                      message: 'Open occurrence details',
                      // Paint focus, hover and tap ink above the panel surface,
                      // rather than underneath its colored decoration.
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: onOpen,
                          child: Row(
                            children: [
                              Expanded(child: _content(context, details)),
                              Icon(
                                Directionality.of(context) == TextDirection.rtl
                                    ? Icons.chevron_left
                                    : Icons.chevron_right,
                                size: 20,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            );
            if (onEditSeries == null) return content;
            final series = Tooltip(
              message: 'Edit series…',
              child: TextButton(
                key: ValueKey(('series', row.id)),
                onPressed: onEditSeries,
                child: const Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [Icon(Icons.edit_calendar), Text('Edit series')],
                ),
              ),
            );
            // A labeled button needs usable space alongside the title. On a
            // narrow pane or at large text scale, let both take the full width.
            if (box.maxWidth >=
                520 * MediaQuery.textScalerOf(context).scale(1)) {
              return Row(
                children: [
                  Expanded(child: content),
                  series,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                content,
                Align(alignment: AlignmentDirectional.centerEnd, child: series),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Shared timing, target details and optional configured reminder intent.
  Widget _content(BuildContext context, String details) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _timing(context),
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.secondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(source.title, style: theme.textTheme.titleMedium),
        if (onOpen != null)
          Text(
            'View occurrence',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.secondary,
            ),
          ),
        Text(
          details,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (reminder case final marker?)
          Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(
                marker == ReminderMarker.disabled
                    ? Icons.notifications_off_outlined
                    : Icons.notifications_outlined,
                size: 16,
              ),
              Text(switch (marker) {
                ReminderMarker.inherited => ReminderText.inherited.of(context),
                ReminderMarker.customized => ReminderText.customized.of(
                  context,
                ),
                ReminderMarker.disabled => ReminderText.disabled.of(context),
              }, style: theme.textTheme.bodySmall),
            ],
          ),
      ],
    );
  }
}
