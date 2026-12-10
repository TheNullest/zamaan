// Route-owned series edit orchestration; persistence and raw drafts remain external.
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zamaan/core/error/exceptions/failure.dart';
import 'package:zamaan/core/error/exceptions/local_exception.dart';
import 'package:zamaan/core/utils/typedef.dart';

import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/entities/schedule/schedule_definition.dart';
import '../../domain/entities/schedule/schedule_edit.dart';
import '../../domain/usecases/schedule/schedule_edits.dart';

/// Lifecycle of a route-owned series edit, independent of occurrence status.
enum SeriesEditPhase {
  /// The opening revision has not been validated.
  initial,

  /// Reading the pinned schedule and optional cut; no confirmation is valid.
  loading,

  /// An owned current revision is available for a read-only preview.
  ready,

  /// A preview is running; newer input may supersede it.
  previewing,

  /// The exact returned plan awaits explicit confirmation.
  confirming,

  /// One confirmed write is in flight; no further commands are accepted.
  submitting,

  /// A read, preview or write failed; reload explicitly before another preview.
  failed,

  /// Persistence acknowledged the write; this route is terminal.
  committed,
}

/// A transient immutable confirmation. Identity, not value equality, binds a
/// dialog to this particular preview. Storage still validates its own tokens.
sealed class SeriesEditProposal {
  /// Captures the observed revision and explicit civil context for this plan.
  const SeriesEditProposal._({
    required this.observed,
    required this.replacement,
    required this.civilToday,
  });

  /// Exact current revision used for the read-only request.
  final ScheduleDefinition observed;

  /// Original immutable replacement intent; a suffix may adjust termination.
  final RecurrenceRule replacement;

  /// Civil day captured at preview, never resampled for confirmation.
  final int civilToday;
}

/// A suffix proposal bound to the route's stable original occurrence identity.
final class SuffixEditProposal extends SeriesEditProposal {
  /// Retains the exact planner result, including adjusted rule and cut token.
  const SuffixEditProposal._({
    required super.observed,
    required super.replacement,
    required super.civilToday,
    required this.inheritTermination,
    required this.preview,
  }) : super._();

  /// Whether the request inherited the remaining count or inclusive end.
  final bool inheritTermination;

  /// Exact repository preview; do not rebuild it from form values.
  final ScheduleSplitPreview preview;
}

/// A whole-series proposal retaining the planner's historical and live context.
final class WholeSeriesEditProposal extends SeriesEditProposal {
  /// Captures the exact whole-series plan, including its opaque token.
  const WholeSeriesEditProposal._({
    required super.observed,
    required super.replacement,
    required super.civilToday,
    required this.preview,
  }) : super._();

  /// Exact repository preview, with bounded row-action counts and zone context.
  final ScheduleWholePreview preview;
}

/// Immutable route state, not an authoritative schedule or calendar cache.
final class SeriesEditState {
  /// Only the workflow creates snapshots and determines valid transitions.
  const SeriesEditState._(
    this.phase, {
    this.observed,
    this.cut,
    this.proposal,
    this.failure,
  });

  /// Current route lifecycle.
  final SeriesEditPhase phase;

  /// Last accepted definition, or the committed definition in terminal state.
  final ScheduleDefinition? observed;

  /// Observed cut when the route has an occurrence; null for whole-only routes.
  final OccurrenceEditState? cut;

  /// Current proposal or rejected command context; only confirming can submit.
  final SeriesEditProposal? proposal;

  /// Original typed failure or safe local failure for an unexpected exception.
  final Failure? failure;

  /// Stable domain rejection category without parsing display messages.
  ScheduleEditFailure? get editFailure => switch (failure) {
    final ScheduleEditFailure error => error,
    _ => null,
  };
}

/// Coordinates immutable suffix and whole-series previews and exact confirmed
/// commands. The route owns this Cubit, the form drafts and user confirmation.
/// The repository owns temporal validation, transactions and historical fences.
final class SeriesEditCubit extends Cubit<SeriesEditState> {
  /// Pins the [schedule] identity, owner and target, and optional [occurrenceId]
  /// for suffix editing. A null ID selects a whole-series-only route; an empty
  /// ID throws [ArgumentError] synchronously, before loading.
  /// [_clock] supplies the repository's civil clock context.
  /// [_edits] is the existing application service. Call [load] before previewing.
  SeriesEditCubit({
    required this._edits,
    required ScheduleDefinition schedule,
    String? occurrenceId,
    required this._clock,
  }) : _initialSchedule = schedule,
       _occurrenceId = occurrenceId,
       super(const SeriesEditState._(SeriesEditPhase.initial)) {
    if (occurrenceId != null && occurrenceId.isEmpty) {
      throw ArgumentError('The occurrence ID must not be empty.');
    }
  }

  /// Existing domain workflow; no direct persistence or calendar operations.
  final ScheduleEdits _edits;

  /// Immutable opening identity and revision, never silently rebased.
  final ScheduleDefinition _initialSchedule;

  /// Stable original occurrence ID, absent on a whole-series-only route.
  final String? _occurrenceId;

