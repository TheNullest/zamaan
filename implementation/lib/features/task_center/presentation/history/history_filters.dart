import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/time_accounting.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';

import '../../domain/repositories/time_history_queries.dart';

import '../scheduling/schedule_draft.dart' show normalizeScheduleDigits;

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

  /// Intersects the current Gregorian civil month.
  gregorianMonth,

  /// Intersects the current Jalali civil month.
  jalaliMonth,

  /// Intersects an explicitly selected inclusive local date range.
  custom,
}

/// Route-local presentation filters. They cannot change saved associations,
/// interval boundaries or timer authority. Interactive views pass the resolved
/// selection to their read queries.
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
  /// Calendar-label changes do not reinterpret a selected period.
  TimeAccountingWindow window(DateTime now) {
    final dates = inclusiveDates(now);
    final end = dates?.end;
    // An unsupported month must never silently become an unbounded interval.
    if (dates == null && period == HistoryPeriod.jalaliMonth) {
      final instant = now.toUtc();
      return TimeAccountingWindow(start: instant, end: instant);
    }
    return TimeAccountingWindow(
      start: dates?.start.toUtc(),
      end: end == null
          ? null
          : DateTime(end.year, end.month, end.day + 1).toUtc(),
    );
  }

  /// Resolves inclusive local dates using civil arithmetic. Month presets
  /// name their calendar explicitly so changing date labels cannot change totals.
  /// Null is unrestricted, or an unsupported Jalali month (see [availableAt]).
  DateTimeRange? inclusiveDates(DateTime now) {
    final local = now.toLocal();
    final today = DateTime(local.year, local.month, local.day);
    return switch (period) {
      HistoryPeriod.all => null,
      HistoryPeriod.today => DateTimeRange(start: today, end: today),
      HistoryPeriod.lastSeven => DateTimeRange(
        start: DateTime(today.year, today.month, today.day - 6),
        end: today,
      ),
      HistoryPeriod.lastThirty => DateTimeRange(
        start: DateTime(today.year, today.month, today.day - 29),
        end: today,
      ),
      HistoryPeriod.gregorianMonth => DateTimeRange(
        start: DateTime(today.year, today.month),
        end: DateTime(today.year, today.month + 1, 0),
      ),
      HistoryPeriod.jalaliMonth => _jalaliMonth(today),
      HistoryPeriod.custom => DateTimeRange(
        start: DateTime(
          range!.start.year,
          range!.start.month,
          range!.start.day,
        ),
        end: DateTime(range!.end.year, range!.end.month, range!.end.day),
      ),
    };
  }

  /// Guards historical dates outside the supported Jalali calendar.
  bool availableAt(DateTime now) =>
      period != HistoryPeriod.jalaliMonth || inclusiveDates(now) != null;

  /// Maps the first and last Jalali day through their absolute civil ordinals.
  /// The resulting Gregorian endpoints each become local civil midnights.
  DateTimeRange? _jalaliMonth(DateTime today) {
    const calendar = ScheduleCalendar.jalali;
    final ordinal = CivilDate(
      today.year,
      today.month,
      today.day,
    ).dayNumber(ScheduleCalendar.gregorian);
    if (ordinal < calendar.firstDayNumber || ordinal > calendar.lastDayNumber) {
      return null;
    }
    final local = calendar.dateFromDayNumber(ordinal);
    return DateTimeRange(
      start: historyLocalDay(
        CivilDate(local.year, local.month, 1).dayNumber(calendar),
      ),
      end: historyLocalDay(
        CivilDate(
          local.year,
          local.month,
          calendar.daysInMonth(local.year, local.month),
        ).dayNumber(calendar),
      ),
    );
  }

  /// Resolves the half-open civil period for the owner-scoped query.
  TimeHistoryScope scope(DateTime now) => (
    target: target,
    standalone: standaloneOnly,
    occurrenceId: null,
    window: window(now),
    now: now,
  );

  /// Selects exact associations and intersecting records without clipping their
  /// displayed history/audit boundaries. Use [window] for period totals.
  List<TimeHistoryEntry> apply(List<TimeHistoryEntry> entries, DateTime now) {
    if (!availableAt(now)) return const [];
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
  HistoryPeriod.gregorianMonth => historyText(
    context,
    'This Gregorian month',
    'این ماه میلادی',
  ),
  HistoryPeriod.jalaliMonth => historyText(
    context,
    'This Jalali month',
    'این ماه جلالی',
  ),
  HistoryPeriod.custom => historyText(context, 'Custom range', 'بازهٔ دلخواه'),
};

