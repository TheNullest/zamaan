import 'package:flutter/services.dart' show TextInputFormatter;
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';

import '../../domain/entities/schedule/recurrence_rule.dart';
import 'schedule_draft.dart';
import 'schedule_text.dart';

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

  /// Resolves control labels in the live locale using the host's current
  /// presentation state and retained form values.
  @override
  Widget build(BuildContext context) => _details
      ? _advanced(context, errors, enabled: enabled)
      : _essentials(
          context,
          errors,
          enabled: enabled,
          advanced: advancedVisible,
        );

  /// Builds core inputs; a policy choice is visible in Simple when required.
  Widget _essentials(
    BuildContext context,
    Map<ScheduleField, String> errors, {
    required bool enabled,
    required bool advanced,
  }) => EditorSection(
    title: ScheduleText.dateTiming.of(context),
    child: _fields([
      _input(
        context,
        ScheduleField.date,
        errors,
        enabled: enabled,
        hint: 'YYYY-MM-DD',
        helper: scheduleCalendarName(context, draft.calendar),
        trailing: draft.calendar == ScheduleCalendar.gregorian
            ? IconButton(
                tooltip: ScheduleText.pickGregorian.of(context),
                onPressed: enabled ? onPickGregorianDate : null,
                icon: const Icon(Icons.calendar_today_outlined),
              )
            : null,
      ),
      _choice<ScheduleShape>(
        ScheduleText.shape.of(context),
        () => draft.shape,
        {
          ScheduleShape.date: ScheduleText.dateOnly.of(context),
          ScheduleShape.point: ScheduleText.point.of(context),
          ScheduleShape.range: ScheduleText.range.of(context),
        },
        enabled ? (value) => _change(() => draft.shape = value) : null,
      ),
      if (draft.shape != ScheduleShape.date)
        _input(
          context,
          ScheduleField.start,
          errors,
          enabled: enabled,
          hint: 'HH:MM',
        ),
      if (draft.shape == ScheduleShape.range) ...[
        _input(
          context,
          ScheduleField.end,
          errors,
          enabled: enabled,
          hint: 'HH:MM',
        ),
        _choice<bool>(
          ScheduleText.rangeEnds.of(context),
          () => draft.overnight,
          {
            false: ScheduleText.sameDay.of(context),
            true: ScheduleText.nextDay.of(context),
          },
          enabled ? (value) => _change(() => draft.overnight = value) : null,
        ),
      ],
      _choice<String>(
        ScheduleText.repeat.of(context),
        () => draft.frequency?.name ?? 'once',
        {
          'once': scheduleRecurrenceName(context, null),
          for (final frequency in RecurrenceFrequency.values)
            if (frequency != RecurrenceFrequency.interval ||
                advanced ||
                draft.frequency == frequency)
              frequency.name: scheduleRecurrenceName(context, frequency),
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
        _invalidDatePolicy(context, enabled),
    ]),
  );

  /// Builds full calendar, recurrence and zone controls without creating a
  /// second form or assigning defaults when fields become visible.
  Widget _advanced(
    BuildContext context,
    Map<ScheduleField, String> errors, {
    required bool enabled,
  }) => EditorSection(
    title: ScheduleText.advanced.of(context),
    child: _fields([
      _choice<ScheduleCalendar>(
        ScheduleText.calendar.of(context),
        () => draft.calendar,
        {
          for (final cal in ScheduleCalendar.values)
            cal: scheduleCalendarName(context, cal),
        },
        enabled ? (value) => _change(() => draft.calendar = value) : null,
      ),
      Text(ScheduleText.calendarHelp.of(context)),
      if (draft.frequency != null) ...[
        _input(
          context,
          ScheduleField.step,
          errors,
          enabled: enabled,
          helper: draft.frequency == RecurrenceFrequency.interval
              ? ScheduleText.units.of(context)
              : scheduleUnitName(context, switch (draft.frequency) {
                  RecurrenceFrequency.daily => RecurrenceStepUnit.days,
                  RecurrenceFrequency.weekly => RecurrenceStepUnit.weeks,
                  RecurrenceFrequency.monthly => RecurrenceStepUnit.months,
                  _ => RecurrenceStepUnit.years,
                }),
        ),
        if (draft.frequency == RecurrenceFrequency.interval)
          _choice<RecurrenceStepUnit>(
            ScheduleText.unit.of(context),
            () => draft.unit,
            {
              for (final unit in RecurrenceStepUnit.values)
                unit: scheduleUnitName(context, unit),
            },
            enabled ? (value) => _change(() => draft.unit = value) : null,
          ),
        if (draft.frequency == RecurrenceFrequency.weekly)
          _weekdays(context, enabled),
        _choice<ScheduleTermination>(
          ScheduleText.repeatEnds.of(context),
          () => draft.termination,
          {
            ScheduleTermination.unlimited: ScheduleText.noEnd.of(context),
            ScheduleTermination.count: ScheduleText.endAfterCount.of(context),
            ScheduleTermination.date: ScheduleText.endOnDate.of(context),
          },
          enabled ? (value) => _change(() => draft.termination = value) : null,
        ),
        if (draft.termination == ScheduleTermination.count)
          _input(
            context,
            ScheduleField.count,
            errors,
            enabled: enabled,
            helper: ScheduleText.countHelp.of(context),
          ),
        if (draft.termination == ScheduleTermination.date)
          _input(
            context,
            ScheduleField.until,
            errors,
            enabled: enabled,
            hint: 'YYYY-MM-DD',
            helper: ScheduleText.inclusive.of(context),
          ),
        _invalidDatePolicy(context, enabled),
      ],
      if (draft.shape != ScheduleShape.date) ...[
        _choice<ScheduleZoneMode>(
          ScheduleText.zone.of(context),
          () => draft.zone,
          {
            ScheduleZoneMode.device: ScheduleText.device.of(context),
            ScheduleZoneMode.fixed: ScheduleText.fixed.of(context),
          },
          enabled ? (value) => _change(() => draft.zone = value) : null,
        ),
        if (draft.zone == ScheduleZoneMode.fixed)
          _input(
            context,
            ScheduleField.zone,
            errors,
            enabled: enabled,
            hint: 'Asia/Tehran',
            helper: ScheduleText.zoneHelp.of(context),
          ),
      ],
    ]),
  );

  /// Keeps weekday selection wrapping on narrow or large-text layouts.
  Widget _weekdays(BuildContext context, bool enabled) {
    final labels = scheduleWeekdays(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(ScheduleText.weekdays.of(context)),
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
  Widget _invalidDatePolicy(BuildContext context, bool enabled) =>
      _choice<String>(
        ScheduleText.missingDates.of(context),
        () => draft.invalidDates?.name ?? 'unset',
        {
          if (draft.invalidDates == null)
            'unset': ScheduleText.choosePolicy.of(context),
          InvalidDatePolicy.skip.name: ScheduleText.skipInvalid.of(context),
          InvalidDatePolicy.clamp.name: ScheduleText.clampInvalid.of(context),
        },
        enabled
            ? (value) => _change(() {
                draft.invalidDates = value == 'unset'
                    ? null
                    : InvalidDatePolicy.values.byName(value);
              })
            : null,
      );

  /// Renders the field label and validation in the current locale. The
  /// retained controller still holds the raw field text. Flutter formats incoming
  /// text before updating the controller and calls onChanged afterward.
  Widget _input(
    BuildContext context,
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
      labelText: scheduleFieldName(context, field),
      hintText: hint,
      helperText: helper,
      helperMaxLines: 3,
      errorText: scheduleValidationText(context, errors[field]),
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
        itemHeight: null,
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
