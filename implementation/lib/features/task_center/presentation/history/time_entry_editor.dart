// Owns a manual/correction draft with device-local civil input, UTC previews
// and positive elapsed durations. Correction associations remain locked.
//
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';

import 'time_history_cubit.dart';
import 'history_filters.dart';
import '../scheduling/schedule_draft.dart' show normalizeScheduleDigits;

/// Typed time target option callback/result shape keeping dependencies and return values
/// explicit.
typedef TimeTargetOption = ({WorkTarget target, String label});

/// Owns a manual/correction draft with device-local civil input, UTC
/// previews and positive elapsed durations. Correction associations remain locked.
class TimeEntryEditor extends StatefulWidget {
  /// Creates TimeEntryEditor from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  /// [options]: Display choices; their identities are revalidated on save.
  /// [fixedTarget]: Target association locked by a scoped history route, if supplied.
  /// [correcting]: Original history snapshot; its revision protects against stale edits.
  /// [initialFrom]: Optional initial start instant for the manual draft.
  /// [initialUntil]: Optional initial end instant for the manual draft.
  const TimeEntryEditor({
    super.key,
    required this.options,
    this.fixedTarget,
    this.correcting,
    this.initialFrom,
    this.initialUntil,
    this.jalaliDisplay = false,
  });

  /// Display choices; their identities are revalidated on save.
  final List<TimeTargetOption> options;

  /// Target association locked by a scoped history route, if supplied.
  final WorkTarget? fixedTarget;

  /// Original history snapshot; its revision protects against stale edits.
  final TimeHistoryEntry? correcting;

  /// [initialFrom]: Optional initial start instant for the manual draft.
  /// [initialUntil]: Optional initial end instant for the manual draft.
  final DateTime? initialFrom, initialUntil;

  /// Uses a Jalali date picker and labels while retaining the same UTC instants.
  final bool jalaliDisplay;

  /// Creates the view-owned draft/controller lifecycle state.
  @override
  State<TimeEntryEditor> createState() => _TimeEntryEditorState();
}

/// Internal time entry editor state view lifecycle/draft state; resources are released
/// on disposal.
class _TimeEntryEditorState extends State<TimeEntryEditor> {
  /// Retained from component of this time entry editor state value.
  late DateTime _from;

  /// Retained until component of this time entry editor state value.
  late DateTime _until;

  /// Associated task/subtask; where nullable, null denotes a standalone manual record.
  WorkTarget? _target;

  /// Controller retaining the reason text draft on failure; disposed with the editor.
  final _reason = TextEditingController();

  /// Controller retaining the minutes text draft on failure; disposed with the editor.
  final _minutes = TextEditingController();

  /// User-visible failure; failed writes retain editable input.
  String? _error;

  /// Whether a save was attempted; gates display of asynchronous command errors.
  bool _submitted = false;

