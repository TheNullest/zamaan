/// Standalone series editing surface opened from the calendar workspace.
library;

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';

import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/entities/schedule/schedule_definition.dart';
import '../../domain/entities/schedule/schedule_edit.dart';
import '../../domain/usecases/schedule/schedule_edits.dart';
import 'recurrence_fields.dart';
import 'schedule_draft.dart';
import 'series_edit_cubit.dart';

/// Edits one owned schedule; dismissal does not cancel submitted storage work.
final class SeriesEditor extends StatefulWidget {
  /// Pins the [schedule], optional original [occurrenceId], [identity],
  /// application [edits] and repository-compatible civil [clock] on mount.
  const SeriesEditor({
    super.key,
    required this.schedule,
    this.occurrenceId,
    required this.edits,
    required this.identity,
    required this.clock,
  });

  /// Opening identity, target and revision, never silently replaced.
  final ScheduleDefinition schedule;

  /// Stable persisted cut, absent for whole-series-only routes.
  final String? occurrenceId;

  /// Application workflow for reads, previews and confirmed commands.
  final ScheduleEdits edits;

  /// Selected profile, monitored until route disposal.
  final CurrentUserProvider identity;

  /// Clock used by the Cubit to capture preview context.
  final DateTime Function() clock;

  /// Creates a single owner of both forms and the command workflow.
  @override
  State<SeriesEditor> createState() => _SeriesEditorState();
}

/// One scope's original seed revision, retained raw values and text selection.
final class _Form {
  /// Initializes every controller once, including fields hidden in Simple.
  _Form(this.draft, this.sourceRevision, this.initialObservation)
    : inputs = {
        for (final entry in draft.text.entries)
          entry.key: TextEditingController(text: entry.value),
      };

  /// Mutable input, not a second copy of authoritative storage state.
  final ScheduleDraft draft;

  /// Observed series revision when seeded (not necessarily segment revision).
  final int initialObservation;

  /// Revision of the definition whose effective rule supplied this draft.
  final int sourceRevision;

  /// Stable controllers across mode, width, scope and explicit reload.
  final Map<ScheduleField, TextEditingController> inputs;

  /// Releases the complete controller set with the owning route.
  void dispose() {
    for (final c in inputs.values) {
      c.dispose();
    }
  }
}

/// Public recovery guidance; unclassified failures never expose diagnostics.
String _failure(ScheduleEditError? reason) => switch (reason) {
  ScheduleEditError.stale => 'The series changed. Reload and preview again.',
  ScheduleEditError.notFound => 'This scheduling context is unavailable.',
  ScheduleEditError.invalid => 'The replacement intent is not valid.',
  ScheduleEditError.protected => 'Protected history prevents this change.',
  ScheduleEditError.ambiguous =>
    'The change cannot be matched safely to existing history.',
  ScheduleEditError.timezone => 'Check the named timezone and supported dates.',
  ScheduleEditError.budget => 'This change exceeds the scheduling work limit.',
  null => 'Could not complete the series edit. Reload before trying again.',
};

/// Owns UI context only. Repository and Cubit retain all policy and tokens.
final class _SeriesEditorState extends State<SeriesEditor> {
  /// Fixed opening dependencies, independent of subsequent parent rebuilds.
  late final _route = widget;

  /// Navigator entry captured before the first read; it can become inactive
  /// while this State and its controllers are still mounted for the exit.
  ModalRoute<dynamic>? _openingPage;

  /// Composition-owned preference; observed directly for same-frame changes.
  DisplayPreferences? _displayPreferences;

  /// Sole command owner, loaded outside build and closed once.
  late final _cubit = SeriesEditCubit(
    edits: _route.edits,
    schedule: _route.schedule,
    occurrenceId: _route.occurrenceId,
    clock: _route.clock,
  );

  /// Watches selection loss, including away-and-back transitions.
  late final StreamSubscription<Object?> _profiles;

  /// Optional historical context, never initialized from the device.
  final _history = TextEditingController();

  /// Owns the outstanding modal so revocation cannot leave private dates visible.
  DialogRoute<DateTime>? _picker;

  /// Separate even if both scopes started with the same rule.
  final _forms = <bool, _Form>{};

