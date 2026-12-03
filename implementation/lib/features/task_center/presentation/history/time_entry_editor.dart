import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';

import 'time_history_cubit.dart';

typedef TimeTargetOption = ({WorkTarget target, String label});

class TimeEntryEditor extends StatefulWidget {
  const TimeEntryEditor({
    super.key,
    required this.options,
    this.fixedTarget,
    this.correcting,
    this.initialFrom,
    this.initialUntil,
  });
  final List<TimeTargetOption> options;
  final WorkTarget? fixedTarget;
  final TimeHistoryEntry? correcting;
  final DateTime? initialFrom, initialUntil;
  @override
  State<TimeEntryEditor> createState() => _TimeEntryEditorState();
}

class _TimeEntryEditorState extends State<TimeEntryEditor> {
  late DateTime _from;
  late DateTime _until;
  WorkTarget? _target;
  final _reason = TextEditingController();
  final _minutes = TextEditingController();
  String? _error;
  bool _submitted = false;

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

  @override
  void dispose() {
    _reason.dispose();
    _minutes.dispose();
    super.dispose();
  }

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

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<TimeHistoryCubit, TimeHistoryState>(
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
                    _dateRow('Start', _from, true, state.saving),
                    _dateRow('End', _until, false, state.saving),
                    Text(
                      'Elapsed: ${_until.difference(_from).inSeconds} seconds',
                    ),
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
                        'Original times and previous corrections will be retained. The task association is unchanged.',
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

String offsetLabel(DateTime value) {
  final offset = value.timeZoneOffset.inMinutes;
  return 'UTC${offset < 0 ? '-' : '+'}${(offset.abs() ~/ 60).toString().padLeft(2, '0')}:${(offset.abs() % 60).toString().padLeft(2, '0')}';
}
