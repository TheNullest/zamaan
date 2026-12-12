import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';

import '../../task_center/domain/entities/schedule/recurrence_rule.dart';
import '../../task_center/domain/entities/schedule/schedule_definition.dart';
import '../../task_center/domain/entities/schedule/schedule_edit.dart';
import '../application/occurrence_reminder_cubit.dart';
import '../application/reminder_cubit.dart';
import '../domain/reminder_intent.dart';
import '../domain/reminder_preview.dart';
import 'reminder_definitions.dart';
import 'reminder_scope.dart';
import 'reminder_status.dart';
import 'reminder_text.dart';

/// One occurrence's portable settings and calculated trigger previews.
final class OccurrenceReminders extends StatelessWidget {
  /// A fresh widget key must accompany a new [observed] authority snapshot.
  /// [editable] follows the host edit state. [calendar] affects formatting only.
  const OccurrenceReminders({
    super.key,
    required this.scope,
    required this.observed,
    required this.editable,
    required this.calendar,
  });

  /// Shared repository and device dependencies.
  final ReminderScope scope;

  /// Exact already-committed occurrence, including effective placement.
  final OccurrenceEditState observed;

  /// Whether this route currently permits portable settings changes.
  final bool editable;

  /// Active display calendar; calculation is still based on committed facts.
  final ScheduleCalendar calendar;

  /// Owns the command Cubit only for this exact placement snapshot.
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => OccurrenceReminderCubit(scope.repository, observed)..load(),
    child: _OccurrenceReminderForm(host: this),
  );
}

/// Retains replacement-mode input as the user switches between override modes.
final class _OccurrenceReminderForm extends StatefulWidget {
  /// References the route's captured observation and dependency scope.
  const _OccurrenceReminderForm({required this.host});

  /// Route-supplied permissions and display context.
  final OccurrenceReminders host;

  /// Local draft is independent of the authoritative repository state.
  @override
  State<_OccurrenceReminderForm> createState() =>
      _OccurrenceReminderFormState();
}

