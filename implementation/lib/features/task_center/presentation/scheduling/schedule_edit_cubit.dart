import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zamaan/core/error/exceptions/failure.dart';
import 'package:zamaan/core/error/exceptions/local_exception.dart';

import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/entities/schedule/schedule_definition.dart';
import '../../domain/entities/schedule/schedule_edit.dart';
import '../../domain/usecases/schedule/schedule_edits.dart';

/// Lifecycle of a route-owned single-occurrence edit, not execution status.
enum ScheduleEditPhase {
  /// The route has not yet read its captured occurrence.
  initial,

  /// A read is in flight; no mutation or confirmation is permitted.
  loading,

  /// An owned occurrence has been observed and can be proposed for editing.
  ready,

  /// A specific immutable proposal awaits explicit user confirmation.
  confirming,

  /// The confirmed command is in flight; repeated commands are ignored.
  submitting,

  /// An operation failed; explicitly reload before proposing another mutation.
  failed,

  /// Storage acknowledged a mutation; this route cannot submit again.
  committed,
}

/// One exact proposed action, bound to the captured revision, occurrence,
/// exception version and civil day. This is not a storage-side preview or
/// authorization: the repository still validates the confirmed command.
final class OccurrenceEditProposal {
  /// Only the workflow creates proposals. A later proposal is a distinct
  /// object even when its input is identical, invalidating older dialogs.
  const OccurrenceEditProposal._({
    required this.observed,
    required this.action,
    required this.destination,
    required this.civilToday,
    required this.storedPlacement,
  });

  /// Original observation that must be passed unchanged to the command.
  final OccurrenceEditState observed;

  /// Move, skip or restore; never an occurrence-completion action.
  final OccurrenceEditAction action;

  /// Validated wall-clock destination for a move; null for skip and restore.
  final ScheduleDestination? destination;

  /// Civil-day ordinal captured when preparing confirmation. The repository
  /// checks its freshness when a floating placement participates in the edit.
  final int civilToday;

  /// True for historical suppression/restoration, never a new projection.
  final bool storedPlacement;
}

/// One exact, user-reviewed execution transition. Kept separate from placement
/// proposals because completion never changes the nominal or effective slot.
final class OccurrenceCompletionProposal {
  /// Captures the original observed state and requested execution transition.
  const OccurrenceCompletionProposal._(this.observed, this.completed);

  /// The unchanged storage comparison context.
  final OccurrenceEditState observed;

  /// True for explicit completion, false for reopening to planned.
  final bool completed;
}

/// Immutable presentation snapshot. Persisted records remain repository-owned;
/// [observed] and [proposal] are transient command context, not a calendar cache.
final class ScheduleEditState {
  /// Constructs one lifecycle snapshot. Only the Cubit transitions this state.
  const ScheduleEditState._(
    this.phase, {
    this.observed,
    this.proposal,
    this.completionProposal,
    this.failure,
  });

  /// Whether this route is observing, confirming, writing or finished.
  final ScheduleEditPhase phase;

  /// Last accepted observation or committed result. Cleared on a new read.
  final OccurrenceEditState? observed;

  /// Exact pending proposal, retained on command failure for recovery display.
  /// A retained proposal in a failed state is not confirmable.
  final OccurrenceEditProposal? proposal;

  /// Exact pending execution proposal; never a placement proposal.
  final OccurrenceCompletionProposal? completionProposal;

  /// Safe operation failure; typed schedule errors retain their reason and ID.
  final Failure? failure;

  /// Machine-readable schedule rejection, if the failure has one.
  ScheduleEditFailure? get editFailure => switch (failure) {
    final ScheduleEditFailure error => error,
    _ => null,
  };
}

/// Coordinates a single occurrence's observation, exact confirmation and
/// committed placement or execution changes. The route owns this Cubit and
/// raw form values separately. It never writes calendar rows, resolves
/// timezones or duplicates the repository's historical protection rules.
final class ScheduleEditCubit extends Cubit<ScheduleEditState> {
  /// Pins the [schedule] owner/target/identity and [occurrenceId] for the route.
  /// [_edits] is the existing application service. [_clock] must supply the same
  /// civil context as the repository clock (local in production, injected in
  /// tests). Call [load] to observe the captured revision or [reload] to request
  /// the latest one explicitly. Neither read changes persistence.
  ScheduleEditCubit({
    required this._edits,
    required ScheduleDefinition schedule,
    required String occurrenceId,
    required this._clock,
  }) : _initialSchedule = schedule,
       _occurrenceId = occurrenceId,
       super(const ScheduleEditState._(ScheduleEditPhase.initial)) {
    if (occurrenceId.isEmpty) {
      throw ArgumentError('An occurrence ID is required.');
    }
  }

