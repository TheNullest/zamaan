part of 'calendar_view.dart';

/// Selects Persian copy from the app locale, independently of date system
/// and layout direction. Numeric coordinates stay in the selected calendar.
String _calendarText(BuildContext context, String english, String persian) =>
    Localizations.maybeLocaleOf(context)?.languageCode == 'fa'
    ? persian
    : english;

/// Display name for the persisted calendar. English menu entries retain
/// their familiar lower-case identifiers.
String _calendarName(
  BuildContext context,
  ScheduleCalendar calendar, {
  bool menu = false,
}) => calendar == ScheduleCalendar.jalali
    ? _calendarText(context, menu ? 'jalali' : 'Jalali', 'جلالی')
    : _calendarText(context, menu ? 'gregorian' : 'Gregorian', 'میلادی');

/// Localized view label. The page itself still owns its persisted identifier.
String _pageName(BuildContext context, CalendarPage page) => switch (page) {
  CalendarPage.day => _calendarText(context, 'day', 'روز'),
  CalendarPage.week => _calendarText(context, 'week', 'هفته'),
  CalendarPage.calendar => _calendarText(context, 'month', 'ماه'),
  CalendarPage.agenda => _calendarText(context, 'agenda', 'برنامه'),
};

/// Localized whole-number count for an accepted snapshot.
String _occurrenceCount(BuildContext context, int count) {
  final number = MaterialLocalizations.of(context).formatDecimal(count);
  return _calendarText(
    context,
    "$number ${count == 1 ? 'occurrence' : 'occurrences'}",
    '$number رخداد',
  );
}

/// Replaces decimal digits individually, avoiding grouped calendar years.
/// The isolates keep year-month-day and clock ranges ordered inside RTL text.
String _calendarNumeric(BuildContext context, String value) {
  if (Localizations.maybeLocaleOf(context)?.languageCode != 'fa') return value;
  final material = MaterialLocalizations.of(context);
  final digits = value.replaceAllMapped(
    RegExp(r'[0-9]'),
    (match) => material.formatDecimal(int.parse(match[0]!)),
  );
  return '\u2066$digits\u2069';
}

/// A civil coordinate is formatted directly, without inventing an instant.
String _civilLabel(BuildContext context, CivilDate date) =>
    _calendarNumeric(context, date.coordinate);