  /// Injected clock for the same civil context used by schedule editing.
  final DateTime Function() _clock;

  /// Invalidates superseded reads and previews, including after disposal.
  int _generation = 0;

  /// Validates the opening revision; a newer revision requires explicit reload.
  Future<void> load() async {
    if (isClosed || state.phase != SeriesEditPhase.initial) return;
    await _read(latest: false);
  }

  /// Explicitly reads current owned context, invalidating pending previews.
  /// Never interrupts a submitted transaction or reopens a committed route.
  Future<void> reload() async {
    if (isClosed ||
        state.phase == SeriesEditPhase.submitting ||
        state.phase == SeriesEditPhase.committed) {
      return;
    }
    await _read(latest: true);
  }

  /// Tests the route's fixed identity without conflating current/source revision.
  bool _sameSeries(ScheduleDefinition value) =>
      value.id == _initialSchedule.id &&
      value.ownerId == _initialSchedule.ownerId &&
      value.target == _initialSchedule.target;

  /// Rejects results from older requests and disposed routes.
  bool _current(int generation) => !isClosed && generation == _generation;

  /// Returns an owner-safe missing-context failure.
  ScheduleEditFailure _missing() => ScheduleEditFailure(
    ScheduleEditError.notFound,
    'The series or selected occurrence is unavailable for this profile.',
  );

  /// Returns an actionable stale-context failure without automatic rebasing.
  ScheduleEditFailure _stale() => ScheduleEditFailure(
    ScheduleEditError.stale,
    'The series or selected occurrence changed. Reload and preview again.',
  );

  /// Preserves classified failures and hides unexpected implementation details.
  Failure _safeFailure(Object error, StackTrace stackTrace) => error is Failure
      ? error
      : LocalException(
          message:
              'Could not complete the series edit. Reload before retrying.',
          stackTrace: stackTrace,
        );

  /// Unwraps the existing application result while preserving typed failures.
  T _value<T>(EResult<T> result) =>
      result.fold((failure) => throw failure, (value) => value);

  /// Validates the identity of a cut without assuming its source revision is
  /// the current series revision. Legacy opaque slots cannot be edited here.
  void _checkCut(OccurrenceEditState cut, ScheduleDefinition schedule) {
    if (cut.schedule != schedule) throw _stale();
    if (cut.occurrence.id != _occurrenceId ||
        cut.occurrence.scheduleId != schedule.id ||
        cut.occurrence.original == null) {
      throw _missing();
    }
  }

  /// Reads the exact target and optionally the cut. Only explicit reload may
  /// accept a new revision. Ownership changes during awaited reads remain
  /// guarded by the repository and the fixed route identity.
  Future<void> _read({required bool latest}) async {
    final generation = ++_generation;
    emit(const SeriesEditState._(SeriesEditPhase.loading));
    try {
      final definitions = await _edits.repository.forTarget(
        _initialSchedule.target,
      );
      if (!_current(generation)) return;
      final matches = _value(definitions).where(_sameSeries).toList();
      if (matches.length != 1) throw _missing();
      final schedule = matches.single;
      if (!latest && schedule != _initialSchedule) throw _stale();
      OccurrenceEditState? cut;
      if (_occurrenceId case final id?) {
        final result = await _edits.observe(schedule, id);
        if (!_current(generation)) return;
        final observedCut = _value<OccurrenceEditState>(result);
        _checkCut(observedCut, schedule);
        cut = observedCut;
      }
      emit(
        SeriesEditState._(SeriesEditPhase.ready, observed: schedule, cut: cut),
      );
    } catch (error, stackTrace) {
      if (!_current(generation)) return;
      emit(
        SeriesEditState._(
          SeriesEditPhase.failed,
          failure: _safeFailure(error, stackTrace),
        ),
      );
    }
  }

  /// Whether this route can preview or replace a still-unsubmitted preview.
  bool get _canPreview =>
      !isClosed &&
      (state.phase == SeriesEditPhase.ready ||
          state.phase == SeriesEditPhase.previewing ||
          state.phase == SeriesEditPhase.confirming);

  /// Converts supplied civil components without converting to UTC or guessing
  /// the device zone. The repository checks freshness at preview and commit.
  int _civilToday() {
    final now = _clock();
    return CivilDate(
      now.year,
      now.month,
      now.day,
    ).dayNumber(ScheduleCalendar.gregorian);
  }

  /// Requests a read-only suffix plan for [replacement], rooted at the pinned
  /// original cut. [inheritTermination] selects repository termination policy.
  /// Returns null if unavailable, superseded or rejected; failure lives in state.
  Future<SeriesEditProposal?> previewFuture(
    RecurrenceRule replacement, {
    bool inheritTermination = true,
  }) async {
    final id = _occurrenceId;
    if (!_canPreview || id == null) return null;
    return _preview((schedule, cut, today) async {
      final plan = _value(
        await _edits.previewFuture(
          schedule,
          id,
          replacement,
          inheritTermination: inheritTermination,
          civilToday: today,
        ),
      );
      _checkCut(plan.cut, schedule);
      // Do not silently substitute a newly moved/restored cut for the one
      // observed by the route, even when the series revision is unchanged.
      if (cut == null ||
          plan.cut.version != cut.version ||
          plan.cut.occurrence != cut.occurrence ||
          plan.cut.occurrence.protected != cut.occurrence.protected ||
          plan.cut.occurrence.moved != cut.occurrence.moved) {
        throw _stale();
      }
      return SuffixEditProposal._(
        observed: schedule,
        replacement: replacement,
        civilToday: today,
        inheritTermination: inheritTermination,
        preview: plan,
      );
    });
  }