  /// Application service and its existing owner-scoped read contract.
  final ScheduleEdits _edits;

  /// Fixed route identity and the revision supplied by the opening view.
  final ScheduleDefinition _initialSchedule;

  /// Stable occurrence identity; never replaced by a destination coordinate.
  final String _occurrenceId;

  /// Same civil clock context as the persistence edit workflow.
  final DateTime Function() _clock;

  /// Invalidates late reads on explicit reload or route disposal.
  int _readGeneration = 0;

  /// Observes the originally supplied revision once. Stale input is reported,
  /// not silently replaced with a newer revision.
  Future<void> load() async {
    if (isClosed || state.phase != ScheduleEditPhase.initial) return;
    await _read(latest: false);
  }

  /// Explicitly obtains the latest matching schedule and observes its slot.
  /// A newer read supersedes an earlier read, but cannot interrupt a submitted
  /// mutation or reopen a successfully committed route. Raw drafts are owned by
  /// the caller and must survive this operation.
  Future<void> reload() async {
    if (isClosed ||
        state.phase == ScheduleEditPhase.submitting ||
        state.phase == ScheduleEditPhase.committed) {
      return;
    }
    await _read(latest: true);
  }

  /// Checks fixed route identity without comparing source and current revisions.
  bool _sameSeries(ScheduleDefinition value) =>
      value.id == _initialSchedule.id &&
      value.ownerId == _initialSchedule.ownerId &&
      value.target == _initialSchedule.target;

  /// Only the newest read may publish a result to this route.
  bool _isCurrentRead(int generation) =>
      !isClosed && generation == _readGeneration;

  /// Reports a missing owned target or slot without exposing another profile.
  ScheduleEditFailure _missing() => ScheduleEditFailure(
    ScheduleEditError.notFound,
    'The occurrence is no longer available for this profile and target.',
  );

  /// Converts unexpected exceptions into a safe message, preserving an already
  /// classified failure. The UI must not display raw exception text or stacks.
  Failure _safeFailure(Object error, StackTrace stackTrace) => error is Failure
      ? error
      : LocalException(
          message: 'Could not complete the schedule edit. Reload before trying again.',
          stackTrace: stackTrace,
        );

  /// Reads a revision and its optimistic occurrence token. Explicit reload
  /// filters by the original owner as well as target and schedule ID. A profile
  /// switch between the two reads is still checked by the repository.
  Future<void> _read({required bool latest}) async {
    final generation = ++_readGeneration;
    emit(const ScheduleEditState._(ScheduleEditPhase.loading));
    try {
      var schedule = _initialSchedule;
      if (latest) {
        final definitions = await _edits.repository.forTarget(schedule.target);
        if (!_isCurrentRead(generation)) return;
        final current = definitions.fold<ScheduleDefinition>(
          (failure) {
            throw failure;
          },
          (values) {
            final matches = values.where(_sameSeries).toList();
            if (matches.length != 1) throw _missing();
            return matches.single;
          },
        );
        schedule = current;
      }
      final result = await _edits.observe(schedule, _occurrenceId);
      if (!_isCurrentRead(generation)) return;
      result.fold(
        (failure) => emit(
          ScheduleEditState._(ScheduleEditPhase.failed, failure: failure),
        ),
        (observed) {
          // Source revisions may differ from the current revision, especially
          // for a retained prefix. Only the schedule token must match the read.
          if (observed.schedule != schedule ||
              observed.occurrence.id != _occurrenceId ||
              observed.occurrence.scheduleId != schedule.id ||
              observed.occurrence.original == null) {
            emit(
              ScheduleEditState._(
                ScheduleEditPhase.failed,
                failure: _missing(),
              ),
            );
            return;
          }
          emit(
            ScheduleEditState._(ScheduleEditPhase.ready, observed: observed),
          );
        },
      );
    } catch (error, stackTrace) {
      if (!_isCurrentRead(generation)) return;
      emit(
        ScheduleEditState._(
          ScheduleEditPhase.failed,
          failure: _safeFailure(error, stackTrace),
        ),
      );
    }
  }

