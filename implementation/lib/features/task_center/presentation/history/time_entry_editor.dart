// Owns a manual/correction draft with explicit Gregorian device-local input, UTC previews
// and positive elapsed durations. Correction associations remain locked.
//
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';

import 'time_history_cubit.dart';

/// Typed time target option callback/result shape keeping dependencies and return values
/// explicit.
typedef TimeTargetOption = ({WorkTarget target, String label});

/// Owns a manual/correction draft with explicit Gregorian device-local input, UTC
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

  /// Collects Gregorian device-local input, rejecting normalized nonexistent times and
  /// preserving cancelled selections.
  Future<void> _pick(bool start, bool date) async {
    final value = start ? _from : _until;
    DateTime? next;
    if (date) {
      final selected = await showDatePicker(
        context: context,
        initialDate: value,
        firstDate: DateTime(1),
        lastDate: DateTime(9999, 12, 31),
      );
      if (selected == null || !mounted) return;
      next = DateTime(
        selected.year,
        selected.month,
        selected.day,
        value.hour,
        value.minute,
        value.second,
        value.millisecond,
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
      if (selected == null || !mounted) return;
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
        _error = 'That local time does not exist in the device timezone. Choose another time.';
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
    final minutes = int.tryParse(_minutes.text.trim());
    if (minutes == null ||
        minutes <= 0 ||
        minutes > 9007199254740991 ~/ Duration.microsecondsPerMinute) {
      setState(() => _error = 'Enter a positive duration in whole minutes.');
      return;
    }
    try {
      final end = _from.add(Duration(minutes: minutes));
      setState(() {
        _until = end;
        _error = null;
      });
    } on ArgumentError {
      setState(() => _error = 'Duration is outside the supported date range.');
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
            ? 'A correction reason is required.'
            : 'End must be after start.',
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

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<TimeHistoryCubit, TimeHistoryState>(
    builder: (context, state) => PopScope(
      canPop: !state.saving,
      child: AlertDialog(
        title: Text(
          widget.correcting == null
              ? 'Manual time entry'
              : 'Correct time record',
        ),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Gregorian dates in the device timezone. Review UTC offsets below; saved instants use UTC.',
                ),
                if (widget.correcting == null && widget.fixedTarget == null)
                  DropdownButton<WorkTarget>(
                    key: const ValueKey('time-target'),
                    isExpanded: true,
                    value: _target,
                    hint: const Text('Standalone (no task)'),
                    items: [
                      const DropdownMenuItem<WorkTarget>(
                        value: null,
                        child: Text('Standalone (no task)'),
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
                        'Selected task/subtask',
                  ),
                if (context.read<TimeHistoryCubit>().selection
                    case final selection?)
                  Text('Occurrence: ${selection.label}'),
                if (widget.correcting?.occurrenceId case final occurrenceId?)
                  Text('Original occurrence: $occurrenceId'),
                if (widget.correcting == null &&
                    context.read<TimeHistoryCubit>().selection == null)
                  const Text(
                    'This entry is task-only or standalone. For linked activity, use Select occurrence activity before adding time.',
                  ),
                _dateRow('Start', _from, true, state.saving),
                _dateRow('End', _until, false, state.saving),
                Text('Elapsed: ${_until.difference(_from).inSeconds} seconds'),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('time-duration'),
                        controller: _minutes,
                        enabled: !state.saving,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Duration (whole minutes)',
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: state.saving ? null : _applyDuration,
                      child: const Text('Apply duration'),
                    ),
                  ],
                ),
                if (widget.correcting != null) ...[
                  const Text(
                    'Original times and previous corrections will be retained. Task and occurrence associations are unchanged.',
                  ),
                  TextField(
                    key: const ValueKey('correction-reason'),
                    controller: _reason,
                    enabled: !state.saving,
                    decoration: const InputDecoration(
                      labelText: 'Correction reason',
                    ),
                  ),
                ],
                const Text(
                  'Overlaps are allowed. A warning appears after saving if another recorded interval overlaps.',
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
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: state.saving ? null : _save,
            child: Text(state.saving ? 'Saving...' : 'Save time'),
          ),
        ],
      ),
    ),
  );

  /// Renders localized date/time controls, offset and selected UTC instant.
  Widget _dateRow(String label, DateTime value, bool start, bool saving) {
    final localizations = MaterialLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label),
            Expanded(
              child: TextButton(
                key: ValueKey('${label.toLowerCase()}-date'),
                onPressed: saving ? null : () => _pick(start, true),
                child: Text(localizations.formatMediumDate(value)),
              ),
            ),
            TextButton(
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
          ],
        ),
        Text(
          '${value.timeZoneName} ${offsetLabel(value)} | ${value.toUtc().toIso8601String()}',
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
