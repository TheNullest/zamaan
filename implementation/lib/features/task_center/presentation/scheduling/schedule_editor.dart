import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';

import '../../../reminders/domain/reminder_intent.dart';
import '../../../reminders/presentation/reminder_definitions.dart';
import '../../../reminders/presentation/reminder_scope.dart';
import '../../../reminders/presentation/reminder_status.dart';
import '../../../reminders/presentation/reminder_text.dart';
import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/entities/work_target.dart';
import 'recurrence_fields.dart';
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

  /// Explicitly changed reminder definitions, retained across shape/mode changes
  /// and failed saves. Null preserves the observed persisted configuration.
  List<ReminderDefinition>? _reminderDraft;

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

  /// Validates both drafts before a single atomic save via the route Cubit.
  void _save() {
    final cubit = context.read<ScheduleEditorCubit>();
    final defaults = cubit.state.defaults;
    if (!_canMutate() ||
        defaults == null ||
        !remindersFitShape(_reminderDraft ?? defaults, _draft.shape)) {
      return;
    }
    setState(() => _submitted = true);
    final validation = _draft.validate();
    if (validation.rule case final rule?) {
      FocusScope.of(context).unfocus();
      cubit.save(rule, definitions: _reminderDraft);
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
    _inputs[ScheduleField.date]!.text = text;
    if (_draft.text[ScheduleField.date] == text) return;
    _draft.text[ScheduleField.date] = text;
    _draftChanged();
  }

  /// The definition route owns one draft until disposal. Reject retained field
  /// callbacks while its immutable rule is saving or already acknowledged.
  bool _canMutate() {
    if (!mounted) return false;
    final state = context.read<ScheduleEditorCubit>().state;
    return !state.saving && !state.saved && !state.revoked;
  }

  /// Refreshes validation and the summary after a raw edit. Picker results
  /// use the same path as control edits; layout and disclosure do not.
  void _draftChanged() => setState(() {});

  /// Displays the persisted configuration alongside unsaved rule changes.
  /// No specific delivery time is asserted without an effective occurrence.
  Widget _reminders(
    BuildContext context,
    ScheduleSaveState status,
    ReminderScope scope,
  ) {
    final cubit = context.read<ScheduleEditorCubit>();
    final defaults = status.defaults;
    return EditorSection(
      title: ReminderText.reminders.of(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (status.loadFailed) ...[
            Text(ReminderText.loadFailed.of(context)),
            TextButton(
              onPressed: cubit.loadReminders,
              child: Text(ReminderText.reload.of(context)),
            ),
          ] else if (defaults == null)
            LinearProgressIndicator(
              semanticsLabel: ReminderText.loading.of(context),
            )
          else ...[
            Text(
              (cubit.original == null || _reminderDraft != null
                      ? ReminderText.draft
                      : ReminderText.intent)
                  .of(context),
            ),
            ReminderDefinitions(
              shape: _draft.shape,
              definitions: _reminderDraft ?? defaults,
              resolver: scope.resolver,
              onChanged: status.saving || status.saved
                  ? null
                  : (next) {
                      if (_canMutate()) setState(() => _reminderDraft = next);
                    },
            ),
            if ((_reminderDraft ?? defaults).isNotEmpty)
              Text(ReminderText.schedulePreview.of(context)),
          ],
          ReminderStatus(worker: scope.worker),
        ],
      ),
    );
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
      final reminders = ReminderScope.maybeOf(context);
      final preferences = DisplayModeScope.watch(context);
      final advanced = preferences?.mode == DisplayMode.advanced;
      final details = advanced || _expanded;
      final validation = _draft.validate();
      final errors = _submitted
          ? validation.fields
          : const <ScheduleField, String>{};
      final theme = Theme.of(context);
      if (status.revoked) {
        return Scaffold(
          body: SafeArea(
            child: Center(child: Text(ReminderText.profileChanged.of(context))),
          ),
          appBar: AppBar(),
        );
      }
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
                                RecurrenceFields.essentials(
                                  draft: _draft,
                                  controllers: _inputs,
                                  errors: errors,
                                  enabled: !status.saving,
                                  advancedVisible: details,
                                  onPickGregorianDate: _pickDate,
                                  canMutate: _canMutate,
                                  onDraftChanged: _draftChanged,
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
                                  RecurrenceFields.details(
                                    draft: _draft,
                                    controllers: _inputs,
                                    errors: errors,
                                    enabled: !status.saving,
                                    canMutate: _canMutate,
                                    onDraftChanged: _draftChanged,
                                  ),
                                ],
                                if (reminders != null) ...[
                                  const SizedBox(height: ZamaanDesign.space),
                                  _reminders(context, status, reminders),
                                ],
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
                if ((status.reminderSaveFailed
                            ? ReminderText.scheduleFailed.of(context)
                            : status.error) ??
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
                      onPressed:
                          status.saving ||
                              status.defaults == null ||
                              !remindersFitShape(
                                _reminderDraft ?? status.defaults!,
                                _draft.shape,
                              )
                          ? null
                          : _save,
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
}