  /// Requests a read-only whole-series plan. [historicalDeviceZone] is explicit
  /// caller context, never inferred from the current device or captured later.
  /// Returns null if unavailable, superseded or rejected.
  Future<SeriesEditProposal?> previewAll(
    RecurrenceRule replacement, {
    String? historicalDeviceZone,
  }) async {
    if (!_canPreview) return null;
    return _preview((schedule, cut, today) async {
      final plan = _value(
        await _edits.previewAll(
          schedule,
          replacement,
          civilToday: today,
          historicalDeviceZone: historicalDeviceZone,
        ),
      );
      if (plan.schedule != schedule ||
          plan.rule != replacement ||
          plan.civilToday != today ||
          plan.historicalDeviceZone != historicalDeviceZone) {
        throw _stale();
      }
      return WholeSeriesEditProposal._(
        observed: schedule,
        replacement: replacement,
        civilToday: today,
        preview: plan,
      );
    });
  }

  /// Shared asynchronous preview lifecycle. Only the newest request can publish
  /// a proposal; a draft change, reload or disposal revokes older callbacks.
  Future<SeriesEditProposal?> _preview(
    Future<SeriesEditProposal> Function(
      ScheduleDefinition schedule,
      OccurrenceEditState? cut,
      int today,
    )
    request,
  ) async {
    final schedule = state.observed!;
    final cut = state.cut;
    final generation = ++_generation;
    emit(
      SeriesEditState._(
        SeriesEditPhase.previewing,
        observed: schedule,
        cut: cut,
      ),
    );
    try {
      final proposal = await request(schedule, cut, _civilToday());
      if (!_current(generation)) return null;
      emit(
        SeriesEditState._(
          SeriesEditPhase.confirming,
          observed: schedule,
          cut: cut,
          proposal: proposal,
        ),
      );
      return proposal;
    } catch (error, stackTrace) {
      if (!_current(generation)) return null;
      emit(
        SeriesEditState._(
          SeriesEditPhase.failed,
          observed: schedule,
          cut: cut,
          failure: _safeFailure(error, stackTrace),
        ),
      );
      return null;
    }
  }

  /// Invalidates an in-flight or displayed preview after raw form changes.
  /// Does not clear a failure, interrupt a write or alter the observed revision.
  void discardPreview() {
    if (isClosed ||
        (state.phase != SeriesEditPhase.previewing &&
            state.phase != SeriesEditPhase.confirming)) {
      return;
    }
    _generation++;
    emit(
      SeriesEditState._(
        SeriesEditPhase.ready,
        observed: state.observed,
        cut: state.cut,
      ),
    );
  }

  /// Cancels only this dialog's proposal; an old dialog cannot revoke a newer one.
  void cancel(SeriesEditProposal proposal) {
    if (_canConfirm(proposal)) discardPreview();
  }

  /// Only the exact currently displayed proposal can authorize one command.
  bool _canConfirm(SeriesEditProposal proposal) =>
      !isClosed &&
      state.phase == SeriesEditPhase.confirming &&
      identical(state.proposal, proposal);

  /// Submits the exact plan once, with its original civil day. Never calls the
  /// direct whole-series API, automatically retries or resamples context.
  /// A failed submission requires reload, preview and explicit confirmation.
  /// Closing the route cannot cancel an already-started storage transaction.
  Future<void> confirm(SeriesEditProposal proposal) async {
    if (!_canConfirm(proposal)) return;
    final cut = state.cut;
    final generation = ++_generation;
    emit(
      SeriesEditState._(
        SeriesEditPhase.submitting,
        observed: proposal.observed,
        cut: cut,
        proposal: proposal,
      ),
    );
    try {
      final result = await (switch (proposal) {
        SuffixEditProposal value => _edits.applyFuture(
          value.preview,
          civilToday: value.civilToday,
        ),
        WholeSeriesEditProposal value => _edits.applyAllConfirmed(
          value.preview,
          civilToday: value.civilToday,
        ),
      });
      if (!_current(generation)) return;
      final saved = _value(result);
      emit(SeriesEditState._(SeriesEditPhase.committed, observed: saved));
    } catch (error, stackTrace) {
      if (!_current(generation)) return;
      emit(
        SeriesEditState._(
          SeriesEditPhase.failed,
          observed: proposal.observed,
          cut: cut,
          proposal: proposal,
          failure: _safeFailure(error, stackTrace),
        ),
      );
    }
  }

  /// Revokes all callbacks without trying to cancel the repository transaction.
  @override
  Future<void> close() {
    _generation++;
    return super.close();
  }
}