  /// Initializes view-owned resources once; disposal releases them.
  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final boundary = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
    );
    _until =
        widget.correcting?.endsAt?.toLocal() ??
        widget.initialUntil?.toLocal() ??
        boundary;
    _from =
        widget.correcting?.startsAt.toLocal() ??
        widget.initialFrom?.toLocal() ??
        _until.subtract(const Duration(minutes: 30));
    _target = widget.correcting?.target ?? widget.fixedTarget;
  }

  /// Releases owned controllers/subscriptions before discarding this presentation owner.
  @override
  void dispose() {
    _reason.dispose();
    _minutes.dispose();
    super.dispose();
  }

  /// Localized editor-owned copy; repository errors remain intact.
  String _text(String english, String persian) =>
      historyText(context, english, persian);

  /// Collects civil input in the selected calendar. Nonexistent device-local
  /// times and cancelled selections leave the exact original instant intact.
  Future<void> _pick(bool start, bool date) async {
    final value = start ? _from : _until;
    DateTime? next;
    if (date) {
      final range = await showHistoryRange(
        context,
        current: DateTimeRange(start: value, end: value),
        jalali: widget.jalaliDisplay,
        singleDay: true,
      );
      final selected = range?.start;
      if (selected == null ||
          !mounted ||
          DateUtils.isSameDay(selected, value)) {
        return;
      }
      // Selecting the same date retains the original offset during a repeated hour.
      next = DateTime(
        selected.year,
        selected.month,
        selected.day,
        value.hour,
        value.minute,
        value.second,
        value.millisecond,
        value.microsecond,
      );
      // DateTime normalizes impossible wall times. Detect that normalization
      // explicitly so entering a DST-gap time is not a silent historical edit.
      if (next.year != selected.year ||
          next.month != selected.month ||
          next.day != selected.day ||
          next.hour != value.hour ||
          next.minute != value.minute) {
        next = null;
      }
    } else {
      final selected = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(value),
      );
      if (selected == null ||
          !mounted ||
          selected == TimeOfDay.fromDateTime(value)) {
        return;
      }
      // An unchanged minute retains the original instant and seconds.
      next = DateTime(
        value.year,
        value.month,
        value.day,
        selected.hour,
        selected.minute,
      );
      if (next.hour != selected.hour || next.minute != selected.minute) {
        next = null;
      }
    }
    if (!mounted) return;
    setState(() {
      if (next == null) {
        _error = _text(
          'That local time does not exist in the device timezone. Choose another time.',
          'این زمان محلی در منطقهٔ زمانی دستگاه وجود ندارد. زمان دیگری انتخاب کنید.',
        );
      } else {
        if (start) {
          _from = next;
        } else {
          _until = next;
        }
        _error = null;
      }
    });
  }

  /// Applies positive whole-minute elapsed duration; UTC/offset previews expose
  /// timezone-boundary changes.
  void _applyDuration() {
    final raw = normalizeScheduleDigits(_minutes.text.trim());
    final minutes = RegExp(r'^[0-9]+$').hasMatch(raw)
        ? int.tryParse(raw)
        : null;
    if (minutes == null ||
        minutes <= 0 ||
        minutes > 9007199254740991 ~/ Duration.microsecondsPerMinute) {
      setState(
        () => _error = _text(
          'Enter a positive duration in whole minutes.',
          'مدت‌زمان مثبت را به دقیقهٔ کامل وارد کنید.',
        ),
      );
      return;
    }
    try {
      final end = _from.add(Duration(minutes: minutes));
      setState(() {
        _until = end;
        _error = null;
      });
    } on ArgumentError {
      setState(
        () => _error = _text(
          'Duration is outside the supported date range.',
          'مدت‌زمان خارج از محدودهٔ تاریخ پشتیبانی‌شده است.',
        ),
      );
    }
  }

  /// Serializes asynchronous mutation and clears busy state in finally; failure retains
  /// editable input.
  Future<void> _save() async {
    final cubit = context.read<TimeHistoryCubit>();
    if (cubit.state.saving) return;
    if (!_until.isAfter(_from) ||
        (widget.correcting != null && _reason.text.trim().isEmpty)) {
      setState(
        () => _error = widget.correcting != null && _reason.text.trim().isEmpty
            ? _text(
                'A correction reason is required.',
                'دلیل اصلاح الزامی است.',
              )
            : _text(
                'End must be after start.',
                'زمان پایان باید پس از شروع باشد.',
              ),
      );
      return;
    }
    setState(() {
      _error = null;
      _submitted = true;
    });
    final saved = await cubit.save(
      from: _from,
      until: _until,
      target: _target,
      correcting: widget.correcting,
      reason: _reason.text.trim(),
    );
    if (saved && mounted) Navigator.pop(context);
  }

  /// Shows the retained record separately from the editable interval. The
  /// Cubit owns validation, overlap detection and the checked append.
  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<TimeHistoryCubit, TimeHistoryState>(
    builder: (context, state) => PopScope(
      canPop: !state.saving,
      child: AlertDialog(
        title: Text(
          widget.correcting == null
              ? _text('Manual time entry', 'ثبت دستی زمان')
              : _text('Correct time record', 'اصلاح رکورد زمان'),
        ),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _text(
                    'Times use the device timezone. UTC instants and offsets are shown for each boundary.',
                    'زمان‌ها در منطقهٔ زمانی دستگاه هستند. زمان UTC و اختلاف آن برای هر مرز نمایش داده می‌شود.',
                  ),
                ),
                const SizedBox(height: 8),
                if (widget.correcting == null && widget.fixedTarget == null)
                  DropdownButton<WorkTarget>(
                    key: const ValueKey('time-target'),
                    isExpanded: true,
                    value: _target,
                    hint: Text(
                      _text('Standalone (no task)', 'مستقل (بدون وظیفه)'),
                    ),
                    items: [
                      DropdownMenuItem<WorkTarget>(
                        value: null,
                        child: Text(
                          _text('Standalone (no task)', 'مستقل (بدون وظیفه)'),
                        ),
                      ),
                      for (final option in widget.options)
                        DropdownMenuItem(
                          value: option.target,
                          child: Text(option.label),
                        ),
                    ],
                    onChanged: state.saving
                        ? null
                        : (target) => setState(() => _target = target),
                  )
                else
                  Text(
                    widget.correcting?.targetLabel ??
                        widget.options
                            .where((o) => o.target == _target)
                            .firstOrNull
                            ?.label ??
                        _text(
                          'Selected task/subtask',
                          'وظیفه یا زیروظیفهٔ انتخاب‌شده',
                        ),
                  ),
                if (context.read<TimeHistoryCubit>().selection
                    case final selection?)
                  Text('${_text('Occurrence:', 'رخداد:')} ${selection.label}'),
                if (widget.correcting?.occurrenceId case final occurrenceId?
                    when occurrenceId !=
                        context
                            .read<TimeHistoryCubit>()
                            .selection
                            ?.occurrence
                            .id)
                  Text(
                    '${_text('Original occurrence:', 'رخداد اصلی:')} $occurrenceId',
                  ),
                if (widget.correcting == null &&
                    context.read<TimeHistoryCubit>().selection == null)
                  Text(
                    _text(
                      'This entry is task-only or standalone. For linked activity, use Select occurrence activity before adding time.',
                      'این ثبت فقط برای وظیفه یا به‌صورت مستقل است. برای فعالیت مرتبط، ابتدا رخداد را انتخاب کنید.',
                    ),
                  ),
                if (widget.correcting case final entry?) ...[
                  const SizedBox(height: 12),
                  _retainedInterval(entry),
                  const SizedBox(height: 16),
                  Text(
                    _text('Proposed interval', 'بازهٔ پیشنهادی'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
                _dateRow('Start', _from, true, state.saving),
                _dateRow('End', _until, false, state.saving),
                Text(
                  _text(
                    'Elapsed: ${MaterialLocalizations.of(context).formatDecimal(_until.difference(_from).inSeconds)} seconds',
                    'مدت: ${MaterialLocalizations.of(context).formatDecimal(_until.difference(_from).inSeconds)} ثانیه',
                  ),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('time-duration'),
                        controller: _minutes,
                        enabled: !state.saving,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: _text(
                            'Duration (whole minutes)',
                            'مدت (دقیقهٔ کامل)',
                          ),
                        ),
                      ),
                    ),
                    Flexible(
                      child: TextButton(
                        onPressed: state.saving ? null : _applyDuration,
                        child: Text(_text('Apply duration', 'اعمال مدت')),
                      ),
                    ),
                  ],
                ),
                if (widget.correcting != null) ...[
                  Text(
                    _text(
                      'Original times and previous corrections will be retained. Task and occurrence associations are unchanged.',
                      'زمان‌های اصلی و اصلاحات قبلی حفظ می‌شوند. ارتباط وظیفه و رخداد تغییر نمی‌کند.',
                    ),
                  ),
                  TextField(
                    key: const ValueKey('correction-reason'),
                    controller: _reason,
                    enabled: !state.saving,
                    decoration: InputDecoration(
                      labelText: _text('Correction reason', 'دلیل اصلاح'),
                    ),
                  ),
                ],
                Text(
                  _text(
                    'Overlapping intervals are kept and counted in recorded time. Reports show unique time separately. Any overlap is reported after saving.',
                    'بازه‌های هم‌پوشان حفظ و در زمان ثبت‌شده محاسبه می‌شوند. گزارش‌ها زمان یکتا را جداگانه نشان می‌دهند. هم‌پوشانی پس از ذخیره اعلام می‌شود.',
                  ),
                ),
                if (_error != null || (_submitted && state.error != null))
                  Text(
                    _error ?? state.error!,
                    key: const ValueKey('time-entry-error'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: state.saving ? null : () => Navigator.pop(context),
            child: Text(_text('Cancel', 'انصراف')),
          ),
          FilledButton(
            onPressed: state.saving ? null : _save,
            child: Text(
              state.saving
                  ? _text('Saving...', 'در حال ذخیره…')
                  : _text('Save time', 'ذخیرهٔ زمان'),
            ),
          ),
        ],
      ),
    ),
  );

  /// Shows immutable original boundaries and the latest committed correction.
  Widget _retainedInterval(TimeHistoryEntry entry) => EditorSection(
    title: _text('Original interval', 'بازهٔ اصلی'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${_text('Start', 'شروع')} · ${_boundaryLabel(entry.original.startsAt)}',
        ),
        if (entry.original.endsAt case final end?)
          Text('${_text('End', 'پایان')} · ${_boundaryLabel(end)}'),
        if (entry.revision > 0) ...[
          const SizedBox(height: 12),
          Text(
            _text('Current corrected interval', 'بازهٔ اصلاح‌شدهٔ فعلی'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Text('${_text('Start', 'شروع')} · ${_boundaryLabel(entry.startsAt)}'),
          if (entry.endsAt case final end?)
            Text('${_text('End', 'پایان')} · ${_boundaryLabel(end)}'),
        ],
      ],
    ),
  );

  /// Formats a stored boundary with enough offset context to distinguish a
  /// repeated local time from a different instant at the same clock reading.
  /// Subminute boundaries expose their UTC instant to retain exact precision.
  String _boundaryLabel(DateTime instant) {
    final local = instant.toLocal();
    final date = historyDateLabel(context, local, widget.jalaliDisplay);
    final time = TimeOfDay.fromDateTime(local).format(context);
    final label = '$date · $time · \u2066${offsetLabel(local)}\u2069';
    return local.second == 0 && local.millisecond == 0 && local.microsecond == 0
        ? label
        : '$label\n\u2066${instant.toUtc().toIso8601String()}\u2069';
  }

  /// Renders civil controls, actual UTC offset and selected instant without
  /// converting unchanged draft values through text.
  Widget _dateRow(String label, DateTime value, bool start, bool saving) {
    final localizations = MaterialLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(start ? _text('Start', 'شروع') : _text('End', 'پایان')),
            Expanded(
              child: TextButton(
                key: ValueKey('${label.toLowerCase()}-date'),
                onPressed: saving ? null : () => _pick(start, true),
                child: Text(
                  historyDateLabel(context, value, widget.jalaliDisplay),
                ),
              ),
            ),
            Flexible(
              child: TextButton(
                key: ValueKey('${label.toLowerCase()}-time'),
                onPressed: saving ? null : () => _pick(start, false),
                child: Text(
                  localizations.formatTimeOfDay(
                    TimeOfDay.fromDateTime(value),
                    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(
                      context,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        Text(
          '${value.timeZoneName} ${offsetLabel(value)} | ${value.toUtc().toIso8601String()}',
          textDirection: TextDirection.ltr,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// Formats a signed UTC offset with hour/minute precision.
String offsetLabel(DateTime value) {
  final offset = value.timeZoneOffset.inMinutes;
  return 'UTC${offset < 0 ? '-' : '+'}${(offset.abs() ~/ 60).toString().padLeft(2, '0')}:${(offset.abs() % 60).toString().padLeft(2, '0')}';
}
