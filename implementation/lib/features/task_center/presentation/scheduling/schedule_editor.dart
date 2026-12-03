import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';

import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/entities/work_target.dart';
import 'schedule_draft.dart';
import 'schedule_editor_cubit.dart';

/// Single adaptive route used for creation and revision in both display modes.
class ScheduleEditor extends StatefulWidget {
  /// Reads the route-owned [ScheduleEditorCubit] from its provider. [today]
  /// seeds new dates; reopening an existing rule always preserves its anchor.
  const ScheduleEditor({super.key, required this.today});

  /// Local civil date used only as a new form's initial value.
  final DateTime today;

  /// Allocates independent state per route, not per display mode.
  @override
  State<ScheduleEditor> createState() => _ScheduleEditorState();
}

/// Owns textual input and progressive disclosure for the lifetime of the route.
class _ScheduleEditorState extends State<ScheduleEditor> {
  /// Captures the initial rule once so preference/stream rebuilds never reset it.
  late final ScheduleDraft _draft;

  /// Controllers survive fields being hidden, retaining partial input and caret
  /// positions. All controllers are released when the route closes.
  late final Map<ScheduleField, TextEditingController> _inputs;

  /// Extra disclosure chosen inside Simple Mode, separate from the profile mode.
  bool _expanded = false;

  /// Starts contextual validation on first Save; later edits update live.
  bool _submitted = false;

  /// Ensures a controller map is always initialized before the route can dispose.
  @override
  void initState() {
    super.initState();
    _draft = ScheduleDraft(
      widget.today,
      context.read<ScheduleEditorCubit>().original?.rule,
    );
    _inputs = {
      for (final entry in _draft.text.entries)
        entry.key: TextEditingController(text: entry.value),
    };
  }

