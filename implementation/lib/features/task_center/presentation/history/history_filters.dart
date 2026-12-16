import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/time_accounting.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';

/// Localizes history-owned copy independently of the selected display calendar.
String historyText(BuildContext context, String english, String persian) =>
    Localizations.maybeLocaleOf(context)?.languageCode == 'fa'
    ? persian
    : english;

/// Selects effective intervals intersecting device-local civil dates.
enum HistoryPeriod {
  /// No date restriction.
  all,

  /// Intersects the current local date.
  today,

  /// Intersects today or one of the preceding six civil dates.
  lastSeven,

  /// Intersects today or one of the preceding twenty-nine civil dates.
  lastThirty,

  /// Intersects an explicitly selected inclusive local date range.
  custom,
}

/// Route-local presentation filters. They cannot change saved associations,
/// interval boundaries, timer authority or the underlying observed query.
final class HistoryFilter {
  /// Creates a filter; custom dates are inclusive, and [target] is an exact
  /// identity rather than a potentially duplicated display label.
  const HistoryFilter({
    this.period = HistoryPeriod.all,
    this.range,
    this.target,
    this.standaloneOnly = false,
    this.jalali = false,
  }) : assert(period != HistoryPeriod.custom || range != null),
       assert(!standaloneOnly || target == null);

  /// Civil-period restriction.
  final HistoryPeriod period;

  /// Gregorian local civil dates used for a custom inclusive range.
  final DateTimeRange? range;

  /// Exact task/subtask identity, or null for all associations.
  final WorkTarget? target;

  /// Restricts the global list to records with no task association.
  final bool standaloneOnly;

  /// Changes date labels only; filtering still uses the same civil dates.
  final bool jalali;

  /// Whether rows may be omitted by this filter.
  bool get restricted =>
      period != HistoryPeriod.all || target != null || standaloneOnly;

  /// Resolves half-open device-local civil boundaries independently for each
  /// endpoint. A short or long DST day is not forced into 24 elapsed hours.
  /// Jalali is a display coordinate for the same selected civil days.
  TimeAccountingWindow window(DateTime now) {
    final local = now.toLocal();
    final today = DateTime(local.year, local.month, local.day);
    DateTime? first;
    DateTime? end;
    switch (period) {
      case HistoryPeriod.all:
        break;
      case HistoryPeriod.today:
      case HistoryPeriod.lastSeven:
      case HistoryPeriod.lastThirty:
        final days = switch (period) {
          HistoryPeriod.today => 1,
          HistoryPeriod.lastSeven => 7,
          _ => 30,
        };
        first = DateTime(today.year, today.month, today.day - days + 1);
        end = DateTime(today.year, today.month, today.day + 1);
        break;
      case HistoryPeriod.custom:
        final bounds = range!;
        first = DateTime(
          bounds.start.year,
          bounds.start.month,
          bounds.start.day,
        );
        end = DateTime(bounds.end.year, bounds.end.month, bounds.end.day + 1);
        break;
    }
    return TimeAccountingWindow(start: first?.toUtc(), end: end?.toUtc());
  }

  /// Selects exact associations and intersecting records without clipping their
  /// displayed history/audit boundaries. Use [window] for period totals.
  List<TimeHistoryEntry> apply(List<TimeHistoryEntry> entries, DateTime now) {
    final bounds = window(now);
    final result = entries.where((entry) {
      if (standaloneOnly && entry.target != null) return false;
      if (target != null && entry.target != target) return false;
      return bounds.includes(entry, now);
    }).toList();
    // Revisions may change a start. Sort the effective coordinates, with a
    // stable identity tie-breaker, without mutating the repository snapshot.
    result.sort((a, b) {
      final order = b.startsAt.compareTo(a.startsAt);
      return order == 0 ? a.original.id.compareTo(b.original.id) : order;
    });
    return result;
  }
}

/// Formats an actual device-local day in Gregorian or supported Jalali
/// coordinates. Outside the Jalali coverage, Gregorian is labeled explicitly.
String historyDateLabel(BuildContext context, DateTime instant, bool jalali) {
  final local = instant.toLocal();
  final material = MaterialLocalizations.of(context);
  if (!jalali) return material.formatMediumDate(local);
  if (local.year < 1 || local.year > ScheduleCalendar.gregorian.lastYear) {
    return '${material.formatMediumDate(local)} (${historyText(context, 'Gregorian', 'میلادی')})';
  }
  final day = CivilDate(
    local.year,
    local.month,
    local.day,
  ).dayNumber(ScheduleCalendar.gregorian);
  if (day < ScheduleCalendar.jalali.firstDayNumber ||
      day > ScheduleCalendar.jalali.lastDayNumber) {
    return '${material.formatMediumDate(local)} (${historyText(context, 'Gregorian', 'میلادی')})';
  }
  final coordinate = ScheduleCalendar.jalali.dateFromDayNumber(day).coordinate;
  final digits = Localizations.maybeLocaleOf(context)?.languageCode == 'fa'
      ? coordinate.replaceAllMapped(
          RegExp(r'[0-9]'),
          (match) => material.formatDecimal(int.parse(match[0]!)),
        )
      : coordinate;
  return '\u2066$digits\u2069 (${historyText(context, 'Jalali', 'جلالی')})';
}

