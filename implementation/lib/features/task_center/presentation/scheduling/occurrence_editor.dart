import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';

import '../../../reminders/presentation/occurrence_reminders.dart';
import '../../../reminders/presentation/reminder_scope.dart';
import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/entities/schedule/schedule_definition.dart';
import '../../domain/entities/schedule/schedule_edit.dart';
import '../../domain/entities/work_target.dart';
import '../../domain/usecases/schedule/schedule_edits.dart';
import 'occurrence_destination_draft.dart';
import 'schedule_draft.dart';
import 'schedule_text.dart';
import 'schedule_edit_cubit.dart';

/// Standalone editor for one captured structured occurrence. The caller pushes
/// this route and supplies dependencies, including the recovery-only scope.
/// Only repository acknowledgements produce a success state. A Done action
/// returns true to the caller; dismissal is not proof of a canceled write.
final class OccurrenceEditor extends StatefulWidget {
  /// Pins [schedule], [occurrenceId], [title] and [identity] to this route.
  /// [clock] must share the repository's civil-time context. [edits] is the
  /// existing application workflow, not a second repository or cache.
  /// [displayCalendar] formats effective placement and reminder dates.
  const OccurrenceEditor({
    super.key,
    required this.edits,
    required this.schedule,
    required this.occurrenceId,
    required this.title,
    required this.identity,
    required this.clock,
    this.restoreOnly = false,
    this.displayCalendar,
  });

  /// Application service injected at the composition boundary.
  final ScheduleEdits edits;

  /// Current revision captured at opening, not necessarily the source revision.
  final ScheduleDefinition schedule;

  /// Stable persisted occurrence ID.
  final String occurrenceId;

  /// Task/subtask display title from the opening owned context.
  final String title;

  /// Current local selection, observed to revoke old-profile presentation.
  final CurrentUserProvider identity;

  /// Civil clock shared with the edit repository.
  final DateTime Function() clock;

  /// Restricts discovery-route entry to restoring an active skip. If the skip
  /// disappears before observation/reload, no general edit is authorized.
  final bool restoreOnly;

  /// Captured calendar preference, independent from the stored rule calendar.
  final ScheduleCalendar? displayCalendar;

  /// Allocates one draft and command owner per route.
  @override
  State<OccurrenceEditor> createState() => _OccurrenceEditorState();
}

/// Owns the form controllers, disclosure and async seed reads. The published
/// Cubit alone manages command tokens, confirmation and mutation results.
final class _OccurrenceEditorState extends State<OccurrenceEditor> {
  /// Opening configuration remains fixed for the route lifetime.
  late final OccurrenceEditor _route;

  /// Route-owned E3-1 command workflow.
  late final ScheduleEditCubit _cubit;

  /// Selection changes revoke this route, even if the original owner returns.
  late final StreamSubscription<Object?> _profiles;

  /// Revoked routes never render or submit the previous owner's data again.
  bool _revoked = false;

  /// Refreshes derived missed labels without writing or rematerializing slots.
  Timer? _missedRefresh;

  /// Raw move draft survives disclosure, failure and explicit reload.
  OccurrenceDestinationDraft? _draft;

  /// Controllers are allocated once, including initially hidden fields.
  final _inputs = <ScheduleField, TextEditingController>{};

  /// Whether the move form is currently selected.
  bool _moving = false;

  /// Scroll anchor for the destination form.
  final _moveAnchor = GlobalKey();

  /// Scroll anchor for the placement change awaiting confirmation.
  final _reviewAnchor = GlobalKey();

  /// Scroll anchor for the execution change awaiting confirmation.
  final _executionAnchor = GlobalKey();