  /// Prepares a specific action from the current observation, without writing.
  /// A move requires [destination]; other actions reject it. Restore requires
  /// an active exception. Invalid proposal shape throws [ArgumentError]; the
  /// view remains responsible for validating raw form values. Returns null when
  /// the lifecycle disallows proposing. The repository alone decides temporal
  /// eligibility, including elapsed and frozen historical placements.
  /// [storedPlacement] selects the separate checked historical command; it
  /// cannot be used for moves or by adapters lacking that capability.
  OccurrenceEditProposal? prepare(
    OccurrenceEditAction action, {
    ScheduleDestination? destination,
    bool storedPlacement = false,
  }) {
    if (isClosed ||
        (state.phase != ScheduleEditPhase.ready &&
            state.phase != ScheduleEditPhase.confirming)) {
      return null;
    }
    final observed = state.observed!;
    if (storedPlacement &&
        (!supportsHistoricalSuppression ||
            action == OccurrenceEditAction.move)) {
      throw ArgumentError('Historical suppression requires skip or restore.');
    }
    if ((action == OccurrenceEditAction.move) != (destination != null)) {
      throw ArgumentError('Only a move requires a destination.');
    }
    if (action == OccurrenceEditAction.restore && observed.exception == null) {
      throw ArgumentError('There is no active exception to restore.');
    }
    final now = _clock();
    // Use the clock's civil components as supplied, not a UTC conversion or a
    // device-zone guess. The repository rechecks this ordinal when required.
    final today = CivilDate(
      now.year,
      now.month,
      now.day,
    ).dayNumber(ScheduleCalendar.gregorian);
    final proposal = OccurrenceEditProposal._(
      observed: observed,
      action: action,
      destination: destination,
      civilToday: today,
      storedPlacement: storedPlacement,
    );
    emit(
      ScheduleEditState._(
        ScheduleEditPhase.confirming,
        observed: observed,
        proposal: proposal,
      ),
    );
    return proposal;
  }

  /// Whether the injected repository supports retained-placement suppression.
  bool get supportsHistoricalSuppression =>
      _edits.supportsHistoricalSuppression;

  /// Whether the injected repository supports checked execution transitions.
  bool get supportsCompletion => _edits.supportsCompletion;

  /// Prepares an exact explicit completion or reopening proposal. A skip or
  /// legacy cancellation cannot be converted into a lifecycle transition.
  OccurrenceCompletionProposal? prepareCompletion() {
    if (isClosed ||
        !supportsCompletion ||
        (state.phase != ScheduleEditPhase.ready &&
            state.phase != ScheduleEditPhase.confirming)) {
      return null;
    }
    final observed = state.observed!;
    final item = observed.occurrence;
    if (item.original == null ||
        item.state == ScheduledOccurrenceState.cancelled ||
        (observed.exception != null &&
            observed.exception!.destination == null)) {
      return null;
    }
    final proposal = OccurrenceCompletionProposal._(
      observed,
      item.state == ScheduledOccurrenceState.planned,
    );
    emit(
      ScheduleEditState._(
        ScheduleEditPhase.confirming,
        observed: observed,
        completionProposal: proposal,
      ),
    );
    return proposal;
  }

  /// Checks identity, not merely equal values, to reject obsolete dialogs.
  bool _canConfirmCompletion(OccurrenceCompletionProposal proposal) =>
      !isClosed &&
      state.phase == ScheduleEditPhase.confirming &&
      identical(state.completionProposal, proposal);

  /// Cancels only the current execution proposal without altering stored data.
  void cancelCompletion(OccurrenceCompletionProposal proposal) {
    if (!_canConfirmCompletion(proposal)) return;
    emit(
      ScheduleEditState._(ScheduleEditPhase.ready, observed: proposal.observed),
    );
  }