/// Formats one exact aggregate at whole-second precision, truncating only
/// after all arithmetic. Each displayed metric is rounded down independently.
String formatAccountingDuration(BigInt micros) {
  final seconds = micros ~/ BigInt.from(Duration.microsecondsPerSecond);
  final sixty = BigInt.from(60);
  final hours = seconds ~/ BigInt.from(3600);
  final minutes = (seconds ~/ sixty).remainder(sixty);
  return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.remainder(sixty).toString().padLeft(2, '0')}';
}

/// Formats the arithmetic closed sum, optionally clipped to a civil window.
/// Open records never contribute. The record objects remain unchanged.
String historyClosedDuration(
  Iterable<TimeHistoryEntry> entries, {
  TimeAccountingWindow window = const TimeAccountingWindow(),
}) => formatAccountingDuration(
  TimeCoverage.recordedOnly(entries, window: window),
);

/// Schedules a view-only refresh at local midnight and on app resume.
/// A bounded 30-second recheck detects civil-day or zone changes while the
/// app is active. It never replaces a repository observation or writes data.
final class CivilDayRefresh with WidgetsBindingObserver {
  /// Registers one observer and timer; the view must call [dispose].
  CivilDayRefresh({required this.clock, required this.onChange}) {
    WidgetsBinding.instance.addObserver(this);
    final now = clock().toLocal();
    _last = _signature(now);
    _schedule(now);
  }

  /// Injected current instant, shared with the view's period calculation.
  final DateTime Function() clock;

  /// Requests a presentation rebuild when local date or zone changes.
  final VoidCallback onChange;

  /// Last local civil day and offset, not a stored business timestamp.
  late (int, int, int, Duration, String) _last;

  /// A single pending check, cancelled when the view is disposed.
  Timer? _timer;

  /// Lifecycle guard against callbacks after disposal.
  bool _disposed = false;

  /// Identifies a local civil date and observable timezone properties.
  (int, int, int, Duration, String) _signature(DateTime now) =>
      (now.year, now.month, now.day, now.timeZoneOffset, now.timeZoneName);

  /// Waits no longer than the next local midnight or the bounded recheck.
  void _schedule(DateTime now) {
    _timer?.cancel();
    final next = DateTime(now.year, now.month, now.day + 1);
    final remaining = next.difference(now);
    const cap = Duration(seconds: 30);
    final delay = remaining <= Duration.zero || remaining > cap
        ? cap
        : remaining;
    _timer = Timer(delay, () => _refresh());
  }

  /// Rebuilds only when necessary; resume forces fresh local boundaries.
  void _refresh({bool force = false}) {
    if (_disposed) return;
    final now = clock().toLocal();
    final signature = _signature(now);
    final changed = signature != _last;
    _last = signature;
    _schedule(now);
    if (changed || force) onChange();
  }

  /// App resume may follow a timezone or wall-clock change without a new row.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh(force: true);
  }

  /// Revokes all scheduled view callbacks and unregisters the observer.
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }
}

/// User-facing label for the civil-date filter.
String historyPeriodLabel(
  BuildContext context,
  HistoryPeriod period,
) => switch (period) {
  HistoryPeriod.all => historyText(context, 'All dates', 'همهٔ تاریخ‌ها'),
  HistoryPeriod.today => historyText(context, 'Today', 'امروز'),
  HistoryPeriod.lastSeven => historyText(context, 'Last 7 days', '۷ روز اخیر'),
  HistoryPeriod.lastThirty => historyText(
    context,
    'Last 30 days',
    '۳۰ روز اخیر',
  ),
  HistoryPeriod.custom => historyText(context, 'Custom range', 'بازهٔ دلخواه'),
};

/// A frozen choice for one exact association in the observed snapshot.
typedef _HistoryChoice = ({WorkTarget? target, bool standalone, String label});

