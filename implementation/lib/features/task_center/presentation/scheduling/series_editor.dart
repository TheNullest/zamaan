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
import 'schedule_text.dart';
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
String _failure(BuildContext context, ScheduleEditError? reason) =>
    switch (reason) {
      ScheduleEditError.stale => ScheduleText.staleSeries.of(context),
      ScheduleEditError.notFound => ScheduleText.missingSeries.of(context),
      ScheduleEditError.invalid => ScheduleText.invalidSeries.of(context),
      ScheduleEditError.protected => ScheduleText.protectedSeries.of(context),
      ScheduleEditError.ambiguous => ScheduleText.ambiguousSeries.of(context),
      ScheduleEditError.timezone => ScheduleText.zoneSeries.of(context),
      ScheduleEditError.budget => ScheduleText.budgetSeries.of(context),
      null => ScheduleText.failedSeries.of(context),
    };

/// Owns UI context only. Repository and Cubit retain all policy and tokens.
final class _SeriesEditorState extends State<SeriesEditor> {
  /// Locates the confirmation section even when it follows the form vertically.
  final _reviewKey = GlobalKey();

  /// Brings a newly accepted preview into view on constrained layouts. A
  /// pending callback cannot scroll to a revoked, canceled or replaced review.
  void _revealReview(SeriesEditState state) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final view = _reviewKey.currentContext;
      if (!_owned ||
          view == null ||
          _openingPage?.isCurrent != true ||
          !identical(state, _cubit.state)) {
        return;
      }
      // An immediate reveal avoids a scroll animation competing with form edits.
      unawaited(Scrollable.ensureVisible(view, alignment: 0.1));
    });
  }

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
  final _seedFailures = <bool, ScheduleEditError?>{};

  /// Whether this scope must reload before preparing another preview.
  bool get _seedFailed => _seedFailures.containsKey(_suffix);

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
    if (_openingPage?.isActive != true || _seedFailed) return;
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
          () => _seedFailures[suffix] = error is ScheduleEditFailure
              ? error.reason
              : null,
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
    if (!canEdit() ||
        _picker != null ||
        form.draft.calendar != ScheduleCalendar.gregorian) {
      return;
    }
    final before = form.draft.text[ScheduleField.date];
    final initial = form.draft.gregorianPickerDate();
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
  /// An adaptive workspace retains form ownership and reveals each newly
  /// accepted preview after its confirmation controls are laid out.
  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SeriesEditCubit, SeriesEditState>(
      listenWhen: (previous, next) =>
          next.phase == SeriesEditPhase.confirming &&
          !identical(previous.proposal, next.proposal),
      listener: (_, state) => _revealReview(state),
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
            Text(ScheduleText.preparing.of(context)),
          if (state.phase == SeriesEditPhase.confirming &&
              proposal != null) ...[
            Semantics(
              liveRegion: true,
              child: Text(_review(context, proposal)),
            ),
            FilledButton(
              onPressed: () {
                if (!canEdit() || !identical(_cubit.state.proposal, proposal)) {
                  return;
                }
                _epoch++;
                unawaited(_cubit.confirm(proposal));
              },
              child: Text(ScheduleText.confirmChanges.of(context)),
            ),
            TextButton(
              onPressed: () {
                if (canEdit()) _cubit.cancel(proposal);
              },
              child: Text(ScheduleText.cancelPreview.of(context)),
            ),
          ],
          if (state.phase == SeriesEditPhase.submitting)
            Text(ScheduleText.savingSeries.of(context)),
        ];
        return Scaffold(
          appBar: AppBar(
            title: Text(ScheduleText.editSeries.of(context)),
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
                            Text(ScheduleText.unavailableProfile.of(context))
                          else if (state.phase == SeriesEditPhase.committed)
                            EditorSection(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(ScheduleText.seriesSaved.of(context)),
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
                                    child: Text(ScheduleText.done.of(context)),
                                  ),
                                ],
                              ),
                            )
                          else ...[
                            EditorSection(
                              title: ScheduleText.scope.of(context),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (_route.occurrenceId != null)
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        for (final suffix in [true, false])
                                          ChoiceChip(
                                            label: Text(
                                              suffix
                                                  ? ScheduleText.suffix.of(
                                                      context,
                                                    )
                                                  : ScheduleText.whole.of(
                                                      context,
                                                    ),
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
                                    Text(ScheduleText.whole.of(context)),
                                  if (!_suffix)
                                    Text(ScheduleText.preserve.of(context)),
                                  if (state.phase == SeriesEditPhase.failed ||
                                      _seedFailed)
                                    Text(
                                      _failure(
                                        context,
                                        _seedFailed
                                            ? _seedFailures[_suffix]
                                            : state.editFailure?.reason,
                                      ),
                                    ),
                                  if (state.phase !=
                                          SeriesEditPhase.submitting &&
                                      state.phase != SeriesEditPhase.loading)
                                    TextButton(
                                      onPressed: () {
                                        if (currentAction()) unawaited(_read());
                                      },
                                      child: Text(
                                        ScheduleText.reload.of(context),
                                      ),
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
                                      title: ScheduleText.changes.of(context),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          if (form.sourceRevision !=
                                                  observed?.revision ||
                                              form.initialObservation !=
                                                  observed?.revision)
                                            Text(
                                              scheduleCopy(
                                                context,
                                                'Draft retained from revision ${form.sourceRevision}. '
                                                    'Observed at initialization: ${form.initialObservation}. '
                                                    'Current observed revision: ${observed?.revision}.',
                                                'نسخهٔ پیش‌نویس: ${form.sourceRevision} · نسخه در آغاز: ${form.initialObservation} · نسخهٔ فعلی: ${observed?.revision}',
                                              ),
                                            ),
                                          if (_suffix)
                                            // Keep ink above the colored EditorSection surface.
                                            Material(
                                              type: MaterialType.transparency,
                                              child: SwitchListTile(
                                                title: Text(
                                                  ScheduleText.inherit.of(
                                                    context,
                                                  ),
                                                ),
                                                subtitle: Text(
                                                  _inherit
                                                      ? ScheduleText.inheritYes
                                                            .of(context)
                                                      : ScheduleText.inheritNo
                                                            .of(context),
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
                                              textDirection: TextDirection.ltr,
                                              onChanged: (_) {
                                                if (acceptsInput()) _changed();
                                              },
                                              decoration: InputDecoration(
                                                labelText: ScheduleText
                                                    .historicalZone
                                                    .of(context),
                                                helperText: ScheduleText
                                                    .historicalHelp
                                                    .of(context),
                                                helperMaxLines: 3,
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
                                                          ? ScheduleText
                                                                .hideDetails
                                                                .of(context)
                                                          : ScheduleText
                                                                .showDetails
                                                                .of(context),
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
                                          if (scheduleValidationText(
                                                context,
                                                validation?.message,
                                              )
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
                                            child: Text(
                                              ScheduleText.preview.of(context),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: reviewWidth,
                                    child: EditorSection(
                                      title: ScheduleText.review.of(context),
                                      key: _reviewKey,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          if (state.phase ==
                                              SeriesEditPhase.ready)
                                            Text(
                                              ScheduleText.reviewHelp.of(
                                                context,
                                              ),
                                            ),
                                          ...review,
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            else ...[
                              if (!_seedFailed &&
                                  state.phase != SeriesEditPhase.failed)
                                Text(ScheduleText.loadingContext.of(context)),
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
String _review(BuildContext context, SeriesEditProposal proposal) {
  final rule = switch (proposal) {
    SuffixEditProposal p => p.preview.rule,
    WholeSeriesEditProposal p => p.preview.rule,
  };
  return [
    scheduleRuleLabel(context, rule),
    if (rule.frequency != null)
      '${ScheduleText.repeat.of(context)}: ${scheduleRecurrenceName(context, rule.frequency)} · '
          '${ScheduleText.missingDates.of(context)}: ${(rule.invalidDatePolicy == InvalidDatePolicy.clamp ? ScheduleText.clampInvalid : ScheduleText.skipInvalid).of(context)}',
    if (proposal case SuffixEditProposal(:final preview)) ...[
      '${scheduleCopy(context, 'Original slot', 'نوبت اصلی')}: ${_cutLabel(context, preview.cut.occurrence.original!)}',
      if (preview.suffixCount != null)
        '${scheduleCopy(context, 'Remaining suffix occurrences', 'رخدادهای باقی‌مانده')}: ${preview.suffixCount}',
      if (rule.occurrenceLimit != null)
        '${scheduleCopy(context, 'Stored anchor-relative count', 'تعداد ثبت‌شده از تاریخ شروع')}: ${rule.occurrenceLimit}',
    ],
    if (proposal case WholeSeriesEditProposal(:final preview)) ...[
      if (preview.historicalDeviceZone != null)
        '${scheduleCopy(context, 'Historical timezone', 'منطقهٔ زمانی سوابق')}: ${preview.historicalDeviceZone}',
      scheduleCopy(
        context,
        'Stored rows: ${preview.retainedCount} retained, ${preview.retiringCount} retiring, ${preview.updatingCount} updating.',
        'رخدادهای ثبت‌شده: ${preview.retainedCount} حفظ، ${preview.retiringCount} خارج از برنامه و ${preview.updatingCount} به‌روزرسانی می‌شود.',
      ),
      scheduleCopy(
        context,
        'These actions do not count future occurrences.',
        'این اعداد شامل رخدادهای آینده نیستند.',
      ),
    ],
  ].join('\n');
}

/// Renders the original split slot rather than the moved effective placement.
String _cutLabel(BuildContext context, OriginalScheduleSlot slot) => [
  scheduleDateLabel(context, slot.date, slot.calendar),
  if (slot.minuteOfDay case final minute?) wallTimeLabel(minute),
].join(' · ');
