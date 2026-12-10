import 'package:flutter/services.dart' show TextInputFormatter;
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';

import '../../domain/entities/schedule/recurrence_rule.dart';
import 'schedule_draft.dart';

/// Renders one section of a recurrence form using inputs owned by its host.
///
/// The host owns raw values, controllers, picker navigation, validation,
/// disclosure and disposal. This widget applies control edits to the supplied
/// draft and notifies the host; it never validates or submits a command.
final class RecurrenceFields extends StatelessWidget {
  /// Renders core fields coordinated with Details via [advancedVisible].
  /// [onPickGregorianDate] delegates the picker
  /// to the host, which applies and reports any resulting date edit itself.
  const RecurrenceFields.essentials({
    super.key,
    required this.draft,
    required this.controllers,
    required this.errors,
    required this.enabled,
    required this.onDraftChanged,
    required this.canMutate,
    required this.advancedVisible,
    required this.onPickGregorianDate,
  }) : _details = false;

  /// Renders the detailed settings using the same draft and controllers as
  /// the core fields. Mounting or hiding this section never changes them.
  const RecurrenceFields.details({
    super.key,
    required this.draft,
    required this.controllers,
    required this.errors,
    required this.enabled,
    required this.onDraftChanged,
    required this.canMutate,
  }) : advancedVisible = true,
       _details = true,
       onPickGregorianDate = null;

  /// Route-owned draft, updated in place without normalizing raw text.
  final ScheduleDraft draft;

  /// Route-owned controllers, seeded from [draft] and kept across disclosure.
  final Map<ScheduleField, TextEditingController> controllers;

  /// Field-specific messages computed and disclosed by the host.
  final Map<ScheduleField, String> errors;

  /// Whether this section accepts user input.
  final bool enabled;

  /// Synchronous permission from the host that rendered this section. Checked
  /// before controller text or draft values change; rejection never notifies.
  final bool Function() canMutate;

  /// Called after a control changes the raw draft, including invalid text.
  /// Does not fire for builds, disclosure, focus, or unchanged selections.
  /// Hosts must also use their edit handler for host-driven changes such as
  /// accepted picker results; programmatic controller writes are not user edits.
  final VoidCallback onDraftChanged;

  /// Opens the host's Gregorian date picker; hidden for Jalali dates.
  final VoidCallback? onPickGregorianDate;

  /// Whether Details is visible. Essentials then offers interval frequency
  /// but leaves missing-date policy in Details instead of rendering it twice.
  final bool advancedVisible;

  /// Chooses the section without changing draft or navigation state.
  final bool _details;

  /// Applies the complete raw mutation before notifying the host.
  void _change(VoidCallback edit) {
    if (!enabled || !canMutate()) return;
    edit();
    onDraftChanged();
  }