  /// Default to the selected cut when one was supplied.
  late bool _suffix = _route.occurrenceId != null;

  /// Inactive custom endings stay in the suffix form.
  bool _inherit = true;

  /// Generations distinguish scope changes, reload, submission and disposal.
  int _epoch = 0;

  /// Identifies the latest rendered inputs. Revoked at visibility transitions,
  /// before any rebuild; independent of the proposal and picker context.
  Object? _inputRender;

  /// The set of applicable control branches at the last render.
  Object? _renderedVisibility;

  /// Permanent profile or opening-identity invalidation.
  bool _revoked = false;

  /// Prevents double navigation on repeated Done activations.
  bool _returned = false;

  /// Local disclosure; does not invalidate proposals.
  bool _details = false;

  /// Both local disclosure and the committed profile mode can reveal details.
  bool get _showDetails =>
      _details || _displayPreferences?.mode == DisplayMode.advanced;

  /// Validation is disclosed only following an invalid preview attempt.
  bool _validated = false;

  /// Blocks preview until this scope has been checked at this revision.
  bool _prepared = false;

  /// Scope-specific initialization failures stay latched until explicit reload.
  /// An unavailable suffix need not prevent editing the whole series.
  final _seedFailures = <bool, String>{};

  /// Public recovery guidance for the active scope.
  String? get _seedError => _seedFailures[_suffix];

  /// Immediate identity check also covers the interval before stream delivery.
  bool get _owned =>
      mounted &&
      !_revoked &&
      _route.schedule.ownerId.isNotEmpty &&
      _route.identity.userId == _route.schedule.ownerId;

  /// Editing is permitted during read-only preview, never during a write.
  bool get _editable =>
      _owned &&
      _prepared &&
      switch (_cubit.state.phase) {
        SeriesEditPhase.ready ||
        SeriesEditPhase.confirming ||
        SeriesEditPhase.previewing => true,
        _ => false,
      };

  /// Pins the owner and subscribes before capturing the navigation entry.
  @override
  void initState() {
    super.initState();
    _revoked = !_owned;
    _profiles = _route.identity.userChanges.listen(
      (user) {
        if (user?.id != _route.schedule.ownerId) _revoke();
      },
      onDone: _revoke,
      onError: (Object _) => _revoke(),
    );
  }