  /// Commits the exact execution proposal once. A revoked route is checked
  /// again inside persistence; an unsuccessful write requires explicit reload.
  Future<void> confirmCompletion(
    OccurrenceCompletionProposal proposal, {
    required bool Function() current,
  }) async {
    if (!_canConfirmCompletion(proposal) || !current()) return;
    emit(
      ScheduleEditState._(
        ScheduleEditPhase.submitting,
        observed: proposal.observed,
        completionProposal: proposal,
      ),
    );
    try {
      final result = await _edits.setCompletion(
        proposal.observed,
        completed: proposal.completed,
        current: () => !isClosed && current(),
      );
      if (isClosed || !current()) return;
      result.fold(
        (failure) => emit(
          ScheduleEditState._(
            ScheduleEditPhase.failed,
            observed: proposal.observed,
            failure: failure,
          ),
        ),
        (saved) => emit(
          ScheduleEditState._(ScheduleEditPhase.committed, observed: saved),
        ),
      );
    } catch (error, stackTrace) {
      if (!isClosed && current()) {
        emit(
          ScheduleEditState._(
            ScheduleEditPhase.failed,
            observed: proposal.observed,
            failure: _safeFailure(error, stackTrace),
          ),
        );
      }
    }
  }

  /// Invalidates this exact pending confirmation and keeps the observation.
  /// Late cancellation of an older dialog cannot cancel a newer proposal.
  void cancel(OccurrenceEditProposal proposal) {
    if (!_canConfirm(proposal)) return;
    emit(
      ScheduleEditState._(ScheduleEditPhase.ready, observed: proposal.observed),
    );
  }

  /// Requires the exact proposal currently awaiting confirmation, not merely
  /// equivalent values. Replaced, canceled and already submitted proposals fail.
  bool _canConfirm(OccurrenceEditProposal proposal) =>
      !isClosed &&
      state.phase == ScheduleEditPhase.confirming &&
      identical(state.proposal, proposal);

  /// Submits the exact user-confirmed proposal once. Passes the captured tokens
  /// and civil day unchanged; does not auto-refresh or replay rejected writes.
  /// A storage rejection retains the proposal for display, but requires an
  /// explicit [reload] and renewed confirmation before another mutation.
  /// Ordinary placement commands retain their existing transaction contract.
  /// Historical commands require [current] and recheck it before committing.
  Future<void> confirm(
    OccurrenceEditProposal proposal, {
    bool Function()? current,
  }) async {
    if (!_canConfirm(proposal) ||
        (proposal.storedPlacement && current?.call() != true)) {
      return;
    }
    emit(
      ScheduleEditState._(
        ScheduleEditPhase.submitting,
        observed: proposal.observed,
        proposal: proposal,
      ),
    );
    try {
      final result = await (proposal.storedPlacement
          ? _edits.setHistoricalSuppression(
              proposal.observed,
              skipped: proposal.action == OccurrenceEditAction.skip,
              civilToday: proposal.civilToday,
              current: () => !isClosed && current?.call() == true,
            )
          : switch (proposal.action) {
              OccurrenceEditAction.move => _edits.move(
                proposal.observed,
                proposal.destination!,
                civilToday: proposal.civilToday,
              ),
              OccurrenceEditAction.skip => _edits.skip(
                proposal.observed,
                civilToday: proposal.civilToday,
              ),
              OccurrenceEditAction.restore => _edits.restore(
                proposal.observed,
                civilToday: proposal.civilToday,
              ),
            });
      if (isClosed || (proposal.storedPlacement && current?.call() != true)) {
        return;
      }
      result.fold(
        (failure) => _reject(proposal, failure),
        (saved) => emit(
          ScheduleEditState._(ScheduleEditPhase.committed, observed: saved),
        ),
      );
    } catch (error, stackTrace) {
      if (!isClosed && (!proposal.storedPlacement || current?.call() == true)) {
        _reject(proposal, _safeFailure(error, stackTrace));
      }
    }
  }

  /// Preserves the failed input snapshot without allowing it to be resubmitted.
  void _reject(OccurrenceEditProposal proposal, Failure failure) {
    emit(
      ScheduleEditState._(
        ScheduleEditPhase.failed,
        observed: proposal.observed,
        proposal: proposal,
        failure: failure,
      ),
    );
  }

  /// Invalidates outstanding read results. A submitted mutation remains owned
  /// by persistence and may finish after the route has been disposed.
  @override
  Future<void> close() {
    _readGeneration++;
    return super.close();
  }
}