  /// Reveals the newly rendered step without changing the route, proposal or
  /// focus. Invalidated or revoked steps have no live scroll target.
  void _reveal(GlobalKey anchor) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_owned || anchor.currentContext == null) return;
      unawaited(
        Scrollable.ensureVisible(
          anchor.currentContext!,
          alignment: .08,
          duration: const Duration(milliseconds: 180),
        ),
      );
    });
  }

  /// Local disclosure independent of the profile's display mode.
  bool _expanded = false;

  /// Show contextual validation errors after an attempted proposal.
  bool _reviewed = false;

  /// A pending base-rule lookup blocks actions until its context is checked.
  bool _seeding = false;

  /// Invalidation token for reads outside the command Cubit.
  int _seedGeneration = 0;

  /// Safe error from seed lookup or proposal construction, not raw diagnostics.
  String? _seedError;

  /// Typed seed rejection for rendering recovery guidance in the live locale.
  ScheduleEditError? _seedRejection;

  /// Checks live identity as well as the irreversible revocation flag.
  bool get _owned =>
      !_revoked &&
      _route.schedule.ownerId.isNotEmpty &&
      _route.identity.userId == _route.schedule.ownerId;

  /// Starts observation only for the pinned owner; no command is issued here.
  @override
  void initState() {
    super.initState();
    _route = widget;
    _cubit = ScheduleEditCubit(
      edits: _route.edits,
      schedule: _route.schedule,
      occurrenceId: _route.occurrenceId,
      clock: _route.clock,
    );
    _revoked = !_owned;
    _profiles = _route.identity.userChanges.listen(
      (user) {
        if (user?.id != _route.schedule.ownerId) _revoke();
      },
      onError: (Object _) => _revoke(),
      onDone: _revoke,
    );
    if (_owned) unawaited(_cubit.load());
    _missedRefresh = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && _owned) setState(() {});
    });
  }

  /// A different opening identity must receive a fresh route/state, not reuse
  /// old controllers or proposals through a parent rebuild.
  @override
  void didUpdateWidget(covariant OccurrenceEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.schedule != _route.schedule ||
        widget.occurrenceId != _route.occurrenceId ||
        widget.restoreOnly != _route.restoreOnly ||
        !identical(widget.identity, _route.identity) ||
        !identical(widget.edits, _route.edits)) {
      _revoke();
    }
  }

  /// Hides all old-owner content and invalidates pending reads/confirmation.
  /// An already-started storage transaction is not canceled by this action.
  void _revoke() {
    if (!mounted || _revoked) return;
    setState(() {
      _revoked = true;
      _seedGeneration++;
    });
    _cancelProposal();
  }

  /// Releases the route's controllers and observers, not the shared service.
  @override
  void dispose() {
    _seedGeneration++;
    _missedRefresh?.cancel();
    unawaited(_profiles.cancel());
    for (final controller in _inputs.values) {
      controller.dispose();
    }
    unawaited(_cubit.close());
    super.dispose();
  }

  /// Cancels only the currently pending exact proposal, if any.
  void _cancelProposal() {
    if (_cubit.state.proposal case final proposal?) _cubit.cancel(proposal);
    if (_cubit.state.completionProposal case final proposal?) {
      _cubit.cancelCompletion(proposal);
    }
  }

  /// The UI may edit input in either ready or confirming state. All changes
  /// cancel pending confirmation before touching raw values.
  bool get _canChange {
    final state = _cubit.state;
    final observed = state.observed;
    return _owned &&
        !_seeding &&
        _seedError == null &&
        observed != null &&
        !_readOnly(observed) &&
        (state.phase == ScheduleEditPhase.ready ||
            state.phase == ScheduleEditPhase.confirming);
  }

  /// Changes one draft input, invalidating a confirmation even if the value
  /// becomes invalid. Hidden input is retained by the draft and controllers.
  void _change(VoidCallback change) {
    if (!_canChange) return;
    _cancelProposal();
    setState(change);
  }

  /// Rechecks the original observation after a segment read. The repository's
  /// eventual transaction remains the final authority; this only avoids seeding
  /// the form from a mismatched asynchronous read.
  bool _sameObservation(OccurrenceEditState a, OccurrenceEditState b) =>
      a.schedule == b.schedule &&
      a.occurrence == b.occurrence &&
      a.occurrence.moved == b.occurrence.moved &&
      a.occurrence.protected == b.occurrence.protected &&
      a.version == b.version &&
      (a.exception == null) == (b.exception == null) &&
      a.exception?.nominalKey == b.exception?.nominalKey &&
      a.exception?.version == b.exception?.version &&
      a.exception?.destination == b.exception?.destination;

  /// True only while a seed read still belongs to the observed route state.
  bool _currentSeed(int generation, ScheduleEditState state) =>
      mounted &&
      _owned &&
      generation == _seedGeneration &&
      identical(_cubit.state, state);

  /// Opens a move draft. Stored move intent takes precedence over the base
  /// rule. Ordinary occurrences need the unique effective segment, not the
  /// latest series rule. A second observation brackets that read. Only an
  /// accepted seed can reveal the destination form.
  Future<void> _openMove() async {
    if (!_canChange || _skipped(_cubit.state.observed!)) return;
    _cancelProposal();
    if (_draft != null) {
      setState(() => _moving = true);
      _reveal(_moveAnchor);
      return;
    }
    final state = _cubit.state;
    final observed = state.observed!;
    final generation = ++_seedGeneration;
    setState(() => _seeding = true);
    try {
      var segments = <ScheduleSegment>[];
      if (observed.exception == null) {
        final result = await _route.edits.repository.segmentsFor(
          observed.schedule,
        );
        if (!_currentSeed(generation, state)) return;
        segments = result.fold((failure) => throw failure, (value) => value);
        final check = await _route.edits.observe(
          observed.schedule,
          observed.occurrence.id,
        );
        if (!_currentSeed(generation, state)) return;
        final current = check.fold(
          (failure) => throw failure,
          (value) => value,
        );
        if (!_sameObservation(observed, current)) {
          throw ScheduleEditFailure(
            ScheduleEditError.stale,
            'Occurrence changed while preparing the form. Reload before editing.',
          );
        }
      }
      if (!_currentSeed(generation, state)) return;
      final draft = OccurrenceDestinationDraft(
        seedOccurrenceDestination(observed, segments),
      );
      setState(() {
        _draft = draft;
        for (final field in OccurrenceDestinationDraft.fields) {
          _inputs[field] = TextEditingController(text: draft.value(field));
        }
        _moving = true;
      });
      _reveal(_moveAnchor);
    } catch (error) {
      if (!_currentSeed(generation, state)) return;
      setState(() {
        _seedRejection = error is ScheduleEditFailure ? error.reason : null;
        _seedError = error is ScheduleEditFailure ? error.message : 'Could not establish the occurrence’s scheduling intent. Reload before editing.';
      });
    } finally {
      if (mounted && generation == _seedGeneration) {
        setState(() => _seeding = false);
      }
    }
  }

  /// Explicit recovery invalidates seed reads and proposals but keeps the raw
  /// form intact. A fresh confirmation is required after every rejection.
  void _reload() {
    if (!_owned || _cubit.state.phase == ScheduleEditPhase.submitting) return;
    setState(() {
      _seedGeneration++;
      _seeding = false;
      _seedError = null;
      _seedRejection = null;
    });
    unawaited(_cubit.reload());
  }

  /// Constructs a proposal through the existing Cubit after form validation.
  /// Nothing is persisted until the separate confirmation action.
  void _prepare(
    OccurrenceEditAction action, {
    ScheduleDestination? destination,
  }) {
    if (!_canChange) return;
    final observed = _cubit.state.observed!;
    if (_skipped(observed) && action != OccurrenceEditAction.restore) {
      return;
    }

    if (action == OccurrenceEditAction.restore && observed.exception == null) {
      return;
    }
    try {
      _cubit.prepare(action, destination: destination);
    } catch (_) {
      _cancelProposal();
      setState(
        () => _seedError =
            'Could not prepare this change. Reload before editing.',
      );
    }
  }

  /// Validates only destination intent; no timezone projection occurs here.
  void _reviewMove() {
    if (!_canChange || _draft == null || _skipped(_cubit.state.observed!)) {
      return;
    }
    _cancelProposal();
    final validation = _draft!.validate();
    setState(() {
      _reviewed = true;
      if (validation.fields.containsKey(ScheduleField.zone)) _expanded = true;
    });
    if (validation.destination case final destination?) {
      FocusScope.of(context).unfocus();
      _prepare(OccurrenceEditAction.move, destination: destination);
    }
  }

  /// Switches action without discarding a partially typed move destination.
  void _otherAction(OccurrenceEditAction action) {
    if (!_canChange) return;
    _change(() => _moving = false);
    _prepare(action);
  }

  /// Confirms exactly the immutable proposal displayed below. The Cubit rejects
  /// replay, replacement and duplicate submission independently of button state.
  void _confirm(OccurrenceEditProposal proposal) {
    if (proposal.storedPlacement) {
      if (!_canReviewHistorical(proposal.action)) return;
      unawaited(_cubit.confirm(proposal, current: () => mounted && _owned));
      return;
    }
    if (!_canChange) return;
    unawaited(_cubit.confirm(proposal));
  }

  /// Offers only the stored-placement action that fits the observed slot.
  /// The repository still checks source compatibility and linked activity.
  OccurrenceEditAction? _historicalAction(OccurrenceEditState observed) {
    final item = observed.occurrence;
    if (observed.schedule.lifecycleRetired ||
        !_cubit.supportsHistoricalSuppression ||
        item.original == null ||
        item.state != ScheduledOccurrenceState.planned) {
      return null;
    }
    final missed = item.isMissedAt(_route.clock());
    if (_skipped(observed) && (missed || item.protected)) {
      return OccurrenceEditAction.restore;
    }
    if (!_route.restoreOnly && missed && observed.exception == null) {
      return OccurrenceEditAction.skip;
    }
    return null;
  }

  /// Only the active observation and a live route may prepare or confirm.
  bool _canReviewHistorical(OccurrenceEditAction action) {
    final state = _cubit.state;
    final observed = state.observed;
    return _owned &&
        !_seeding &&
        _seedError == null &&
        observed != null &&
        _historicalAction(observed) == action &&
        (state.phase == ScheduleEditPhase.ready ||
            state.phase == ScheduleEditPhase.confirming);
  }

  /// Keeps move input untouched while preparing an explicit historical action.
  void _reviewHistorical(OccurrenceEditAction action) {
    if (!_canReviewHistorical(action)) return;
    _cancelProposal();
    setState(() => _moving = false);
    _cubit.prepare(action, storedPlacement: true);
  }

  /// Execution actions are independent of placement edit protection. An
  /// elapsed or activity-linked slot may be completed; a skipped, cancelled,
  /// legacy or restore-only slot cannot use these controls.
  bool _completionEligible(OccurrenceEditState observed) =>
      _cubit.supportsCompletion &&
      !observed.schedule.lifecycleRetired &&
      !_route.restoreOnly &&
      !_skipped(observed) &&
      observed.occurrence.original != null &&
      observed.occurrence.state != ScheduledOccurrenceState.cancelled;

  /// Whether the exact route may offer a new execution proposal.
  bool get _canReviewCompletion {
    final state = _cubit.state;
    final observed = state.observed;
    return _owned &&
        !_seeding &&
        _seedError == null &&
        observed != null &&
        _completionEligible(observed) &&
        (state.phase == ScheduleEditPhase.ready ||
            state.phase == ScheduleEditPhase.confirming);
  }

  /// Switches to execution confirmation while retaining raw move input.
  void _reviewCompletion() {
    if (!_canReviewCompletion) return;
    _cancelProposal();
    setState(() => _moving = false);
    _cubit.prepareCompletion();
  }

  /// Starts one confirmed transaction with the route's irreversible authority.
  void _confirmCompletion(OccurrenceCompletionProposal proposal) {
    if (!_canReviewCompletion) return;
    unawaited(
      _cubit.confirmCompletion(proposal, current: () => mounted && _owned),
    );
  }

  /// Selects lifecycle copy without affecting the stored calendar or status.
  String _lifecycleText(BuildContext context, String en, String fa) =>
      Localizations.maybeLocaleOf(context)?.languageCode == 'fa' ? fa : en;

  /// Renders the persisted status or a clock-derived missed condition. A skip
  /// already has its own explicit presentation and is never called missed.
  String _executionLabel(BuildContext context, OccurrenceEditState observed) {
    if (!_skipped(observed) && observed.occurrence.isMissedAt(_route.clock())) {
      return _lifecycleText(context, 'missed', 'ازدست‌رفته');
    }
    return switch (observed.occurrence.state) {
      ScheduledOccurrenceState.planned => _lifecycleText(
        context,
        'planned',
        'برنامه‌ریزی‌شده',
      ),
      ScheduledOccurrenceState.completed => _lifecycleText(
        context,
        'completed',
        'انجام‌شده',
      ),
      ScheduledOccurrenceState.cancelled => _lifecycleText(
        context,
        'cancelled',
        'لغوشده',
      ),
    };
  }

  /// Displays the exact confirmation inline, so profile revocation also hides
  /// the proposed action. No completion is implied by recorded work.
  Widget _executionConfirmation(
    BuildContext context,
    OccurrenceCompletionProposal proposal,
  ) => EditorSection(
    title: _lifecycleText(
      context,
      'Confirm execution change',
      'تأیید وضعیت اجرا',
    ),
    child: _stack([
      Text(
        proposal.completed
            ? _lifecycleText(
                context,
                'Complete only this occurrence. Stop its running or paused timer first. Other occurrences, tasks and goals remain unchanged.',
                'فقط این رخداد را انجام‌شده کنید. ابتدا زمان‌سنج در حال اجرا یا متوقف موقت آن را پایان دهید. سایر رخدادها، کارها و اهداف تغییر نمی‌کنند.',
              )
            : _lifecycleText(
                context,
                'Reopen this occurrence to planned. Its stored placement and recorded work remain unchanged.',
                'این رخداد به وضعیت برنامه‌ریزی‌شده بازمی‌گردد. زمان‌بندی ثبت‌شده و فعالیت‌های آن حفظ می‌شوند.',
              ),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton(
            onPressed: _owned ? () => _cubit.cancelCompletion(proposal) : null,
            child: Text(ScheduleText.cancelChange.of(context)),
          ),
          FilledButton(
            onPressed: _canReviewCompletion
                ? () => _confirmCompletion(proposal)
                : null,
            child: Text(
              proposal.completed
                  ? _lifecycleText(context, 'Confirm completion', 'تأیید انجام')
                  : _lifecycleText(
                      context,
                      'Confirm reopening',
                      'تأیید بازگشایی',
                    ),
            ),
          ),
        ],
      ),
    ]),
  );

  /// Positive persisted protection is sufficient to suppress edit controls;
  /// absence of that evidence never promises temporal eligibility.
  bool _readOnly(OccurrenceEditState observed) =>
      observed.schedule.lifecycleRetired ||
      (_route.restoreOnly && !_skipped(observed)) ||
      observed.occurrence.protected ||
      observed.occurrence.state != ScheduledOccurrenceState.planned ||
      observed.occurrence.original == null;

  /// True for explicit suppression, not cancellation or completed execution.
  bool _skipped(OccurrenceEditState observed) =>
      observed.exception != null && observed.exception!.destination == null;

  /// Maps the existing typed edit rejection to a recovery hint without parsing
  /// repository messages. Reload never authorizes or retries a rejected command.
  String _recoveryHint(
    BuildContext context,
    ScheduleEditError reason,
  ) => switch (reason) {
    ScheduleEditError.invalid => ScheduleText.invalidOccurrence.of(context),
    ScheduleEditError.notFound => ScheduleText.missingOccurrence.of(context),
    ScheduleEditError.stale => ScheduleText.staleOccurrence.of(context),
    ScheduleEditError.protected => ScheduleText.protectedOccurrence.of(context),
    ScheduleEditError.ambiguous => ScheduleText.ambiguousOccurrence.of(context),
    ScheduleEditError.timezone => ScheduleText.zoneOccurrence.of(context),
    ScheduleEditError.budget => ScheduleText.budgetOccurrence.of(context),
  };

  /// Formats the persisted placement in the calendar the user opened.
  String _placement(BuildContext context, ScheduleOccurrence row) =>
      schedulePlacementLabel(
        context,
        row,
        _route.displayCalendar ??
            row.original?.calendar ??
            _route.schedule.rule.calendar,
      );

  /// Responsive route using shared semantic theme and spacing. Confirmation
  /// stays inline so owner revocation hides it together with the old details.
  /// Opening a checked proposal brings the relevant confirmation into view.
  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<ScheduleEditCubit, ScheduleEditState>(
    bloc: _cubit,
    listenWhen: (previous, current) =>
        (current.proposal != null && previous.proposal != current.proposal) ||
        (current.completionProposal != null &&
            previous.completionProposal != current.completionProposal),
    listener: (_, state) => _reveal(
      state.completionProposal == null ? _reviewAnchor : _executionAnchor,
    ),
    builder: (context, state) {
      final preferences = DisplayModeScope.watch(context);
      final advanced = preferences?.mode == DisplayMode.advanced;
      final owned = _owned;
      final submitting = state.phase == ScheduleEditPhase.submitting;
      final reminders = ReminderScope.maybeOf(context);
      final observed = state.observed;
      return PopScope(
        canPop: !owned || !submitting,
        child: Scaffold(
          appBar: AppBar(
            title: Text(ScheduleText.details.of(context)),
            actions: [
              if (owned && !submitting)
                const Padding(
                  padding: EdgeInsetsDirectional.only(end: 8),
                  child: Center(child: DisplayModePicker(compact: true)),
                ),
            ],
          ),
          body: SafeArea(
            child: !owned
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(ZamaanDesign.space),
                      child: Text(ScheduleText.occProfile.of(context)),
                    ),
                  )
                : Align(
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
                          final moveVisible =
                              _moving &&
                              _draft != null &&
                              (observed == null || !_skipped(observed)) &&
                              state.phase != ScheduleEditPhase.committed;
                          final reminderVisible =
                              reminders != null && observed != null;
                          final wide =
                              (moveVisible || reminderVisible) &&
                              width >=
                                  ZamaanDesign.splitWidth *
                                      MediaQuery.textScalerOf(context).scale(1);
                          final left = wide
                              ? (width - ZamaanDesign.gutter) * .44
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
                                  child: _details(
                                    context,
                                    state,
                                    advanced,
                                    preferences,
                                  ),
                                ),
                                if (moveVisible)
                                  SizedBox(
                                    key: _moveAnchor,
                                    width: right,
                                    child: _form(context, advanced, _canChange),
                                  ),
                                if (state.phase ==
                                        ScheduleEditPhase.confirming &&
                                    state.proposal != null)
                                  SizedBox(
                                    key: _reviewAnchor,
                                    width: width,
                                    child: _confirmation(
                                      context,
                                      state.proposal!,
                                    ),
                                  ),
                                if (reminderVisible)
                                  SizedBox(
                                    width: moveVisible ? width : right,
                                    child: OccurrenceReminders(
                                      key: ObjectKey(observed),
                                      scope: reminders,
                                      observed: observed,
                                      calendar:
                                          _route.displayCalendar ??
                                          observed.schedule.rule.calendar,
                                      editable:
                                          !_route.restoreOnly &&
                                          !moveVisible &&
                                          !_readOnly(observed) &&
                                          (state.phase ==
                                                  ScheduleEditPhase.ready ||
                                              state.phase ==
                                                  ScheduleEditPhase.committed),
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
        ),
      );
    },
  );

  /// Shows loading/failure distinctly from an observed or committed record.
  /// A failed reload never makes the retained draft a fresh authorization.
  Widget _details(
    BuildContext context,
    ScheduleEditState state,
    bool advanced,
    DisplayPreferences? preferences,
  ) {
    final observed = state.observed;
    final committed = state.phase == ScheduleEditPhase.committed;
    final loading =
        state.phase == ScheduleEditPhase.loading ||
        state.phase == ScheduleEditPhase.initial;
    final submitting = state.phase == ScheduleEditPhase.submitting;
    final skipped = observed != null && _skipped(observed);
    final readOnly = observed != null && _readOnly(observed);
    final historical = observed == null ? null : _historicalAction(observed);
    final enabled = _canChange && !readOnly;
    return EditorSection(
      title: _route.title,
      child: _stack([
        Text(
          [
            ScheduleText.onlyOccurrence.of(context),
            _route.schedule.target.kind == WorkTargetKind.task
                ? scheduleCopy(context, 'Task', 'کار')
                : scheduleCopy(context, 'Subtask', 'زیرکار'),
          ].join(' · '),
        ),
        if (observed != null) ...[
          Text(
            skipped
                ? ScheduleText.skippedPlacement.of(context)
                : ScheduleText.effectivePlacement.of(context),
          ),
          Text(
            _placement(context, observed.occurrence),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            '${_lifecycleText(context, 'Execution status', 'وضعیت اجرا')}: ${_executionLabel(context, observed)}',
          ),
          if (observed.exception?.destination != null)
            Text(ScheduleText.moved.of(context)),
          if (observed.exception?.destination case final destination?)
            Text(scheduleDestinationLabel(context, destination)),
          if (advanced) ...[
            if (observed.occurrence.original case final slot?)
              Text(
                '${scheduleCopy(context, 'Original slot', 'نوبت اصلی')}: ${scheduleDateLabel(context, slot.date, slot.calendar)}${slot.minuteOfDay == null ? '' : ' · ${wallTimeLabel(slot.minuteOfDay!)}'}',
              ),
            Text(
              '${scheduleCopy(context, 'Source revision', 'نسخهٔ مبدأ')}: ${observed.occurrence.scheduleRevision} · ${scheduleCopy(context, 'Current revision', 'نسخهٔ فعلی')}: ${observed.schedule.revision}',
            ),
            Text(
              '${scheduleCopy(context, 'Exception version', 'نسخهٔ استثنا')}: ${observed.version}',
            ),
            if (observed.occurrence.placement.resolvedTimezone case final zone?)
              Text(
                '${scheduleCopy(context, 'Stored resolved zone', 'منطقهٔ زمانی ثبت‌شده')}: $zone',
              ),
          ],
          if (observed.schedule.lifecycleRetired)
            Text(
              scheduleCopy(
                context,
                'This schedule is retired. Recorded activity is available.',
                'این برنامه متوقف شده است. فعالیت ثبت‌شده در دسترس است.',
              ),
            )
          else if (readOnly && !committed)
            Text(
              _route.restoreOnly && !skipped
                  ? ScheduleText.noLongerSkipped.of(context)
                  : ScheduleText.readOnly.of(context),
            ),
        ],
        if (loading || submitting || _seeding)
          LinearProgressIndicator(
            semanticsLabel: submitting
                ? ScheduleText.savingChange.of(context)
                : ScheduleText.loadingOccurrence.of(context),
          ),
        if (state.failure case final failure?)
          Text(
            state.editFailure == null
                ? scheduleCopy(
                    context,
                    failure.message,
                    'عملیات رخداد انجام نشد. دوباره بارگیری کنید.',
                  )
                : _recoveryHint(context, state.editFailure!.reason),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (_seedError case final error?)
          Text(
            scheduleCopy(
              context,
              error,
              _seedRejection == null
                  ? 'آماده‌سازی تغییر ممکن نیست. رخداد را دوباره بارگیری کنید.'
                  : _recoveryHint(context, _seedRejection!),
            ),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (state.phase == ScheduleEditPhase.failed || _seedError != null)
          OutlinedButton(
            onPressed: _reload,
            child: Text(ScheduleText.reloadOccurrence.of(context)),
          ),
        if (preferences?.error case final error?) ...[
          Text(scheduleCopy(context, error, 'حالت نمایش در دسترس نیست.')),
          TextButton(
            onPressed: preferences!.retry,
            child: Text(ScheduleText.reloadMode.of(context)),
          ),
        ],
        if (committed) ...[
          Text(ScheduleText.occSaved.of(context)),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(ScheduleText.done.of(context)),
          ),
        ] else if (observed != null && !readOnly && historical == null) ...[
          if (!skipped) ...[
            FilledButton(
              onPressed: enabled ? _openMove : null,
              child: Text(ScheduleText.move.of(context)),
            ),
            OutlinedButton(
              onPressed: enabled
                  ? () => _otherAction(OccurrenceEditAction.skip)
                  : null,
              child: Text(ScheduleText.skip.of(context)),
            ),
          ],
          if (observed.exception != null)
            OutlinedButton(
              onPressed: enabled
                  ? () => _otherAction(OccurrenceEditAction.restore)
                  : null,
              child: Text(ScheduleText.restore.of(context)),
            ),
        ],
        if (!committed && historical != null)
          OutlinedButton(
            onPressed: _canReviewHistorical(historical)
                ? () => _reviewHistorical(historical)
                : null,
            child: Text(
              historical == OccurrenceEditAction.skip
                  ? _lifecycleText(
                      context,
                      'Skip missed occurrence',
                      'رد کردن رخداد ازدست‌رفته',
                    )
                  : _lifecycleText(
                      context,
                      'Restore stored occurrence',
                      'بازگرداندن رخداد ثبت‌شده',
                    ),
            ),
          ),
        if (!committed &&
            observed != null &&
            _completionEligible(observed)) ...[
          OutlinedButton(
            onPressed: _canReviewCompletion ? _reviewCompletion : null,
            child: Text(
              observed.occurrence.state == ScheduledOccurrenceState.completed
                  ? _lifecycleText(
                      context,
                      'Reopen occurrence',
                      'بازگشایی رخداد',
                    )
                  : _lifecycleText(
                      context,
                      'Complete occurrence',
                      'انجام رخداد',
                    ),
            ),
          ),
          if (state.phase == ScheduleEditPhase.confirming &&
              state.completionProposal != null)
            KeyedSubtree(
              key: _executionAnchor,
              child: _executionConfirmation(context, state.completionProposal!),
            ),
        ],
        Text(ScheduleText.retainWork.of(context)),
      ]),
    );
  }

  /// Closes move disclosure without discarding raw input or writing anything.
  void _closeMove() {
    if (!_owned || _cubit.state.phase == ScheduleEditPhase.submitting) return;
    if (_cubit.state.proposal?.action == OccurrenceEditAction.move) {
      _cancelProposal();
    }
    setState(() => _moving = false);
  }

  /// Uses the once-only adapter; hidden values remain in the same controllers.
  /// Calendar changes retain entered numbers, matching the existing editor.
  Widget _form(BuildContext context, bool advanced, bool enabled) {
    final draft = _draft!;
    final details = advanced || _expanded;
    final errors = _reviewed ? draft.validate() : null;
    // A reloaded occurrence may now be protected even if an old draft exists.
    final observed = _cubit.state.observed;
    final editable = enabled && observed != null && !_readOnly(observed);
    return EditorSection(
      title: ScheduleText.moveDestination.of(context),
      child: _stack([
        Text(scheduleCalendarName(context, draft.calendar)),
        _input(
          context,
          ScheduleField.date,
          errors,
          editable,
          hint: 'YYYY-MM-DD',
        ),
        _choice<ScheduleShape>(ScheduleText.shape.of(context), draft.shape, {
          ScheduleShape.date: ScheduleText.dateOnly.of(context),
          ScheduleShape.point: ScheduleText.point.of(context),
          ScheduleShape.range: ScheduleText.range.of(context),
        }, editable ? (value) => _change(() => draft.shape = value) : null),
        if (draft.shape != ScheduleShape.date)
          _input(context, ScheduleField.start, errors, editable, hint: 'HH:MM'),
        if (draft.shape == ScheduleShape.range) ...[
          _input(context, ScheduleField.end, errors, editable, hint: 'HH:MM'),
          _choice<bool>(
            ScheduleText.rangeEnds.of(context),
            draft.overnight,
            {
              false: ScheduleText.sameDay.of(context),
              true: ScheduleText.nextDay.of(context),
            },
            editable ? (value) => _change(() => draft.overnight = value) : null,
          ),
        ],
        if (draft.shape != ScheduleShape.date)
          Text(
            draft.zone == ScheduleZoneMode.fixed
                ? '${ScheduleText.fixed.of(context)} · ${draft.value(ScheduleField.zone)}'
                : ScheduleText.followZone.of(context),
          ),
        if (!advanced)
          TextButton(
            onPressed: editable
                ? () => setState(() => _expanded = !_expanded)
                : null,
            child: Text(
              _expanded
                  ? ScheduleText.hideAdvanced.of(context)
                  : ScheduleText.showAdvanced.of(context),
            ),
          ),
        if (details) ...[
          _choice<ScheduleCalendar>(
            ScheduleText.calendar.of(context),
            draft.calendar,
            {
              for (final calendar in ScheduleCalendar.values)
                calendar: scheduleCalendarName(context, calendar),
            },
            editable ? (value) => _change(() => draft.calendar = value) : null,
          ),
          Text(ScheduleText.destinationCalendarHelp.of(context)),
          if (draft.shape != ScheduleShape.date) ...[
            _choice<ScheduleZoneMode>(
              ScheduleText.zone.of(context),
              draft.zone,
              {
                ScheduleZoneMode.device: ScheduleText.device.of(context),
                ScheduleZoneMode.fixed: ScheduleText.fixed.of(context),
              },
              editable ? (value) => _change(() => draft.zone = value) : null,
            ),
            if (draft.zone == ScheduleZoneMode.fixed)
              _input(
                context,
                ScheduleField.zone,
                errors,
                editable,
                hint: 'Asia/Tehran',
              ),
          ],
        ],
        if (scheduleValidationText(context, errors?.message)
            case final message?)
          Text(message),
        FilledButton(
          onPressed: editable ? _reviewMove : null,
          child: Text(ScheduleText.reviewMove.of(context)),
        ),
        TextButton(
          onPressed: _cubit.state.phase == ScheduleEditPhase.submitting
              ? null
              : _closeMove,
          child: Text(
            scheduleCopy(context, 'Close move form', 'بستن فرم جابه‌جایی'),
          ),
        ),
      ]),
    );
  }

  /// Displays the exact confirmed intent. No projected UTC destination or
  /// successful restoration is promised until the repository acknowledges it.
  /// Reminder consequences describe committed eligibility, not device delivery.
  Widget _confirmation(
    BuildContext context,
    OccurrenceEditProposal proposal,
  ) => EditorSection(
    title: proposal.storedPlacement
        ? _lifecycleText(
            context,
            'Review historical change',
            'بررسی تغییر رخداد گذشته',
          )
        : switch (proposal.action) {
            OccurrenceEditAction.move => scheduleCopy(
              context,
              'Confirm move',
              'تأیید جابه‌جایی',
            ),
            OccurrenceEditAction.skip => scheduleCopy(
              context,
              'Confirm skip',
              'تأیید رد کردن',
            ),
            OccurrenceEditAction.restore => scheduleCopy(
              context,
              'Confirm restore',
              'تأیید بازگردانی',
            ),
          },
    child: _stack([
      Text(
        '${scheduleCopy(context, 'Current stored placement', 'زمان‌بندی ثبت‌شده')} · ${_placement(context, proposal.observed.occurrence)}',
      ),
      if (proposal.storedPlacement)
        Text(
          proposal.action == OccurrenceEditAction.skip
              ? _lifecycleText(
                  context,
                  'Hide this missed occurrence. Its exact placement and recurrence identity are retained.',
                  'این رخداد ازدست‌رفته پنهان می‌شود؛ زمان‌بندی و شناسه تکرار آن حفظ می‌شود.',
                )
              : _lifecycleText(
                  context,
                  'Reveal the stored occurrence without moving it or replaying past reminders. Restoration is checked before saving.',
                  'رخداد ثبت‌شده بدون جابه‌جایی یا ارسال یادآوری گذشته بازمی‌گردد. امکان بازگردانی پیش از ذخیره بررسی می‌شود.',
                ),
        )
      else
        switch (proposal.action) {
          OccurrenceEditAction.move => Text(
            '${scheduleDestinationLabel(context, proposal.destination!)}\n'
            '${scheduleCopy(context, 'Final timezone and historical checks occur when confirmed.', 'منطقهٔ زمانی و سوابق هنگام تأیید بررسی می‌شوند.')}',
          ),
          OccurrenceEditAction.skip => Text(ScheduleText.skipHelp.of(context)),
          OccurrenceEditAction.restore => Text(
            ScheduleText.restoreHelp.of(context),
          ),
        },
      Text(ScheduleText.onlyOccurrence.of(context)),
      if (!proposal.storedPlacement)
        Text(switch (proposal.action) {
          OccurrenceEditAction.move => _lifecycleText(
            context,
            'Future reminders follow the new placement after the move is saved.',
            'پس از ذخیرهٔ جابه‌جایی، یادآورهای آینده از زمان‌بندی جدید پیروی می‌کنند.',
          ),
          OccurrenceEditAction.skip => _lifecycleText(
            context,
            'Pending reminders for this occurrence will be removed.',
            'یادآورهای در انتظار برای این رخداد حذف می‌شوند.',
          ),
          OccurrenceEditAction.restore => _lifecycleText(
            context,
            'Eligible future reminders can be scheduled again after restoration.',
            'پس از بازگردانی، یادآورهای واجد شرایطِ آینده می‌توانند دوباره زمان‌بندی شوند.',
          ),
        }),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton(
            onPressed: _owned ? () => _cubit.cancel(proposal) : null,
            child: Text(ScheduleText.cancelChange.of(context)),
          ),
          FilledButton(
            onPressed: _owned ? () => _confirm(proposal) : null,
            child: Text(
              proposal.storedPlacement
                  ? _lifecycleText(
                      context,
                      'Confirm historical change',
                      'تأیید تغییر رخداد گذشته',
                    )
                  : ScheduleText.confirmChange.of(context),
            ),
          ),
        ],
      ),
    ]),
  );

  /// Retains raw values and associates errors with their visible field.
  Widget _input(
    BuildContext context,
    ScheduleField field,
    DestinationValidation? errors,
    bool enabled, {
    required String hint,
  }) => TextField(
    key: ValueKey(field),
    controller: _inputs[field],
    enabled: enabled,
    textDirection: TextDirection.ltr,
    keyboardType: field == ScheduleField.zone
        ? TextInputType.text
        : TextInputType.datetime,
    decoration: InputDecoration(
      labelText: scheduleFieldName(context, field),
      hintText: hint,
      errorText: scheduleValidationText(context, errors?.fields[field]),
      errorMaxLines: 3,
      border: const OutlineInputBorder(),
    ),
    onChanged: (value) => _change(() => _draft!.update(field, value)),
  );

  /// Controlled full-width choice, following the existing editor convention.
  Widget _choice<T extends Object>(
    String label,
    T value,
    Map<T, String> options,
    ValueChanged<T>? change,
  ) => InputDecorator(
    decoration: InputDecoration(
      labelText: label,
      enabled: change != null,
      border: const OutlineInputBorder(),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        value: value,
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
                if (next != null) change(next);
              },
      ),
    ),
  );

  /// Shared vertical spacing; wrapping actions avoid narrow-screen overflow.
  Widget _stack(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, child) in children.indexed) ...[
        if (index != 0) const SizedBox(height: ZamaanDesign.space),
        child,
      ],
    ],
  );
}