/// A frozen choice for one exact association in the observed snapshot.
typedef _HistoryChoice = ({WorkTarget? target, bool standalone, String label});

/// Opens a draft filter dialog. Cancellation does not change the active list;
/// custom entry uses the selected calendar while preserving absolute days.
/// [revoked] hides observed association labels after the opening owner departs.
Future<HistoryFilter?> showHistoryFilters({
  required BuildContext context,
  required HistoryFilter current,
  required List<TimeHistoryEntry> entries,
  required bool scoped,
  ValueListenable<bool>? revoked,
  List<TimeHistoryAssociation>? associations,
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
  final options =
      associations ??
      [
        for (final entry in entries)
          if (entry.target case final target?)
            (target: target, label: entry.targetLabel),
      ];
  for (final entry in options) {
    final target = entry.target;
    if (seen.add(target)) {
      choices.add((target: target, standalone: false, label: entry.label));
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
  // Keep the draft in the dialog while a separate owner guard can hide it.
  Widget formFor(BuildContext dialog) => StatefulBuilder(
    builder: (context, update) => AlertDialog(
      title: Text(historyText(context, 'History filters', 'فیلترهای تاریخچه')),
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
                    final selected = await showHistoryRange(
                      dialog,
                      current: range,
                      jalali: jalali,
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
                    final selected = await showHistoryRange(
                      dialog,
                      current: range,
                      jalali: jalali,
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
                  historyText(context, 'Task or subtask', 'وظیفه یا زیروظیفه'),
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
                    'Custom dates use this calendar.',
                    'تاریخ‌های دلخواه با این تقویم وارد می‌شوند.',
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
  );
  return showDialog<HistoryFilter>(
    context: context,
    builder: (dialog) {
      final form = formFor(dialog);
      final ownership = revoked;
      if (ownership == null) return form;
      return ValueListenableBuilder<bool>(
        valueListenable: ownership,
        builder: (context, lost, child) => lost
            ? AlertDialog(
                content: Text(
                  historyText(
                    context,
                    'Workspace unavailable.',
                    'فضای کاری در دسترس نیست.',
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialog),
                    child: Text(historyText(context, 'Close', 'بستن')),
                  ),
                ],
              )
            : child!,
        child: form,
      );
    },
  );
}

/// Converts an absolute day to a device-local midnight without adding 24 hours.
DateTime historyLocalDay(int ordinal) {
  final date = ScheduleCalendar.gregorian.dateFromDayNumber(ordinal);
  return DateTime(date.year, date.month, date.day);
}

/// Opens calendar-appropriate input and returns inclusive local civil dates.
/// [singleDay] returns identical bounds for explicit day allocations.
Future<DateTimeRange?> showHistoryRange(
  BuildContext context, {
  required DateTimeRange? current,
  required bool jalali,
  bool singleDay = false,
}) async {
  if (jalali) {
    return showDialog<DateTimeRange>(
      context: context,
      builder: (_) =>
          _JalaliRangeDialog(current: current, singleDay: singleDay),
    );
  }
  if (singleDay) {
    final day = await showDatePicker(
      context: context,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
      initialDate: current?.start ?? DateTime.now(),
    );
    return day == null ? null : DateTimeRange(start: day, end: day);
  }
  return showDateRangePicker(
    context: context,
    firstDate: DateTime(1),
    lastDate: DateTime(9999, 12, 31),
    initialDateRange: current,
    helpText: historyText(
      context,
      'Gregorian date range',
      'بازهٔ تاریخ میلادی',
    ),
  );
}

/// Holds two typed Jalali coordinates until the range is confirmed.
final class _JalaliRangeDialog extends StatefulWidget {
  /// [current] is an absolute civil range, possibly selected in Gregorian.
  const _JalaliRangeDialog({required this.current, required this.singleDay});

  /// Allows one date when allocating effort.
  final bool singleDay;

  /// Last confirmed date selection.
  final DateTimeRange? current;

  @override
  State<_JalaliRangeDialog> createState() => _JalaliRangeDialogState();
}

/// Validates dates against the existing calendar before constructing midnights.
final class _JalaliRangeDialogState extends State<_JalaliRangeDialog> {
  /// Owns the form and the raw start and end inputs.
  final _form = GlobalKey<FormState>();

  /// Retains the raw start coordinate until submission.
  late final _first = TextEditingController(text: _seed(widget.current?.start));

  /// Retains the raw end coordinate until submission.
  late final _last = TextEditingController(text: _seed(widget.current?.end));

  /// Seeds an equivalent supported Jalali coordinate without changing the range.
  String _seed(DateTime? date) {
    if (date == null) return '';
    final day = CivilDate(
      date.year,
      date.month,
      date.day,
    ).dayNumber(ScheduleCalendar.gregorian);
    const jalali = ScheduleCalendar.jalali;
    return day >= jalali.firstDayNumber && day <= jalali.lastDayNumber
        ? jalali.dateFromDayNumber(day).coordinate
        : '';
  }

  /// Rejects invalid civil inputs before normalizing them to local dates.
  DateTime? _parse(String text) {
    final match = RegExp(r'^([0-9]{1,4})-([0-9]{1,2})-([0-9]{1,2})$')
        .firstMatch(normalizeScheduleDigits(text.trim()));
    if (match == null) return null;
    try {
      final day = CivilDate(
        int.parse(match[1]!),
        int.parse(match[2]!),
        int.parse(match[3]!),
      ).dayNumber(ScheduleCalendar.jalali);
      return historyLocalDay(day);
    } on ArgumentError {
      return null;
    }
  }

  /// Releases the dialog's raw coordinate drafts.
  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  /// Keeps both inputs scrollable under the keyboard or enlarged text.
  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(
      widget.singleDay
          ? historyText(context, 'Jalali date', 'تاریخ جلالی')
          : historyText(context, 'Jalali date range', 'بازهٔ تاریخ جلالی'),
    ),
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _field(context, _first, false),
          if (!widget.singleDay) ...[
            const SizedBox(height: 12),
            _field(context, _last, true),
          ],
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(historyText(context, 'Cancel', 'انصراف')),
      ),
      FilledButton(
        key: const ValueKey('apply-jalali-range'),
        onPressed: () {
          if (!_form.currentState!.validate()) return;
          Navigator.pop(
            context,
            DateTimeRange(
              start: _parse(_first.text)!,
              end: _parse(widget.singleDay ? _first.text : _last.text)!,
            ),
          );
        },
        child: Text(
          widget.singleDay
              ? historyText(context, 'Use date', 'انتخاب تاریخ')
              : historyText(context, 'Use range', 'انتخاب بازه'),
        ),
      ),
    ],
  );

  /// Identifies each civil coordinate and rejects reversed ranges.
  Widget _field(
    BuildContext context,
    TextEditingController controller,
    bool last,
  ) => TextFormField(
    key: ValueKey(last ? 'jalali-range-end' : 'jalali-range-start'),
    controller: controller,
    textDirection: TextDirection.ltr,
    textInputAction: last ? TextInputAction.done : TextInputAction.next,
    decoration: InputDecoration(
      labelText: widget.singleDay
          ? historyText(context, 'Date', 'تاریخ')
          : last
          ? historyText(context, 'End date', 'تاریخ پایان')
          : historyText(context, 'Start date', 'تاریخ آغاز'),
      hintText: '1405-01-01',
    ),
    validator: (value) {
      final date = _parse(value ?? '');
      if (date == null) {
        return historyText(
          context,
          'Enter a valid Jalali date (YYYY-MM-DD).',
          'تاریخ جلالی معتبر به‌شکل سال-ماه-روز وارد کنید.',
        );
      }
      final first = last ? _parse(_first.text) : null;
      if (first != null && date.isBefore(first)) {
        return historyText(
          context,
          'End date must be on or after start.',
          'تاریخ پایان نباید پیش از تاریخ آغاز باشد.',
        );
      }
      return null;
    },
  );
}