/// Opens a draft filter dialog. Cancellation does not change the active list;
/// the date picker remains explicitly Gregorian regardless of display format.
Future<HistoryFilter?> showHistoryFilters({
  required BuildContext context,
  required HistoryFilter current,
  required List<TimeHistoryEntry> entries,
  required bool scoped,
}) {
  final choices = <_HistoryChoice>[
    (
      target: null,
      standalone: false,
      label: historyText(context, 'All associations', 'همهٔ ارتباط‌ها'),
    ),
    (
      target: null,
      standalone: true,
      label: historyText(context, 'Standalone records', 'رکوردهای مستقل'),
    ),
  ];
  final seen = <WorkTarget>{};
  for (final entry in entries) {
    final target = entry.target;
    if (target != null && seen.add(target)) {
      choices.add((
        target: target,
        standalone: false,
        label: entry.targetLabel,
      ));
    }
  }
  // Retain a selected identity even if a refresh no longer returns its rows.
  if (current.target case final target? when !seen.contains(target)) {
    choices.add((
      target: target,
      standalone: false,
      label: historyText(
        context,
        'Previously selected target',
        'فعالیت انتخاب‌شدهٔ قبلی',
      ),
    ));
  }
  // Identical user titles must not hide that these are different identities.
  // Add an explicit local ID only for collisions; ordinary titles stay clean.
  final titleCounts = <String, int>{};
  for (final item in choices) {
    titleCounts[item.label] = (titleCounts[item.label] ?? 0) + 1;
  }
  for (var index = 0; index < choices.length; index++) {
    final item = choices[index];
    final target = item.target;
    if (target != null && titleCounts[item.label]! > 1) {
      choices[index] = (
        target: target,
        standalone: false,
        label: '${item.label} · ${target.kind.name} ${target.id}',
      );
    }
  }
  var choice = choices.indexWhere(
    (item) =>
        item.target == current.target &&
        item.standalone == current.standaloneOnly,
  );
  if (choice < 0 || scoped) choice = 0;
  var period = current.period;
  var range = current.range;
  var jalali = current.jalali;
  return showDialog<HistoryFilter>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, update) => AlertDialog(
        title: Text(
          historyText(context, 'History filters', 'فیلترهای تاریخچه'),
        ),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  historyText(
                    context,
                    'Show records intersecting the local period. Rows retain full boundaries; the total is clipped to the period.',
                    'رکوردهای دارای اشتراک با بازهٔ محلی نمایش داده می‌شوند. حدود رکورد کامل است و مجموع به بازه محدود می‌شود.',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButton<HistoryPeriod>(
                  key: const ValueKey('history-period'),
                  isExpanded: true,
                  value: period,
                  items: [
                    for (final item in HistoryPeriod.values)
                      DropdownMenuItem(
                        value: item,
                        child: Text(historyPeriodLabel(context, item)),
                      ),
                  ],
                  onChanged: (item) async {
                    if (item == null) return;
                    if (item == HistoryPeriod.custom) {
                      final selected = await showDateRangePicker(
                        context: dialog,
                        firstDate: DateTime(1),
                        lastDate: DateTime(9999, 12, 31),
                        initialDateRange: range,
                        helpText: historyText(
                          context,
                          'Gregorian date range',
                          'بازهٔ تاریخ میلادی',
                        ),
                      );
                      if (selected == null || !context.mounted) return;
                      update(() {
                        period = item;
                        range = selected;
                      });
                    } else {
                      update(() => period = item);
                    }
                  },
                ),
                if (period == HistoryPeriod.custom && range != null) ...[
                  Text(
                    '${historyDateLabel(context, range!.start, jalali)} – ${historyDateLabel(context, range!.end, jalali)}',
                  ),
                  TextButton(
                    onPressed: () async {
                      final selected = await showDateRangePicker(
                        context: dialog,
                        firstDate: DateTime(1),
                        lastDate: DateTime(9999, 12, 31),
                        initialDateRange: range,
                        helpText: historyText(
                          context,
                          'Gregorian date range',
                          'بازهٔ تاریخ میلادی',
                        ),
                      );
                      if (selected != null && context.mounted) {
                        update(() => range = selected);
                      }
                    },
                    child: Text(
                      historyText(context, 'Change range', 'تغییر بازه'),
                    ),
                  ),
                ],
                if (!scoped) ...[
                  const SizedBox(height: 8),
                  Text(
                    historyText(
                      context,
                      'Task or subtask',
                      'وظیفه یا زیروظیفه',
                    ),
                  ),
                  DropdownButton<int>(
                    key: const ValueKey('history-target-filter'),
                    value: choice,
                    isExpanded: true,
                    items: [
                      for (var index = 0; index < choices.length; index++)
                        DropdownMenuItem(
                          value: index,
                          child: Text(
                            choices[index].label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) update(() => choice = value);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const ValueKey('history-jalali'),
                  contentPadding: EdgeInsets.zero,
                  value: jalali,
                  onChanged: (value) => update(() => jalali = value),
                  title: Text(
                    historyText(
                      context,
                      'Show Jalali dates',
                      'نمایش تاریخ جلالی',
                    ),
                  ),
                  subtitle: Text(
                    historyText(
                      context,
                      'Date entry stays Gregorian.',
                      'ورود تاریخ همچنان میلادی است.',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(historyText(context, 'Cancel', 'انصراف')),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialog, HistoryFilter(jalali: current.jalali)),
            child: Text(
              historyText(context, 'Reset filters', 'پاک کردن فیلترها'),
            ),
          ),
          FilledButton(
            key: const ValueKey('apply-history-filters'),
            onPressed: () => Navigator.pop(
              dialog,
              HistoryFilter(
                period: period,
                range: range,
                target: choices[choice].target,
                standaloneOnly: choices[choice].standalone,
                jalali: jalali,
              ),
            ),
            child: Text(historyText(context, 'Apply filters', 'اعمال فیلترها')),
          ),
        ],
      ),
    ),
  );
}