/// Month heading in the chosen calendar and the independent interface locale.
String _monthHeading(
  BuildContext context,
  CivilDate date,
  ScheduleCalendar calendar,
) {
  if (calendar == ScheduleCalendar.gregorian) {
    return MaterialLocalizations.of(context)
        .formatMonthYear(DateTime(date.year, date.month));
  }
  const english = [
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
  const persian = [
    'فروردین',
    'اردیبهشت',
    'خرداد',
    'تیر',
    'مرداد',
    'شهریور',
    'مهر',
    'آبان',
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
  ];
  return '${_calendarText(context, english[date.month - 1], persian[date.month - 1])} '
      '${_calendarNumeric(context, date.year.toString())}';
}

/// Flat tonal label for a count or time, using inherited text and direction.
class _CalendarBadge extends StatelessWidget {
  /// Presents [text] and optionally identifies it with [icon].
  const _CalendarBadge({required this.text, this.icon});

  /// Count or timing copy from the current calendar snapshot.
  final String text;

  /// Optional visual cue for timed and floating placements.
  final IconData? icon;

  /// Keeps the label readable at large scales and constrained widths.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (icon case final glyph?)
              Icon(glyph, size: 15, color: theme.colorScheme.secondary),
            Text(
              text,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
    const english = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
    const persian = ['د', 'س', 'چ', 'پ', 'ج', 'ش', 'ی'];
    final weekdays = Localizations.maybeLocaleOf(context)?.languageCode == 'fa'
        ? persian
        : english;
    final start = nav.calendar == ScheduleCalendar.jalali ? 5 : 0;
    final labels = List.generate(7, (index) => weekdays[(start + index) % 7]);
    final theme = Theme.of(context);
    final grid = Column(
      children: [
        const Divider(height: 24),
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              for (final label in labels)
                Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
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
              _calendarText(
                context,
                'Scroll horizontally to see all dates',
                'برای دیدن همهٔ تاریخ‌ها افقی پیمایش کنید',
              ),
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
    final isToday = ordinal == today;
    final count = counts[index];
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dateLabel = _civilLabel(context, date);
    final foreground = selected
        ? scheme.onPrimary
        : isToday
        ? scheme.secondary
        : scheme.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      value: isToday ? _calendarText(context, 'Today', 'امروز') : null,
      label: known
          ? '$dateLabel, ${_occurrenceCount(context, count)}'
          : dateLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => nav.select(date),
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Ink(
                decoration: BoxDecoration(
                  color: selected
                      ? scheme.primary
                      : count > 0
                      ? scheme.surfaceContainerHigh
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: isToday
                      ? Border.all(
                          color: selected ? scheme.onPrimary : scheme.secondary,
                        )
                      : null,
                ),
                child: ConstrainedBox(
                  // With the inset, the complete ink target is at least 48 dp.
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        MaterialLocalizations.of(context)
                            .formatDecimal(date.day),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: foreground,
                          fontWeight: selected || isToday
                              ? FontWeight.w700
                              : FontWeight.w500,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (nav.visiblePage == CalendarPage.week && known)
                        Text(
                          MaterialLocalizations.of(context)
                              .formatDecimal(count),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: selected
                                ? scheme.onPrimary
                                : scheme.onSurfaceVariant,
                          ),
                        )
                      else
                        SizedBox(
                          height: 6,
                          child: count == 0
                              ? null
                              : Center(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(2),
                                      color: selected
                                          ? scheme.onPrimary
                                          : scheme.secondary,
                                    ),
                                    child: const SizedBox(width: 8, height: 3),
                                  ),
                                ),
                        ),
                    ],
                  ),
                ),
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
    final theme = Theme.of(context);
    final material = MaterialLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 24),
        Semantics(
          header: true,
          child: Text(
            _calendarText(context, 'Timed occurrences', 'رخدادهای زمان‌دار'),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, box) {
            final paired =
                box.maxWidth >= 440 * MediaQuery.textScalerOf(context).scale(1);
            final width = paired ? (box.maxWidth - 8) / 2 : box.maxWidth;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var index = 0; index < counts.length; index++)
                  SizedBox(
                    width: width,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(
                          ZamaanDesign.radius,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: 8,
                              children: [
                                Text(
                                  _calendarNumeric(context, labels[index]),
                                  style: theme.textTheme.labelLarge,
                                ),
                                Text(
                                  material.formatDecimal(counts[index]),
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: theme.colorScheme.secondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: counts[index] / peak,
                              borderRadius: BorderRadius.circular(4),
                              color: theme.colorScheme.secondary,
                              backgroundColor: theme.colorScheme.outlineVariant,
                              semanticsLabel:
                                  '${_occurrenceCount(context, counts[index])}, ${_calendarNumeric(context, labels[index])}',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// One stable agenda row with independent occurrence and series activation.
class _OccurrenceTile extends StatelessWidget {
  /// [showDate] includes the civil start in a multi-day list. [onOpen] is
  /// absent for opaque legacy records, whose stored details remain visible.
  /// [onEditSeries] and [onActivity] open independent routes for eligible rows.
  /// [reminder] describes committed configuration for this exact row.
  const _OccurrenceTile({
    super.key,
    required this.row,
    required this.source,
    required this.nav,
    required this.showDate,
    required this.onOpen,
    required this.onEditSeries,
    required this.onActivity,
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

  /// Opens the activity workflow for this captured occurrence identity.
  final VoidCallback? onActivity;

  /// Portable reminder intent marker, independent of platform acceptance.
  final ReminderMarker? reminder;

  /// Uses Gregorian explicitly if a carry-in endpoint exceeds Jalali coverage.
  String _date(BuildContext context, int day) =>
      day < nav.calendar.firstDayNumber || day > nav.calendar.lastDayNumber
      ? '${_civilLabel(context, ScheduleCalendar.gregorian.dateFromDayNumber(day))} (${_calendarName(context, ScheduleCalendar.gregorian)})'
      : _civilLabel(context, nav.calendar.dateFromDayNumber(day));

  /// Formats local instants with both dates for overnight ranges; floating
  /// records never pass through DateTime. Labels are in the device timezone.
  String _timing(BuildContext context) {
    final start = row.startsAt?.toLocal();
    final allDay = _calendarText(context, 'All day', 'تمام روز');
    if (start == null) {
      return showDate
          ? '${_date(context, row.placement.civilDay!)} · $allDay'
          : allDay;
    }
    final end = row.placement.endsAt?.toLocal();
    final overnight = end != null && _ordinal(start) != _ordinal(end);
    String label(DateTime time) =>
        '${showDate || overnight ? "${_date(context, _ordinal(time))} " : ""}${TimeOfDay.fromDateTime(time).format(context)}';
    return end == null || end == start
        ? label(start)
        : '${label(start)} – ${label(end)}';
  }

  /// Uses metadata from the same committed snapshot, including the revision
  /// check for recurrence in both modes. Edit and activity controls have
  /// independent targets.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rule = source.definition;
    final details = [
      source.target.kind == WorkTargetKind.subtask
          ? _calendarText(context, 'subtask', 'زیرکار')
          : _calendarText(context, 'task', 'کار'),
      if (rule?.revision == row.scheduleRevision &&
          rule?.rule.frequency != null)
        _calendarText(context, 'Recurring', 'تکرارشونده'),
      if (nav.advanced && row.protected)
        _calendarText(context, 'Protected', 'محافظت‌شده'),
      if (onOpen == null)
        _calendarText(context, 'Legacy · Read-only', 'قدیمی · فقط خواندنی'),
    ].join(' · ');
    final summary = KeyedSubtree(
      key: ValueKey(row.id),
      child: onOpen == null
          ? _content(context, details)
          : Tooltip(
              message: _calendarText(
                context,
                'Open occurrence details',
                'باز کردن جزئیات رخداد',
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onOpen,
                  child: Row(
                    children: [
                      Expanded(child: _content(context, details)),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right,
                        size: 20,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
    final actions = [
      if (onEditSeries != null)
        Tooltip(
          message: _calendarText(context, 'Edit series…', 'ویرایش سری…'),
          child: TextButton.icon(
            key: ValueKey(('series', row.id)),
            onPressed: onEditSeries,
            icon: const Icon(Icons.edit_calendar_outlined, size: 18),
            label: Text(_calendarText(context, 'Edit series', 'ویرایش سری')),
          ),
        ),
      if (onActivity != null)
        TextButton.icon(
          key: ValueKey(('occurrence-activity', row.id)),
          onPressed: onActivity,
          icon: const Icon(Icons.timer_outlined, size: 18),
          label: Text(
            _calendarText(context, 'Occurrence activity', 'فعالیت رخداد'),
          ),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: EditorSection(
        child: LayoutBuilder(
          builder: (context, box) {
            if (actions.isEmpty) return summary;
            // Keep a single action alongside the summary only when both can
            // use their natural width. Two actions wrap independently below.
            if (actions.length == 1 &&
                box.maxWidth >=
                    480 * MediaQuery.textScalerOf(context).scale(1)) {
              return Row(
                children: [
                  Expanded(child: summary),
                  const SizedBox(width: 8),
                  actions.single,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                summary,
                const SizedBox(height: 4),
                const Divider(height: 8),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 4,
                  children: actions,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Pairs timing with readable status labels in both display modes.
  /// A move describes placement and may coexist with any execution state.
  Widget _content(BuildContext context, String details) {
    final theme = Theme.of(context);
    final (label, icon) = switch (row.state) {
      ScheduledOccurrenceState.planned when row.isMissedAt(nav.clock()) => (
        _calendarText(context, 'Missed', 'ازدست‌رفته'),
        Icons.warning_amber_outlined,
      ),
      ScheduledOccurrenceState.planned => (
        _calendarText(context, 'Planned', 'برنامه‌ریزی‌شده'),
        Icons.circle_outlined,
      ),
      ScheduledOccurrenceState.completed => (
        _calendarText(context, 'Completed', 'انجام‌شده'),
        Icons.check_circle_outline,
      ),
      ScheduledOccurrenceState.cancelled => (
        _calendarText(context, 'Cancelled', 'لغوشده'),
        Icons.cancel_outlined,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          source.title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            _CalendarBadge(
              text: _timing(context),
              icon: row.startsAt == null
                  ? Icons.event_outlined
                  : Icons.schedule_outlined,
            ),
            _CalendarBadge(text: label, icon: icon),
            if (row.moved)
              _CalendarBadge(
                text: _calendarText(context, 'Moved', 'جابه‌جاشده'),
                icon: Icons.swap_horiz,
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          details,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (onOpen != null)
          Text(
            _calendarText(context, 'View occurrence', 'مشاهدهٔ رخداد'),
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.secondary,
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