/// Captures unsaved mode and replacement settings without altering the
/// inherited configuration.
final class _OccurrenceReminderFormState
    extends State<_OccurrenceReminderForm> {
  /// Null until the user chooses a mode or edits an existing replacement.
  ReminderOverrideMode? _mode;

  /// Retains replacement settings while another mode is selected.
  List<ReminderDefinition>? _replacement;

  /// Clears only the draft; the Cubit retains the new committed authority.
  void _reset() {
    _mode = null;
    _replacement = null;
  }

  /// Selects the localized text for each supported mode.
  ReminderText _modeText(ReminderOverrideMode mode) => switch (mode) {
    ReminderOverrideMode.inherit => ReminderText.inherit,
    ReminderOverrideMode.disabled => ReminderText.disable,
    ReminderOverrideMode.replace => ReminderText.replace,
  };

  /// Converts a shared civil ordinal to the selected display calendar.
  /// Gregorian is used when the display calendar cannot represent the day.
  String _date(int day) {
    final display = widget.host.calendar;
    final calendar =
        day >= display.firstDayNumber && day <= display.lastDayNumber
        ? display
        : ScheduleCalendar.gregorian;
    final coordinate = calendar.dateFromDayNumber(day).coordinate;
    final digits = Localizations.localeOf(context).languageCode == 'fa'
        ? coordinate.replaceAllMapped(
            RegExp(r'[0-9]'),
            (match) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(match[0]!)],
          )
        : coordinate;
    // Keep year-month-day order in an RTL paragraph, including Persian digits.
    return '\u2066$digits\u2069${calendar == display ? '' : ' (${ReminderText.gregorian.of(context)})'}';
  }

  /// Shows the intended trigger in its authoritative scheduling zone. Temporal
  /// errors remain visible; no device-local fallback is substituted.
  Widget _preview(ReminderDefinition definition, DateTime now, bool eligible) {
    try {
      final host = widget.host;
      final timing = previewReminder(
        definition,
        host.observed.occurrence.placement,
        host.scope.resolver,
      );
      final wall = timing.wallTime;
      final day = CivilDate(
        wall.year,
        wall.month,
        wall.day,
      ).dayNumber(ScheduleCalendar.gregorian);
      final time = TimeOfDay.fromDateTime(wall).format(context);
      final status = !eligible
          ? ReminderText.ineligible
          : !timing.instant.isAfter(now)
          ? ReminderText.expired
          : !timing.instant.isBefore(now.add(ReminderCubit.horizon))
          ? ReminderText.outside
          : ReminderText.eligible;
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${ReminderText.calculated.of(context)} · ${_date(day)} · $time · \u2066${timing.zone}\u2069',
            ),
            Text(
              status.of(context),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      );
    } on Object {
      return Text(
        '${describeReminder(context, definition)} · ${ReminderText.previewFailed.of(context)}',
      );
    }
  }

  /// Renders intent, eligibility and independent platform status. Explicit
  /// save applies only this override; no move action is issued here.
  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<OccurrenceReminderCubit, OccurrenceReminderState>(
    listenWhen: (previous, next) => !previous.saved && next.saved,
    listener: (_, _) => setState(_reset),
    builder: (context, state) {
      final cubit = context.read<OccurrenceReminderCubit>();
      final host = widget.host;
      final intent = state.intent;
      final observed = host.observed;
      final item = observed.occurrence;
      final now = host.scope.worker.clock();
      final day = CivilDate(
        now.year,
        now.month,
        now.day,
      ).dayNumber(ScheduleCalendar.gregorian);
      final placement = item.placement;
      final start = placement.startsAt;
      final started = start != null
          ? !start.isAfter(now)
          : placement.civilDay! < day;
      final eligible =
          item.state == ScheduledOccurrenceState.planned &&
          (observed.exception == null ||
              observed.exception!.destination != null);
      final editable = host.editable && !started && eligible && !state.saving;
      final mode =
          _mode ?? intent?.override.mode ?? ReminderOverrideMode.inherit;
      final replacement =
          _replacement ??
          intent?.override.definitions ??
          const <ReminderDefinition>[];
      final effective = switch (mode) {
        ReminderOverrideMode.inherit =>
          intent?.defaults ?? const <ReminderDefinition>[],
        ReminderOverrideMode.disabled => const <ReminderDefinition>[],
        ReminderOverrideMode.replace => replacement,
      };
      final dirty =
          intent != null &&
          (mode != intent.override.mode ||
              (mode == ReminderOverrideMode.replace &&
                  !listEquals(replacement, intent.override.definitions)));
      final valid =
          mode != ReminderOverrideMode.replace || replacement.isNotEmpty;
      final actualDay = placement.civilDay!;
      return EditorSection(
        title: ReminderText.reminders.of(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (intent == null) ...[
              if (state.saved)
                Semantics(
                  liveRegion: true,
                  child: Text(ReminderText.saved.of(context)),
                ),
              if (state.failed) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(ReminderText.loadFailed.of(context)),
                ),
                TextButton(
                  onPressed: cubit.load,
                  child: Text(ReminderText.reload.of(context)),
                ),
              ] else
                LinearProgressIndicator(
                  semanticsLabel: ReminderText.loading.of(context),
                ),
            ] else ...[
              if (!host.editable || started || !eligible)
                Text(ReminderText.readOnly.of(context)),
              Text(
                (dirty ? ReminderText.draft : ReminderText.intent).of(context),
              ),
              DropdownButtonFormField<ReminderOverrideMode>(
                key: ValueKey(mode),
                initialValue: mode,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: ReminderText.mode.of(context),
                ),
                items: [
                  for (final choice in ReminderOverrideMode.values)
                    DropdownMenuItem(
                      value: choice,
                      child: Text(_modeText(choice).of(context)),
                    ),
                ],
                onChanged: editable
                    ? (value) => setState(() => _mode = value)
                    : null,
              ),
              ReminderDefinitions(
                shape: placement.shape,
                definitions: effective,
                resolver: host.scope.resolver,
                onChanged: editable && mode == ReminderOverrideMode.replace
                    ? (values) => setState(() {
                        _mode = ReminderOverrideMode.replace;
                        _replacement = distinctReminderDefinitions(values);
                      })
                    : null,
              ),
              if (!valid) Text(ReminderText.needsReplacement.of(context)),
              Text(
                '${ReminderText.effectiveDate.of(context)} · ${_date(actualDay)}',
              ),
              if (!eligible && effective.isEmpty)
                Text(ReminderText.ineligible.of(context)),
              for (final definition in effective)
                _preview(definition, now, eligible),
              if (state.saving) const LinearProgressIndicator(),
              if (state.failed && dirty)
                Semantics(
                  liveRegion: true,
                  child: Text(ReminderText.saveFailed.of(context)),
                ),
              if (state.saved && !dirty)
                Semantics(
                  liveRegion: true,
                  child: Text(ReminderText.saved.of(context)),
                ),
              if (editable && dirty)
                FilledButton(
                  onPressed:
                      !valid || !remindersFitShape(effective, placement.shape)
                      ? null
                      : () => cubit.save(
                          ReminderOverride(
                            mode,
                            mode == ReminderOverrideMode.replace
                                ? replacement
                                : const [],
                          ),
                        ),
                  child: Text(ReminderText.save.of(context)),
                ),
            ],
            ReminderStatus(worker: host.scope.worker),
          ],
        ),
      );
    },
  );
}