  /// Captures the opening route once and starts its initial read. Watching the
  /// scope still schedules rebuilds; the direct listener closes the gap before
  /// a frame when the committed mode changes which controls are exposed.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final preferences = DisplayModeScope.watch(context);
    if (!identical(_displayPreferences, preferences)) {
      _displayPreferences?.removeListener(_revokeHiddenInputs);
      _displayPreferences = preferences;
      preferences?.addListener(_revokeHiddenInputs);
      _revokeHiddenInputs();
    }
    if (_openingPage != null) return;
    _openingPage = ModalRoute.of(context);
    if (_owned && _openingPage?.isActive == true) {
      unawaited(_read(initial: true));
    }
  }

  /// Refuses reuse of a form with a new opening context.
  @override
  void didUpdateWidget(covariant SeriesEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.schedule != _route.schedule ||
        widget.occurrenceId != _route.occurrenceId ||
        !identical(widget.identity, _route.identity) ||
        !identical(widget.edits, _route.edits)) {
      _revoke();
    }
  }

  /// Immediately removes private form content; never cancels a submitted write.
  void _revoke() {
    if (!mounted || _revoked) return;
    _cubit.discardPreview();
    _dismissPicker();
    setState(() {
      _revoked = true;
      _epoch++;
    });
  }

  /// Detaches visibility and owner listeners and disposes retained controllers.
  /// Outstanding async work cannot install any more route-owned resources.
  @override
  void dispose() {
    _epoch++;
    _dismissPicker();
    _displayPreferences?.removeListener(_revokeHiddenInputs);
    unawaited(_profiles.cancel());
    for (final form in _forms.values) {
      form.dispose();
    }
    _history.dispose();
    unawaited(_cubit.close());
    super.dispose();
  }

  /// Loads or reloads for the captured active route. Reload retains raw forms
  /// but invalidates readiness; a dismissed route cannot start preparing one.
  Future<void> _read({bool initial = false}) async {
    if (!_owned ||
        _openingPage?.isActive != true ||
        _cubit.state.phase == SeriesEditPhase.submitting ||
        _cubit.state.phase == SeriesEditPhase.committed) {
      return;
    }
    final epoch = ++_epoch;
    setState(() {
      _prepared = false;
      _seedFailures.clear();
    });
    if (initial) {
      await _cubit.load();
    } else {
      await _cubit.reload();
    }
    if (!_owned ||
        _openingPage?.isActive != true ||
        epoch != _epoch ||
        _cubit.state.phase != SeriesEditPhase.ready) {
      return;
    }
    await _prepare();
  }

  /// Looks up the unique original-slot segment, then checks the observation
  /// again: segmentsFor reads a timeline but does not pin the current revision.
  /// Rechecks the opening route before issuing the next read and before
  /// installing controllers. A modal can cover an active editor without
  /// interrupting its initialization. Never seed from moved placement.
  Future<void> _prepare() async {
    if (_openingPage?.isActive != true || _seedError != null) return;
    final observed = _cubit.state.observed!;
    final suffix = _suffix;
    final form = _forms[suffix];
    final epoch = _epoch;
    // Mounted is insufficient during reverse animation; isCurrent would
    // wrongly reject an editor covered by a modal. Epoch distinguishes return
    // visits to the same scope and revision.
    bool current() =>
        _owned &&
        _openingPage?.isActive == true &&
        _epoch == epoch &&
        _suffix == suffix &&
        identical(_forms[suffix], form) &&
        _cubit.state.observed == observed;
    try {
      var rule = observed.rule;
      var sourceRevision = observed.revision;
      if (suffix) {
        final cut = _cubit.state.cut!;
        final segments = (await _route.edits.repository.segmentsFor(observed))
            .fold((e) => throw e, (s) => s);
        if (!current()) return;
        final check = (await _route.edits.observe(
          observed,
          cut.occurrence.id,
        )).fold((e) => throw e, (s) => s);
        if (!current()) return;
        if (check.schedule != observed ||
            check.version != cut.version ||
            check.occurrence != cut.occurrence ||
            check.occurrence.moved != cut.occurrence.moved ||
            check.occurrence.protected != cut.occurrence.protected ||
            check.exception?.nominalKey != cut.exception?.nominalKey ||
            check.exception?.version != cut.exception?.version ||
            check.exception?.destination != cut.exception?.destination) {
          throw ScheduleEditFailure(ScheduleEditError.stale, 'Changed cut');
        }
        final matches = segments
            .where((s) => s.contains(cut.occurrence.original!))
            .toList();
        if (matches.length != 1) {
          throw ScheduleEditFailure(
            ScheduleEditError.ambiguous,
            'No unique segment',
          );
        }
        final segment = matches.single;
        final source = segment.definition;
        if (source.id != observed.id ||
            source.ownerId != observed.ownerId ||
            source.target != observed.target ||
            source.revision > observed.revision ||
            source.rule.frequency == null ||
            source.rule.time.shape == ScheduleShape.legacy) {
          throw ScheduleEditFailure(
            ScheduleEditError.notFound,
            'No editable recurring segment',
          );
        }
        if (segment.historical) {
          throw ScheduleEditFailure(
            ScheduleEditError.protected,
            'Frozen prefix',
          );
        }
        // A stored anchor-relative count is NOT an explicit replacement suffix count.
        rule = source.rule.withTermination();
        sourceRevision = source.revision;
      }
      if (rule.time.shape == ScheduleShape.legacy) {
        throw ScheduleEditFailure(ScheduleEditError.notFound, 'Legacy series');
      }
      if (!current()) return;
      setState(() {
        _forms.putIfAbsent(
          suffix,
          () => _Form(
            ScheduleDraft(_route.clock(), rule),
            sourceRevision,
            observed.revision,
          ),
        );
        _prepared = true;
      });
    } catch (error) {
      if (current()) {
        setState(
          () => _seedFailures[suffix] = _failure(
            error is ScheduleEditFailure ? error.reason : null,
          ),
        );
      }
    }
  }

  /// Drops only the proposal; changing scope does not dispose its controllers.
  void _switch(bool suffix) {
    if (!_owned ||
        _suffix == suffix ||
        !{
          SeriesEditPhase.ready,
          SeriesEditPhase.confirming,
          SeriesEditPhase.previewing,
        }.contains(_cubit.state.phase)) {
      return;
    }
    FocusScope.of(context).unfocus();
    _cubit.discardPreview();
    setState(() {
      _epoch++;
      _suffix = suffix;
      _prepared = false;
      _validated = false;
    });
    unawaited(_prepare());
  }

  /// Describe only the branches that change which shared controls can act.
  /// Match the conditions in [RecurrenceFields], not raw draft values, so
  /// successive real text events within a frame keep their rendered authority.
  Object _inputVisibility(ScheduleDraft? draft) {
    if (draft == null) return false;
    final advanced = _showDetails;
    final recurringDetails = advanced && draft.frequency != null;
    return (
      details: advanced,
      showDisclosure: _displayPreferences?.mode != DisplayMode.advanced,
      gregorianPicker: draft.calendar == ScheduleCalendar.gregorian,
      shape: draft.shape,
      intervalChoice:
          advanced || draft.frequency == RecurrenceFrequency.interval,
      simpleInvalidDatePolicy: !advanced && draft.requiresInvalidDatePolicy,
      recurringDetails: recurringDetails,
      intervalUnit:
          recurringDetails && draft.frequency == RecurrenceFrequency.interval,
      weekdays:
          recurringDetails && draft.frequency == RecurrenceFrequency.weekly,
      endingField: recurringDetails ? draft.termination : null,
      namedZone:
          advanced &&
          draft.shape != ScheduleShape.date &&
          draft.zone == ScheduleZoneMode.fixed,
    );
  }

  /// Retires rendered callbacks synchronously when their control branches
  /// change. Does not advance [_epoch] or invalidate a proposal or open picker.
  void _revokeHiddenInputs() {
    if (_inputRender != null &&
        _renderedVisibility != _inputVisibility(_forms[_suffix]?.draft)) {
      _inputRender = null;
    }
  }

  /// Updates presentation without notifying the semantic edit workflow.
  void _setDetails(bool visible) {
    _details = visible;
    _revokeHiddenInputs();
  }

  /// Receives edits after mutation, revoking newly obsolete inputs before
  /// notifying the Cubit. Unchanged visibility leaves same-frame typing live.
  void _changed() {
    if (!_editable) return;
    _revokeHiddenInputs();
    _cubit.discardPreview();
    setState(() {});
  }

  /// Remove this route's own modal, not whatever is now on top of a navigator.
  /// Disposal can run during navigator finalization, so wait for frame end.
  void _dismissPicker() {
    final picker = _picker;
    _picker = null;
    if (picker != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (picker.isActive) picker.navigator?.removeRoute(picker);
      });
    }
  }

  /// Applies a Gregorian selection only to the same live form, calendar and
  /// observation. Cancel and unchanged values leave proposals valid.
  /// [canEdit] retains the originating route context across the modal await;
  /// a layout rebuild alone does not invalidate a legitimate picker result.
  Future<void> _pick(_Form form, bool Function() canEdit) async {
    if (!canEdit() || _picker != null) {
      return;
    }
    final before = form.draft.text[ScheduleField.date];
    // Preserve valid unpadded input on reselection; do not normalize an invalid
    // February 31 into a different date without an explicit user selection.
    final parts = RegExp(r'^(\d{1,4})-(\d{1,2})-(\d{1,2})$')
        .firstMatch(before?.trim() ?? '');
    DateTime? initial;
    if (parts != null) {
      final year = int.parse(parts[1]!),
          month = int.parse(parts[2]!),
          day = int.parse(parts[3]!);
      final candidate = DateTime(year, month, day);
      if (year >= 1 &&
          candidate.year == year &&
          candidate.month == month &&
          candidate.day == day) {
        initial = candidate;
      }
    }
    final picker = DialogRoute<DateTime>(
      context: context,
      builder: (_) => DatePickerDialog(
        initialDate: initial ?? _route.clock(),
        firstDate: DateTime(1),
        lastDate: DateTime(9999, 12, 31),
      ),
    );
    _picker = picker;
    final selected = await Navigator.of(context).push(picker);
    if (identical(_picker, picker)) _picker = null;
    if (selected == null ||
        !canEdit() ||
        form.draft.calendar != ScheduleCalendar.gregorian ||
        before != form.draft.text[ScheduleField.date]) {
      return;
    }
    final value = CivilDate(
      selected.year,
      selected.month,
      selected.day,
    ).coordinate;
    if (DateUtils.isSameDay(selected, initial)) return;
    form.draft.text[ScheduleField.date] = value;
    form.inputs[ScheduleField.date]!.text = value;
    _changed();
  }

  /// Validates active fields only; a validation disclosure changes rendered
  /// input authority, while repository preview remains read-only.
  void _preview() {
    if (!_editable) return;
    final result = _forms[_suffix]!.draft.validate(
      inheritTermination: _suffix && _inherit,
    );
    final rule = result.rule;
    if (rule == null) {
      setState(() {
        _validated = true;
        _setDetails(true);
      });
      return;
    }
    FocusScope.of(context).unfocus();
    if (_suffix) {
      unawaited(_cubit.previewFuture(rule, inheritTermination: _inherit));
    } else {
      final zone = _history.text.trim();
      unawaited(
        _cubit.previewAll(
          rule,
          historicalDeviceZone: zone.isEmpty ? null : zone,
        ),
      );
    }
  }

  /// Captures the rendered input branches separately from the semantic context.
  /// Inline review binds both buttons to the exact immutable proposal.
  /// A bounded adaptive workspace separates scope, rule inputs and review
  /// without changing the route, proposal, raw draft or controller ownership.
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SeriesEditCubit, SeriesEditState>(
      bloc: _cubit,
      builder: (context, state) {
        final form = _forms[_suffix];
        final advanced = _showDetails;
        // This closure belongs to this render, not whichever form is active
        // when a removed widget or a pending dialog delivers its callback.
        final inputRender = _inputRender = Object();
        _renderedVisibility = _inputVisibility(form?.draft);
        final epoch = _epoch;
        final suffixScope = _suffix;
        final observed = state.observed;
        final route = _openingPage;

        /// Tests the captured route, scope, generation, form (which owns a
        /// final draft) and observation, including before a form is prepared.
        bool current() =>
            _owned &&
            route?.isActive == true &&
            epoch == _epoch &&
            suffixScope == _suffix &&
            identical(form, _forms[suffixScope]) &&
            identical(observed, _cubit.state.observed);

        /// Requires a live editable phase as well as the originating context.
        bool canEdit() => current() && _editable;

        /// A removed control must not edit a hidden field in a still-live draft.
        bool acceptsInput() =>
            identical(inputRender, _inputRender) && canEdit();

        /// A stale route action must not supersede a newer workflow state.
        bool currentAction() => current() && identical(state, _cubit.state);
        final validation = _validated && form != null
            ? form.draft.validate(inheritTermination: _suffix && _inherit)
            : null;
        final proposal = state.proposal;
        // The review widgets bind the same immutable proposal in either layout.
        final review = <Widget>[
          if (state.phase == SeriesEditPhase.previewing)
            const Text('Preparing preview…'),
          if (state.phase == SeriesEditPhase.confirming &&
              proposal != null) ...[
            Text(_review(proposal)),
            FilledButton(
              onPressed: () {
                if (!canEdit() || !identical(_cubit.state.proposal, proposal)) {
                  return;
                }
                _epoch++;
                unawaited(_cubit.confirm(proposal));
              },
              child: const Text('Confirm changes'),
            ),
            TextButton(
              onPressed: () {
                if (canEdit()) _cubit.cancel(proposal);
              },
              child: const Text('Cancel preview'),
            ),
          ],
          if (state.phase == SeriesEditPhase.submitting)
            const Text(
              'Saving changes. Closing the editor will not cancel this write.',
            ),
        ];
        return Scaffold(
          appBar: AppBar(
            title: const Text('Edit series'),
            actions: [if (_owned) const DisplayModePicker(compact: true)],
          ),
          body: SafeArea(
            child: Align(
              alignment: AlignmentDirectional.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: ZamaanDesign.editorWidth,
                ),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final width = (box.maxWidth - 2 * ZamaanDesign.space)
                        .clamp(0.0, double.infinity)
                        .toDouble();
                    final wide =
                        width >=
                        ZamaanDesign.splitWidth *
                            MediaQuery.textScalerOf(context).scale(1);
                    final formWidth = wide
                        ? (width - ZamaanDesign.gutter) * .6
                        : width;
                    final reviewWidth = wide
                        ? width - ZamaanDesign.gutter - formWidth
                        : width;
                    // The same Wrap and route-owned controllers survive resize.
                    // Layout is not an edit, a reload, or proposal invalidation.
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(ZamaanDesign.space),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!_owned)
                            const Text(
                              'This editor is unavailable for the selected profile.',
                            )
                          else if (state.phase == SeriesEditPhase.committed)
                            EditorSection(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Text('Series changes saved.'),
                                  FilledButton(
                                    onPressed: () {
                                      if (!current() ||
                                          _returned ||
                                          _cubit.state.phase !=
                                              SeriesEditPhase.committed ||
                                          route?.isCurrent != true) {
                                        return;
                                      }
                                      _returned = true;
                                      Navigator.of(context).pop(true);
                                    },
                                    child: const Text('Done'),
                                  ),
                                ],
                              ),
                            )
                          else ...[
                            EditorSection(
                              title: 'Editing scope',
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (_route.occurrenceId != null)
                                    Wrap(
                                      children: [
                                        for (final suffix in [true, false])
                                          ChoiceChip(
                                            label: Text(
                                              suffix
                                                  ? 'This and future occurrences'
                                                  : 'Entire series',
                                            ),
                                            selected: _suffix == suffix,
                                            onSelected:
                                                state.observed != null &&
                                                    state.phase !=
                                                        SeriesEditPhase
                                                            .submitting &&
                                                    state.phase !=
                                                        SeriesEditPhase.failed
                                                ? (_) {
                                                    if (currentAction()) {
                                                      _switch(suffix);
                                                    }
                                                  }
                                                : null,
                                          ),
                                      ],
                                    )
                                  else
                                    const Text('Entire series'),
                                  if (!_suffix)
                                    const Text(
                                      'Historical and protected records remain subject to preservation rules.',
                                    ),
                                  if (state.phase == SeriesEditPhase.failed ||
                                      _seedError != null)
                                    Text(
                                      _seedError ??
                                          _failure(state.editFailure?.reason),
                                    ),
                                  if (state.phase !=
                                          SeriesEditPhase.submitting &&
                                      state.phase != SeriesEditPhase.loading)
                                    TextButton(
                                      onPressed: () {
                                        if (currentAction()) unawaited(_read());
                                      },
                                      child: const Text('Reload'),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: ZamaanDesign.space),
                            if (_prepared && form != null)
                              Wrap(
                                key: const ValueKey('series-responsive-layout'),
                                spacing: ZamaanDesign.gutter,
                                runSpacing: ZamaanDesign.space,
                                children: [
                                  SizedBox(
                                    width: formWidth,
                                    child: EditorSection(
                                      title: 'Schedule changes',
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          if (form.sourceRevision !=
                                                  observed?.revision ||
                                              form.initialObservation !=
                                                  observed?.revision)
                                            Text(
                                              'Draft retained from revision ${form.sourceRevision}. '
                                              'Observed at initialization: ${form.initialObservation}. '
                                              'Current observed revision: ${observed?.revision}.',
                                            ),
                                          if (_suffix)
                                            // Keep ink above the colored EditorSection surface.
                                            Material(
                                              type: MaterialType.transparency,
                                              child: SwitchListTile(
                                                title: const Text(
                                                  'Inherit remaining ending',
                                                ),
                                                subtitle: Text(
                                                  _inherit
                                                      ? 'Replacement ending fields are ignored.'
                                                      : 'Use the replacement ending.',
                                                ),
                                                value: _inherit,
                                                onChanged: _editable
                                                    ? (v) {
                                                        if (acceptsInput() &&
                                                            v != _inherit) {
                                                          _inherit = v;
                                                          _changed();
                                                        }
                                                      }
                                                    : null,
                                              ),
                                            )
                                          else
                                            TextField(
                                              controller: _history,
                                              enabled: _editable,
                                              onChanged: (_) {
                                                if (acceptsInput()) _changed();
                                              },
                                              decoration: const InputDecoration(
                                                labelText: 'Historical timezone (optional)',
                                                helperText: 'Named zone for historical records, not the replacement zone.',
                                              ),
                                            ),
                                          KeyedSubtree(
                                            key: ValueKey((
                                              _epoch,
                                              form,
                                              _editable,
                                            )),
                                            child: Column(
                                              children: [
                                                RecurrenceFields.essentials(
                                                  draft: form.draft,
                                                  controllers: form.inputs,
                                                  errors:
                                                      validation?.fields ??
                                                      const {},
                                                  enabled: _editable,
                                                  advancedVisible: advanced,
                                                  canMutate: acceptsInput,
                                                  onDraftChanged: _changed,
                                                  onPickGregorianDate: () {
                                                    if (acceptsInput()) {
                                                      unawaited(
                                                        _pick(form, canEdit),
                                                      );
                                                    }
                                                  },
                                                ),
                                                if (_displayPreferences?.mode !=
                                                    DisplayMode.advanced)
                                                  TextButton(
                                                    onPressed: () {
                                                      if (acceptsInput()) {
                                                        setState(
                                                          () => _setDetails(
                                                            !_details,
                                                          ),
                                                        );
                                                      }
                                                    },
                                                    child: Text(
                                                      advanced
                                                          ? 'Hide details'
                                                          : 'Show details',
                                                    ),
                                                  ),
                                                if (advanced)
                                                  RecurrenceFields.details(
                                                    draft: form.draft,
                                                    controllers: form.inputs,
                                                    errors:
                                                        validation?.fields ??
                                                        const {},
                                                    enabled: _editable,
                                                    canMutate: acceptsInput,
                                                    onDraftChanged: _changed,
                                                  ),
                                              ],
                                            ),
                                          ),
                                          if (validation?.message
                                              case final message?)
                                            Text(message),
                                          FilledButton(
                                            onPressed: _editable
                                                ? () {
                                                    if (currentAction() &&
                                                        _editable) {
                                                      _preview();
                                                    }
                                                  }
                                                : null,
                                            child: const Text(
                                              'Preview changes',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: reviewWidth,
                                    child: EditorSection(
                                      title: 'Review and confirm',
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          if (state.phase ==
                                              SeriesEditPhase.ready)
                                            const Text(
                                              'Preview changes to review the exact proposal before saving.',
                                            ),
                                          ...review,
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            else ...[
                              if (_seedError == null &&
                                  state.phase != SeriesEditPhase.failed)
                                const Text('Loading scheduling context…'),
                              // Keep workflow status visible even if a form is not prepared.
                              ...review,
                            ],
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Formats the returned plan, not a projected example window or row forecast.
String _review(SeriesEditProposal proposal) {
  final rule = switch (proposal) {
    SuffixEditProposal p => p.preview.rule,
    WholeSeriesEditProposal p => p.preview.rule,
  };
  return [
    describeSchedule(rule),
    if (rule.frequency != null)
      'Repeat: ${recurrenceLabel(rule.frequency)}; missing dates: ${rule.invalidDatePolicy!.name}',
    if (proposal case SuffixEditProposal(:final preview)) ...[
      'Original slot: ${preview.cut.occurrence.original!.key}',
      if (preview.suffixCount != null)
        'Remaining suffix occurrences: ${preview.suffixCount}',
      if (rule.occurrenceLimit != null)
        'Stored anchor-relative count: ${rule.occurrenceLimit}',
    ],
    if (proposal case WholeSeriesEditProposal(:final preview)) ...[
      if (preview.historicalDeviceZone != null)
        'Historical timezone: ${preview.historicalDeviceZone}',
      'Stored rows: ${preview.retainedCount} retained, ${preview.retiringCount} retiring, ${preview.updatingCount} updating.',
      'These actions do not count future occurrences.',
    ],
  ].join('\n');
}