  /// Releases even the controllers belonging to hidden configuration.
  @override
  void dispose() {
    for (final controller in _inputs.values) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Enables validation and sends only a complete immutable rule to the Cubit.
  void _save() {
    final cubit = context.read<ScheduleEditorCubit>();
    if (cubit.state.saving) return;
    setState(() => _submitted = true);
    final validation = _draft.validate();
    if (validation.rule case final rule?) {
      FocusScope.of(context).unfocus();
      cubit.save(rule);
    } else if (validation.fields.keys.any(
          (f) =>
              f == ScheduleField.zone ||
              f == ScheduleField.step ||
              f == ScheduleField.count ||
              f == ScheduleField.until,
        ) ||
        validation.message != null) {
      // If a hidden field blocks Save, disclose it without rewriting its value.
      setState(() => _expanded = true);
    }
  }

  /// Offers Flutter's Gregorian picker without reinterpreting a Jalali date.
  /// Jalali dates always remain editable as civil coordinates.
  Future<void> _pickDate() async {
    final raw = _draft.text[ScheduleField.date]!;
    final candidate = DateTime.tryParse(raw);
    final useCandidate =
        candidate != null && candidate.year >= 1 && candidate.year <= 9999;
    final selected = await showDatePicker(
      context: context,
      initialDate: useCandidate ? candidate : widget.today,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (!mounted || selected == null) return;
    final text = CivilDate(
      selected.year,
      selected.month,
      selected.day,
    ).coordinate;
    setState(() {
      _inputs[ScheduleField.date]!.text = text;
      _draft.text[ScheduleField.date] = text;
    });
  }

  /// Renders the same inputs in one column or two based on space and type scale.
  /// The profile preference only changes which advanced controls are disclosed.
  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<ScheduleEditorCubit, ScheduleSaveState>(
    listenWhen: (previous, next) => !previous.saved && next.saved,
    listener: (context, _) => Navigator.of(context).pop(),
    builder: (context, status) {
      final original = context.read<ScheduleEditorCubit>().original;
      final preferences = DisplayModeScope.watch(context);
      final advanced = preferences?.mode == DisplayMode.advanced;
      final details = advanced || _expanded;
      final validation = _draft.validate();
      final errors = _submitted
          ? validation.fields
          : const <ScheduleField, String>{};
      final theme = Theme.of(context);
      // Keep input widgets mounted during a save, but prevent further edits or
      // back-navigation until the matching persistence result has arrived.
      return PopScope(
        canPop: !status.saving,
        child: Scaffold(
          appBar: AppBar(
            title: Text(original == null ? 'New schedule' : 'Edit schedule'),
            actions: const [
              Padding(
                padding: EdgeInsetsDirectional.only(end: ZamaanDesign.space),
                child: Center(child: DisplayModePicker(compact: true)),
              ),
            ],
          ),
          body: SafeArea(
            bottom: false,
            child: Align(
              alignment: AlignmentDirectional.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: ZamaanDesign.editorWidth,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide =
                        constraints.maxWidth >=
                        ZamaanDesign.splitWidth *
                            MediaQuery.textScalerOf(context).scale(1);
                    final width = constraints.maxWidth - 2 * ZamaanDesign.space;
                    final left = wide
                        ? ((width - ZamaanDesign.gutter) * 0.53).floorToDouble()
                        : width;
                    final right = wide
                        ? width - ZamaanDesign.gutter - left
                        : width;
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(ZamaanDesign.space),
                      child: Wrap(
                        spacing: ZamaanDesign.gutter,
                        runSpacing: ZamaanDesign.space,
                        children: [
                          SizedBox(
                            width: left,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  context
                                              .read<ScheduleEditorCubit>()
                                              .target
                                              .kind ==
                                          WorkTargetKind.task
                                      ? 'Task schedule'
                                      : 'Subtask schedule',
                                  style: theme.textTheme.headlineSmall,
                                ),
                                if (original != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Editing the schedule definition · Revision ${original.revision}',
                                  ),
                                ],
                                const SizedBox(height: ZamaanDesign.space),
                                _essentials(
                                  errors,
                                  enabled: !status.saving,
                                  advanced: details,
                                ),
                                if (!advanced) ...[
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: TextButton.icon(
                                      onPressed: status.saving
                                          ? null
                                          : () => setState(
                                              () => _expanded = !_expanded,
                                            ),
                                      icon: Icon(
                                        _expanded
                                            ? Icons.expand_less
                                            : Icons.tune,
                                      ),
                                      label: Text(
                                        _expanded
                                            ? 'Hide advanced options'
                                            : 'Advanced options',
                                      ),
                                    ),
                                  ),
                                  if (!details && _draft.hasDetails)
                                    const Text(
                                      'Additional configuration is included in this schedule.',
                                    ),
                                ],
                              ],
                            ),
                          ),
                          SizedBox(
                            width: right,
                            child: Column(
                              children: [
                                EditorSection(
                                  title: 'Schedule summary',
                                  child: Text(
                                    validation.rule == null
                                        ? 'Complete the required options to summarize this rule.'
                                        : describeSchedule(validation.rule!),
                                  ),
                                ),
                                if (details) ...[
                                  const SizedBox(height: ZamaanDesign.space),
                                  _advanced(errors, enabled: !status.saving),
                                ],
                                const SizedBox(height: ZamaanDesign.space),
                                Text(
                                  'Saves the rule only. No occurrence previews, time-zone resolution, occurrence edits or series splits yet.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          bottomNavigationBar: SafeArea(
            minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            maintainBottomViewPadding: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (status.error ??
                        preferences?.error ??
                        (_submitted
                            ? validation.message ??
                                  (validation.fields.isNotEmpty
                                      ? 'Check the highlighted schedule fields.'
                                      : null)
                            : null)
                    case final message?)
                  Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        message,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  ),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  children: [
                    TextButton(
                      onPressed: status.saving
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: status.saving ? null : _save,
                      child: Text(status.saving ? 'Saving…' : 'Save schedule'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  /// Builds core inputs; a policy choice is visible in Simple when required.
  Widget _essentials(
    Map<ScheduleField, String> errors, {
    required bool enabled,
    required bool advanced,
  }) => EditorSection(
    title: 'Date and timing',
    child: _fields([
      _input(
        ScheduleField.date,
        errors,
        enabled: enabled,
        hint: 'YYYY-MM-DD',
        helper: '${calendarLabel(_draft.calendar)} calendar',
        trailing: _draft.calendar == ScheduleCalendar.gregorian
            ? IconButton(
                tooltip: 'Choose Gregorian date',
                onPressed: enabled ? _pickDate : null,
                icon: const Icon(Icons.calendar_today_outlined),
              )
            : null,
      ),
      _choice<ScheduleShape>('Schedule type', _draft.shape, const {
        ScheduleShape.date: 'Date only',
        ScheduleShape.point: 'Specific time',
        ScheduleShape.range: 'Time range',
      }, enabled ? (value) => setState(() => _draft.shape = value) : null),
      if (_draft.shape != ScheduleShape.date)
        _input(ScheduleField.start, errors, enabled: enabled, hint: 'HH:MM'),
      if (_draft.shape == ScheduleShape.range) ...[
        _input(ScheduleField.end, errors, enabled: enabled, hint: 'HH:MM'),
        _choice<bool>(
          'Range ends',
          _draft.overnight,
          const {false: 'Same day', true: 'Next day'},
          enabled ? (value) => setState(() => _draft.overnight = value) : null,
        ),
      ],
      _choice<String>(
        'Repeat',
        _draft.frequency?.name ?? 'once',
        {
          'once': recurrenceLabel(null),
          for (final frequency in RecurrenceFrequency.values)
            if (frequency != RecurrenceFrequency.interval ||
                advanced ||
                _draft.frequency == frequency)
              frequency.name: recurrenceLabel(frequency),
        },
        enabled
            ? (value) => setState(
                () => _draft.selectFrequency(
                  value == 'once'
                      ? null
                      : RecurrenceFrequency.values.byName(value),
                ),
              )
            : null,
      ),
      if (!advanced && _draft.requiresInvalidDatePolicy)
        _invalidDatePolicy(enabled),
    ]),
  );

  /// Builds full calendar, recurrence and zone controls without creating a
  /// second form or assigning defaults when fields become visible.
  Widget _advanced(
    Map<ScheduleField, String> errors, {
    required bool enabled,
  }) => EditorSection(
    title: 'Advanced configuration',
    child: _fields([
      _choice<ScheduleCalendar>('Calendar', _draft.calendar, {
        for (final cal in ScheduleCalendar.values) cal: calendarLabel(cal),
      }, enabled ? (value) => setState(() => _draft.calendar = value) : null),
      const Text(
        'Changing calendars keeps the entered numbers. Enter dates in the selected calendar.',
      ),
      if (_draft.frequency != null) ...[
        _input(
          ScheduleField.step,
          errors,
          enabled: enabled,
          helper: _draft.frequency == RecurrenceFrequency.interval
              ? 'Number of selected units'
              : 'Number of ${switch (_draft.frequency) {
                  RecurrenceFrequency.daily => 'days',
                  RecurrenceFrequency.weekly => 'weeks',
                  RecurrenceFrequency.monthly => 'months',
                  _ => 'years',
                }}',
        ),
        if (_draft.frequency == RecurrenceFrequency.interval)
          _choice<RecurrenceStepUnit>('Interval unit', _draft.unit, {
            for (final unit in RecurrenceStepUnit.values) unit: unit.name,
          }, enabled ? (value) => setState(() => _draft.unit = value) : null),
        if (_draft.frequency == RecurrenceFrequency.weekly) _weekdays(enabled),
        _choice<ScheduleTermination>(
          'Repeat ends',
          _draft.termination,
          const {
            ScheduleTermination.unlimited: 'No end',
            ScheduleTermination.count: 'After a count',
            ScheduleTermination.date: 'On a date',
          },
          enabled
              ? (value) => setState(() => _draft.termination = value)
              : null,
        ),
        if (_draft.termination == ScheduleTermination.count)
          _input(
            ScheduleField.count,
            errors,
            enabled: enabled,
            helper: 'Counts valid slots, including manual skips.',
          ),
        if (_draft.termination == ScheduleTermination.date)
          _input(
            ScheduleField.until,
            errors,
            enabled: enabled,
            hint: 'YYYY-MM-DD',
            helper: 'Inclusive in the selected calendar',
          ),
        _invalidDatePolicy(enabled),
      ],
      if (_draft.shape != ScheduleShape.date) ...[
        _choice<ScheduleZoneMode>('Time zone', _draft.zone, const {
          ScheduleZoneMode.device: 'Follow device',
          ScheduleZoneMode.fixed: 'Fixed named zone',
        }, enabled ? (value) => setState(() => _draft.zone = value) : null),
        if (_draft.zone == ScheduleZoneMode.fixed)
          _input(
            ScheduleField.zone,
            errors,
            enabled: enabled,
            hint: 'Asia/Tehran',
            helper: 'The name is stored; zone resolution comes later.',
          ),
      ],
    ]),
  );

  /// Keeps weekday selection wrapping on narrow or large-text layouts.
  Widget _weekdays(bool enabled) {
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Weekdays'),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (var index = 0; index < labels.length; index++)
              FilterChip(
                label: Text(labels[index]),
                selected: _draft.days.contains(index + 1),
                onSelected: enabled
                    ? (selected) => setState(() {
                        if (selected) {
                          _draft.days.add(index + 1);
                        } else {
                          _draft.days.remove(index + 1);
                        }
                      })
                    : null,
              ),
          ],
        ),
      ],
    );
  }

  /// Uses an explicit choice when rules could produce invalid month days.
  Widget _invalidDatePolicy(bool enabled) => _choice<String>(
    'Missing dates',
    _draft.invalidDates?.name ?? 'unset',
    {
      if (_draft.invalidDates == null) 'unset': 'Choose a policy',
      InvalidDatePolicy.skip.name: 'Skip invalid dates',
      InvalidDatePolicy.clamp.name: 'Use last valid date',
    },
    enabled
        ? (value) => setState(() {
            _draft.invalidDates = value == 'unset'
                ? null
                : InvalidDatePolicy.values.byName(value);
          })
        : null,
  );

  /// Draws a text field from a retained controller, updating raw draft text.
  Widget _input(
    ScheduleField field,
    Map<ScheduleField, String> errors, {
    required bool enabled,
    String? hint,
    String? helper,
    Widget? trailing,
  }) => TextField(
    key: ValueKey(field),
    controller: _inputs[field],
    enabled: enabled,
    textDirection: TextDirection.ltr,
    keyboardType: switch (field) {
      ScheduleField.step || ScheduleField.count => TextInputType.number,
      ScheduleField.date ||
      ScheduleField.until ||
      ScheduleField.start ||
      ScheduleField.end => TextInputType.datetime,
      ScheduleField.zone => TextInputType.text,
    },
    decoration: InputDecoration(
      labelText: field.label,
      hintText: hint,
      helperText: helper,
      helperMaxLines: 3,
      errorText: errors[field],
      errorMaxLines: 3,
      suffixIcon: trailing,
      border: const OutlineInputBorder(),
    ),
    onChanged: (value) => setState(() => _draft.text[field] = value),
  );

  /// Full-width controlled choice. A changed disclosure or selected value
  /// cannot leave an obsolete internal FormField selection.
  Widget _choice<T extends Object>(
    String label,
    T value,
    Map<T, String> options,
    ValueChanged<T>? change,
  ) => InputDecorator(
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
      enabled: change != null,
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        value: value,
        isExpanded: true,
        items: [
          for (final entry in options.entries)
            DropdownMenuItem(
              value: entry.key,
              child: Text(entry.value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: change == null
            ? null
            : (next) {
                if (next != null) change(next);
              },
      ),
    ),
  );

  /// Applies the shared spacing token between already constructed controls.
  Widget _fields(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, child) in children.indexed) ...[
        if (index != 0) const SizedBox(height: ZamaanDesign.space),
        child,
      ],
    ],
  );
}