  /// Builds only control widgets using the host's current presentation state.
  @override
  Widget build(BuildContext context) => _details
      ? _advanced(errors, enabled: enabled)
      : _essentials(errors, enabled: enabled, advanced: advancedVisible);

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
        helper: '${calendarLabel(draft.calendar)} calendar',
        trailing: draft.calendar == ScheduleCalendar.gregorian
            ? IconButton(
                tooltip: 'Choose Gregorian date',
                onPressed: enabled ? onPickGregorianDate : null,
                icon: const Icon(Icons.calendar_today_outlined),
              )
            : null,
      ),
      _choice<ScheduleShape>('Schedule type', () => draft.shape, const {
        ScheduleShape.date: 'Date only',
        ScheduleShape.point: 'Specific time',
        ScheduleShape.range: 'Time range',
      }, enabled ? (value) => _change(() => draft.shape = value) : null),
      if (draft.shape != ScheduleShape.date)
        _input(ScheduleField.start, errors, enabled: enabled, hint: 'HH:MM'),
      if (draft.shape == ScheduleShape.range) ...[
        _input(ScheduleField.end, errors, enabled: enabled, hint: 'HH:MM'),
        _choice<bool>('Range ends', () => draft.overnight, const {
          false: 'Same day',
          true: 'Next day',
        }, enabled ? (value) => _change(() => draft.overnight = value) : null),
      ],
      _choice<String>(
        'Repeat',
        () => draft.frequency?.name ?? 'once',
        {
          'once': recurrenceLabel(null),
          for (final frequency in RecurrenceFrequency.values)
            if (frequency != RecurrenceFrequency.interval ||
                advanced ||
                draft.frequency == frequency)
              frequency.name: recurrenceLabel(frequency),
        },
        enabled
            ? (value) {
                if (!canMutate()) return;
                final previous = draft.frequency;
                final previousDayCount = draft.days.length;
                draft.selectFrequency(
                  value == 'once'
                      ? null
                      : RecurrenceFrequency.values.byName(value),
                );
                if (draft.frequency != previous ||
                    draft.days.length != previousDayCount) {
                  onDraftChanged();
                }
              }
            : null,
        notifyReselection: true,
      ),
      if (!advanced && draft.requiresInvalidDatePolicy)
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
      _choice<ScheduleCalendar>('Calendar', () => draft.calendar, {
        for (final cal in ScheduleCalendar.values) cal: calendarLabel(cal),
      }, enabled ? (value) => _change(() => draft.calendar = value) : null),
      const Text(
        'Changing calendars keeps the entered numbers. Enter dates in the selected calendar.',
      ),
      if (draft.frequency != null) ...[
        _input(
          ScheduleField.step,
          errors,
          enabled: enabled,
          helper: draft.frequency == RecurrenceFrequency.interval
              ? 'Number of selected units'
              : 'Number of ${switch (draft.frequency) {
                  RecurrenceFrequency.daily => 'days',
                  RecurrenceFrequency.weekly => 'weeks',
                  RecurrenceFrequency.monthly => 'months',
                  _ => 'years',
                }}',
        ),
        if (draft.frequency == RecurrenceFrequency.interval)
          _choice<RecurrenceStepUnit>('Interval unit', () => draft.unit, {
            for (final unit in RecurrenceStepUnit.values) unit: unit.name,
          }, enabled ? (value) => _change(() => draft.unit = value) : null),
        if (draft.frequency == RecurrenceFrequency.weekly) _weekdays(enabled),
        _choice<ScheduleTermination>(
          'Repeat ends',
          () => draft.termination,
          const {
            ScheduleTermination.unlimited: 'No end',
            ScheduleTermination.count: 'After a count',
            ScheduleTermination.date: 'On a date',
          },
          enabled ? (value) => _change(() => draft.termination = value) : null,
        ),
        if (draft.termination == ScheduleTermination.count)
          _input(
            ScheduleField.count,
            errors,
            enabled: enabled,
            helper: 'Counts valid slots, including manual skips.',
          ),
        if (draft.termination == ScheduleTermination.date)
          _input(
            ScheduleField.until,
            errors,
            enabled: enabled,
            hint: 'YYYY-MM-DD',
            helper: 'Inclusive in the selected calendar',
          ),
        _invalidDatePolicy(enabled),
      ],
      if (draft.shape != ScheduleShape.date) ...[
        _choice<ScheduleZoneMode>('Time zone', () => draft.zone, const {
          ScheduleZoneMode.device: 'Follow device',
          ScheduleZoneMode.fixed: 'Fixed named zone',
        }, enabled ? (value) => _change(() => draft.zone = value) : null),
        if (draft.zone == ScheduleZoneMode.fixed)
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
                selected: draft.days.contains(index + 1),
                onSelected: enabled
                    ? (selected) {
                        if (draft.days.contains(index + 1) == selected) return;
                        _change(() {
                          if (selected) {
                            draft.days.add(index + 1);
                          } else {
                            draft.days.remove(index + 1);
                          }
                        });
                      }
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
    () => draft.invalidDates?.name ?? 'unset',
    {
      if (draft.invalidDates == null) 'unset': 'Choose a policy',
      InvalidDatePolicy.skip.name: 'Skip invalid dates',
      InvalidDatePolicy.clamp.name: 'Use last valid date',
    },
    enabled
        ? (value) => _change(() {
            draft.invalidDates = value == 'unset'
                ? null
                : InvalidDatePolicy.values.byName(value);
          })
        : null,
  );

  /// Draws a text field from a retained controller, updating raw draft text.
  /// Binds a retained controller to its raw field. Flutter formats incoming
  /// text before updating the controller and calls onChanged afterward.
  Widget _input(
    ScheduleField field,
    Map<ScheduleField, String> errors, {
    required bool enabled,
    String? hint,
    String? helper,
    Widget? trailing,
  }) => TextField(
    key: ValueKey(field),
    controller: controllers[field],
    enabled: enabled,
    inputFormatters: [
      TextInputFormatter.withFunction(
        // Keep the entire old value on rejection. Writing back from onChanged
        // would briefly expose rejected text and could reenter the IME.
        (oldValue, newValue) => enabled && canMutate() ? newValue : oldValue,
      ),
    ],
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
    onChanged: (value) {
      if (draft.text[field] == value) return;
      _change(() => draft.text[field] = value);
    },
  );

  /// Full-width controlled choice. A changed disclosure or selected value
  /// cannot leave an obsolete internal FormField selection. Flutter may
  /// deliver a result from an older popup to the rebuilt button, so only
  /// values offered by this button are forwarded to the mutation guard.
  Widget _choice<T extends Object>(
    String label,
    T Function() selection,
    Map<T, String> options,
    ValueChanged<T>? change, {
    bool notifyReselection = false,
  }) => InputDecorator(
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
      enabled: change != null,
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        value: selection(),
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
                // Repeat selection also allows the existing weekly anchor
                // default to fill an empty weekday selection.
                if (next != null &&
                    options.containsKey(next) &&
                    (next != selection() || notifyReselection)) {
                  change(next);
                }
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
