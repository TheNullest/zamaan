// One application-scoped timer workflow observes persisted running/paused sessions.
// Live elapsed time is a derived monotonic display, never a second stored counter.
import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';

import '../../activity/occurrence_activity_selection.dart';

/// Shared persisted timer snapshot and transient command/display state.
final class TimerState extends Equatable {
  /// Copies [timers] defensively. [elapsed] is a live display for the running
  /// session only; paused timers use their own saved recorded duration.
  TimerState({
    List<TimerSnapshot> timers = const [],
    this.ready = false,
    this.busy = false,
    this.error,
    this.elapsed = Duration.zero,
    this.clockIssue = false,
  }) : timers = List.unmodifiable(timers);

  /// All owned running/paused timers; stopped records remain in time history.
  final List<TimerSnapshot> timers;

  /// Whether a complete persisted snapshot has been observed successfully.
  final bool ready;

  /// A command remains busy even if an observation fails while it is in flight.
  final bool busy;

  /// Recoverable public failure message; never raw SQL diagnostics.
  final String? error;

  /// Current running-session display total. When [clockIssue] is true, only
  /// the already saved duration is exposed; the open interval is untrusted.
  final Duration elapsed;

  /// Untrusted open interval: local detection or a persisted unresolved review.
  final bool clockIssue;

  /// The single running session, or null. Paused sessions remain in [timers].
  TimeSession? get active => timers
      .where((t) => t.session.state == TimerSessionState.running)
      .map((t) => t.session)
      .firstOrNull;

  /// Copies observations/flags, retaining an error until explicitly cleared.
  TimerState copyWith({
    List<TimerSnapshot>? timers,
    bool? ready,
    bool? busy,
    String? error,
    bool clearError = false,
    Duration? elapsed,
    bool? clockIssue,
  }) => TimerState(
    timers: timers ?? this.timers,
    ready: ready ?? this.ready,
    busy: busy ?? this.busy,
    error: clearError ? null : (error ?? this.error),
    elapsed: elapsed ?? this.elapsed,
    clockIssue: clockIssue ?? this.clockIssue,
  );

  @override
  List<Object?> get props => [timers, ready, busy, error, elapsed, clockIssue];
}

/// Serializes explicit timer commands and shares authoritative observations.
///
/// On recovery, the open interval is measured from its stored UTC boundary.
/// Thereafter monotonic time advances the display, including delayed frames.
/// Clock divergence latches an exact observation and blocks ordinary writes until
/// explicit revalidation or terminal resolution. History remains authoritative.
class TimerCubit extends Cubit<TimerState> {
  /// Starts repository observation. Injectable clocks support deterministic tests.
  /// [clockTolerance] tolerates sampling/precision noise; it is not a policy for
  /// repairing time records. The composition root owns asynchronous [close].
  /// [ownerChanges] and [initialOwnerId] identify the observation scope so a
  /// profile-field edit does not reset a running segment's display anchor.
  TimerCubit(
    this.repository, {
    DateTime Function()? wallClock,
    this._monotonicClock,
    Stream<String>? ownerChanges,
    String initialOwnerId = '',
    this.clockTolerance = const Duration(seconds: 2),
  }) : _wallClock = wallClock ?? DateTime.now,
       super(TimerState()) {
    _stopwatch.start();
    _ownerId = initialOwnerId;
    unawaited(_observe());
    _ownerSubscription = ownerChanges?.distinct().listen((id) {
      if (id == _ownerId) return;
      _ownerId = id;
      unawaited(_ownerChanged());
    });
  }

  /// Public-safe rejection used only for a timer blocked by clock divergence.
  static const _clockIssueError =
      'Device clock changed. Resolve the clock review before continuing.';

  /// Explicit persistence dependency; no service lookup occurs in this workflow.
  final TimeTrackingRepository repository;

  /// Maximum tolerated wall/monotonic sampling divergence before showing a warning.
  final Duration clockTolerance;

  /// Wall clock used only to establish/review persisted UTC boundaries.
  final DateTime Function() _wallClock;

  /// Optional deterministic monotonic test clock.
  final Duration Function()? _monotonicClock;

  /// Process-local monotonic display source, never serialized to the database.
  final Stopwatch _stopwatch = Stopwatch();

  /// Committed timer observation, cancelled before retry/disposal.
  StreamSubscription<List<TimerSnapshot>>? _subscription;

  /// Profile-selection observation, including offline onboarding after startup.
  StreamSubscription<String>? _ownerSubscription;

  /// Observation-scope identity, not a second profile-selection authority. A
  /// profile-field edit must not recreate timer subscriptions or clock anchors.
  late String _ownerId;

  /// Display ticker; elapsed values come from the clock, not the tick count.
  Timer? _ticker;

  /// Guard against late query events after replacing the observation.
  int _generation = 0;

  /// Lifecycle guard set before asynchronous cleanup starts.
  bool _closing = false;

  /// Command guard independent of stream-error state or widget rebuild timing.
  bool _commandInFlight = false;

  /// Allows shutdown to await an already-started atomic command before DB disposal.
  Completer<void>? _commandDone;

  /// Completes when the current subscription supplies its initial snapshot/error.
  Completer<bool>? _initial;

  /// Identity of the open segment anchoring the current monotonic display.
  String? _anchorSegment;

  /// Wall and monotonic readings taken together when that segment was observed.
  DateTime? _anchorWall;
  Duration _anchorMonotonic = Duration.zero;

  /// Recovered open interval at observation time; not written back as a counter.
  Duration _recoveredOpen = Duration.zero;

  /// First reconstructed observation for the current anchor, until committed.
  TimerClockEvent? _reconstructionEvent;

  /// First anomaly detected using this process's original segment anchor.
  /// A pending incident recovered from SQLite is never assigned this identity.
  TimerClockEvent? _localAnomaly;

  /// Tracks successful evidence commits; the immutable local event is retained
  /// until explicit resolution or a change of segment.
  bool _reconstructionSaved = false;
  bool _anomalySaved = false;

  /// One in-flight evidence write, drained on command, observation retry and close.
  Future<bool>? _clockWrite;

  /// Whether callbacks/commands may publish state during the current lifecycle.
  bool get _alive => !_closing && !isClosed;

  /// Monotonic time since this process/test clock started.
  Duration get _monotonicNow => _monotonicClock?.call() ?? _stopwatch.elapsed;

  /// Retries observation after a recoverable read failure without resetting data.
  Future<bool> refresh() async {
    if (!_alive || _commandInFlight) return false;
    await _flushClockEvidence();
    if (!_alive || _commandInFlight) return false;
    return _observe();
  }

  /// Revalidates only an incident detected with the still-live original anchor.
  /// Persisting the resolution does not credit elapsed time or replace the stream.
  /// A pending incident recovered after restart cannot be revalidated by guessing
  /// a new monotonic anchor; terminal resolution remains explicitly available.
  Future<bool> recheckClock() async {
    if (!_alive || !state.ready || _commandInFlight || state.active == null) {
      return false;
    }
    _tick();
    final anomaly = _localAnomaly;
    final guard = _guardFor(state.active!.id);
    if (anomaly == null) return !state.clockIssue;
    if (guard == null || !guard().consistent) return false;
    return _run(() async {
      final result = await repository.resolveClockEvent(
        eventId: anomaly.id,
        segmentId: anomaly.segmentId,
        resolution: TimerClockResolution.revalidated,
        clockGuard: guard,
      );
      if (result.isRight() && identical(_localAnomaly, anomaly)) {
        _localAnomaly = null;
        _anomalySaved = false;
      }
      return result;
    }, allowClockReview: true);
  }

  /// Stops the exact durably blocked segment after an explicit user decision.
  /// A positive confirmed end needs a reason; absence of an end means zero
  /// credit for this open interval only. The repository checks the event token.
  Future<bool> resolveUncertainInterval({
    required String segmentId,
    required String eventId,
    DateTime? confirmedEnd,
    String? reason,
  }) async {
    if (!_alive || !state.ready || _commandInFlight) return false;
    final running = state.timers
        .where((t) => t.session.state == TimerSessionState.running)
        .firstOrNull;
    if (running?.openSegmentId != segmentId ||
        running?.clockReviewId != eventId) {
      return false;
    }
    return _run(() async {
      final result = await repository.resolveClockEvent(
        eventId: eventId,
        segmentId: segmentId,
        resolution: confirmedEnd == null
            ? TimerClockResolution.discarded
            : TimerClockResolution.confirmed,
        confirmedEnd: confirmedEnd,
        reason: reason,
      );
      if (result.isRight() && _localAnomaly?.segmentId == segmentId) {
        _localAnomaly = null;
        _anomalySaved = false;
      }
      return result;
    }, allowClockReview: true);
  }

  /// Samples the captured anchor at an actual repository transition boundary.
  /// The callback keeps immutable anchor readings, so a held command can drain
  /// during shutdown without reanchoring. A profile change revokes its authority.
  TimerClockGuard? _guardFor(String sessionId) {
    final running = state.timers
        .where(
          (t) =>
              t.session.id == sessionId &&
              t.session.state == TimerSessionState.running,
        )
        .firstOrNull;
    final wall = _anchorWall;
    final segmentId = _anchorSegment;
    if (running == null) return null;
    if (wall == null ||
        segmentId == null ||
        running.openSegmentId != segmentId) {
      throw StateError(
        'The running clock anchor is unavailable. Reload the timer.',
      );
    }
    final monoAnchor = _anchorMonotonic;
    final recovered = _recoveredOpen;
    final owner = _ownerId;
    final start = running.runningSince!;
    return () {
      if (_ownerId != owner) throw StateError('Local profile changed.');
      final elapsed = _monotonicNow - monoAnchor;
      final observed = _wallClock().toUtc();
      final expected = wall.add(elapsed);
      final consistent =
          !elapsed.isNegative &&
          !(recovered + elapsed).isNegative &&
          !observed.isBefore(start) &&
          observed.difference(expected).abs() <= clockTolerance;
      // A failure inside an enclosing occurrence transaction may roll back its
      // nested evidence write as well. Retain the same observation locally for
      // a safe retry after the enclosing command has returned.
      if (!consistent && _anchorSegment == segmentId) {
        _localAnomaly ??= TimerClockEvent(
          id: const Uuid().v4(),
          segmentId: segmentId,
          kind: TimerClockEventKind.anomaly,
          observedAt: observed,
          expectedAt: expected,
        );
      }
      return TimerClockSample(
        segmentId: segmentId,
        observedAt: observed,
        expectedAt: expected,
        consistent: consistent,
        anomalyId: !consistent ? _localAnomaly?.id : null,
      );
    };
  }

  /// Commits captured evidence without replacing the existing timer observation.
  /// Callers share one future. Retained unsaved observations can be retried after
  /// a write failure; the open interval remains blocked while evidence is pending.
  Future<bool> _flushClockEvidence() {
    final inFlight = _clockWrite;
    if (inFlight != null) return inFlight;
    final reconstruction = _reconstructionSaved ? null : _reconstructionEvent;
    final anomaly = _anomalySaved ? null : _localAnomaly;
    if (reconstruction == null && anomaly == null) return Future.value(true);
    final write = Future<bool>.microtask(
      () => _writeClockEvidence(reconstruction, anomaly),
    );
    _clockWrite = write;
    return write;
  }

  /// Writes the captured identities, preserving the local latch on failure.
  /// Late responses for another segment cannot mark its observations as saved.
  Future<bool> _writeClockEvidence(
    TimerClockEvent? reconstruction,
    TimerClockEvent? anomaly,
  ) async {
    try {
      for (final event in [reconstruction, anomaly].nonNulls) {
        final result = await repository.recordClockEvent(event);
        if (result.isLeft()) {
          if (_alive && _anchorSegment == event.segmentId) {
            emit(
              state.copyWith(
                error: 'Unable to save clock evidence. Retry clock review without changing history.',
              ),
            );
          }
          return false;
        }
        if (identical(_reconstructionEvent, event)) _reconstructionSaved = true;
        if (identical(_localAnomaly, event)) _anomalySaved = true;
      }
      return true;
    } on Object {
      if (_alive) {
        emit(
          state.copyWith(
            error: 'Unable to save clock evidence. Retry clock review.',
          ),
        );
      }
      return false;
    } finally {
      _clockWrite = null;
    }
  }

  /// Removes stale owner data immediately, then reloads after any atomic command
  /// drains. Profile creation can therefore recover an initially ownerless app.
  Future<void> _ownerChanged() async {
    if (!_alive) return;
    ++_generation;
    if (_initial?.isCompleted == false) _initial!.complete(false);
    emit(TimerState(busy: _commandInFlight));
    if (_commandDone?.isCompleted == false) await _commandDone!.future;
    final evidence = _clockWrite;
    if (evidence != null) await evidence;
    // Do not re-use an anchor from a previously selected profile, even if a
    // later selection happens to expose the same segment identity.
    _anchorSegment = null;
    _anchorWall = null;
    _localAnomaly = null;
    _reconstructionEvent = null;
    if (_alive) await _observe();
  }

  /// Replaces the subscription and awaits a fresh committed snapshot. Generations
  /// prevent obsolete callbacks after retry or local-identity changes.
  Future<bool> _observe() async {
    final generation = ++_generation;
    if (_initial?.isCompleted == false) _initial!.complete(false);
    final initial = Completer<bool>();
    _initial = initial;
    try {
      await _subscription?.cancel();
      if (!_alive || generation != _generation) return false;
      emit(
        state.copyWith(ready: false, busy: _commandInFlight, clearError: true),
      );
      _subscription = repository.watchTimers().listen(
        (timers) {
          if (!_alive || generation != _generation) return;
          _accept(timers);
          if (!initial.isCompleted) initial.complete(true);
        },
        onError: (Object error) {
          if (!_alive || generation != _generation) return;
          emit(
            state.copyWith(
              ready: false,
              busy: _commandInFlight,
              error: 'Unable to recover timer state. Retry without resetting data.',
            ),
          );
          if (!initial.isCompleted) initial.complete(false);
        },
      );
    } on Object {
      if (_alive && generation == _generation) {
        emit(
          state.copyWith(
            ready: false,
            busy: _commandInFlight,
            error:
                'Unable to recover timer state. Retry without resetting data.',
          ),
        );
      }
      if (!initial.isCompleted) initial.complete(false);
    }
    return initial.future;
  }

  /// Reuses a segment's monotonic anchor across unrelated query/label updates.
  /// A resume starts a different segment and therefore establishes a new anchor.
  void _accept(List<TimerSnapshot> timers, {bool clearError = false}) {
    final running = timers
        .where((t) => t.session.state == TimerSessionState.running)
        .firstOrNull;
    if (running?.openSegmentId != _anchorSegment) {
      _anchorSegment = running?.openSegmentId;
      _anchorWall = running == null ? null : _wallClock().toUtc();
      _anchorMonotonic = _monotonicNow;
      _recoveredOpen = running == null
          ? Duration.zero
          : _anchorWall!.difference(running.runningSince!);
      _localAnomaly = null;
      _anomalySaved = false;
      _reconstructionSaved = running?.reconstructed ?? false;
      _reconstructionEvent =
          running != null && !_commandInFlight && !_reconstructionSaved
          ? TimerClockEvent(
              id: const Uuid().v4(),
              segmentId: running.openSegmentId!,
              kind: TimerClockEventKind.reconstructed,
              observedAt: _anchorWall!,
            )
          : null;
    }
    emit(
      state.copyWith(
        timers: timers,
        ready: true,
        busy: _commandInFlight,
        clearError: clearError,
      ),
    );
    _tick();
    if (running == null) {
      _ticker?.cancel();
      _ticker = null;
    } else {
      _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }
  }

  /// Recomputes elapsed from the process anchor. A discrepancy latches evidence
  /// immediately; a later apparently consistent sample does not silently clear it.
  /// Durable evidence and uncommitted time remain separate from saved duration.
  void _tick() {
    if (!_alive) return;
    final running = state.timers
        .where((t) => t.session.state == TimerSessionState.running)
        .firstOrNull;
    if (running == null || _anchorWall == null) {
      emit(state.copyWith(elapsed: Duration.zero, clockIssue: false));
      return;
    }
    final monotonic = _monotonicNow - _anchorMonotonic;
    final now = _wallClock().toUtc();
    final discrepancy = now.difference(_anchorWall!) - monotonic;
    final openElapsed = _recoveredOpen + monotonic;
    final inconsistent =
        now.isBefore(running.runningSince!) ||
        monotonic.isNegative ||
        openElapsed.isNegative ||
        discrepancy.abs() > clockTolerance;
    // During an admitted command its checked repository callback owns the
    // boundary sample. Do not start a competing evidence write for a stale row.
    if (inconsistent && !_commandInFlight && running.clockReviewId == null) {
      _localAnomaly ??= TimerClockEvent(
        id: const Uuid().v4(),
        segmentId: running.openSegmentId!,
        kind: TimerClockEventKind.anomaly,
        observedAt: now,
        expectedAt: _anchorWall!.add(monotonic),
      );
    }
    final issue =
        inconsistent || _localAnomaly != null || running.clockReviewId != null;
    emit(
      state.copyWith(
        elapsed: issue ? running.recorded : running.recorded + openElapsed,
        clockIssue: issue,
      ),
    );
    if (!_commandInFlight) unawaited(_flushClockEvidence());
  }

  /// Rejects stale switch confirmations, including a changed active session.
  bool _confirm(String? expected) {
    if (state.active?.id == expected) return true;
    if (_alive) {
      emit(
        state.copyWith(
          error: 'The active timer changed. Review it and confirm switching again.',
        ),
      );
    }
    return false;
  }

  /// Starts a target, or switches only from the active session explicitly shown
  /// in confirmation. [occurrenceId] is the explicitly selected stable slot,
  /// or null for task-only activity. Only the exact association is idempotent;
  /// switching between two slots of one target requires confirmation too.
  /// [selection] carries the observed durable token for the UI's new write.
  Future<bool> start(
    WorkTarget target, {
    String? occurrenceId,
    String? switchFromSessionId,
    OccurrenceActivitySelection? selection,
  }) async {
    if (!_alive || !state.ready || _commandInFlight) return false;
    if (selection != null &&
        (!selection.allowNew ||
            selection.target != target ||
            selection.occurrence.id != occurrenceId)) {
      return false;
    }
    final active = state.active;
    if (active?.target == target && active?.occurrenceId == occurrenceId) {
      return switchFromSessionId == null || _confirm(switchFromSessionId);
    }
    if (!_confirm(switchFromSessionId)) return false;
    return _run(() async {
      /// Executes the exact start or switch without observing uncommitted state.
      EResultFuture<TimeSession> command() async => active == null
          ? await repository.start(
              sessionId: const Uuid().v4(),
              target: target,
              occurrenceId: occurrenceId,
            )
          : await repository.switchTo(
              currentSessionId: active.id,
              newSessionId: const Uuid().v4(),
              target: target,
              occurrenceId: occurrenceId,
              clockGuard: _guardFor(active.id),
            );
      final result = selection == null
          ? await command()
          : await selection.commit(command);
      return result.map((_) {});
    });
  }

  /// Closes a running interval but retains its session for explicit resumption.
  Future<bool> pause(String id) =>
      _run(() => repository.pause(id, clockGuard: _guardFor(id)));

  /// Resumes this retained session, optionally switching atomically from the
  /// active timer identified in a user confirmation.
  Future<bool> resume(String id, {String? switchFromSessionId}) async {
    if (!_alive || !state.ready || _commandInFlight) return false;
    if (state.active?.id == id) return true;
    if (!_confirm(switchFromSessionId)) return false;
    return _run(
      () => repository.resume(
        id,
        switchingFromSessionId: switchFromSessionId,
        clockGuard: switchFromSessionId == null
            ? null
            : _guardFor(switchFromSessionId),
      ),
    );
  }

  /// Stops a running or paused session. Omitting [id] selects the current runner.
  Future<bool> stop([String? id]) async {
    final selected = id ?? state.active?.id;
    if (selected == null) return false;
    return _run(
      () => repository.stop(selected, clockGuard: _guardFor(selected)),
    );
  }

  /// Keeps a command busy through its persisted outcome and current snapshot read.
  /// Exceptions and read failures do not unlock a competing in-flight command.
  Future<bool> _run(
    Future<EResult<void>> Function() command, {
    bool allowClockReview = false,
  }) async {
    if (!_alive || !state.ready || _commandInFlight) return false;
    _tick();
    // A profile transition invalidates both the command response and its
    // subsequent snapshot, even if the original profile is selected again.
    final generation = _generation;
    _commandInFlight = true;
    final done = Completer<void>();
    _commandDone = done;
    emit(state.copyWith(busy: true, clearError: true));
    try {
      if (!await _flushClockEvidence() ||
          !_alive ||
          generation != _generation) {
        return false;
      }
      // An anomaly may have been latched while a reconstruction write was in
      // flight. Drain that distinct observation before allowing resolution.
      if (!await _flushClockEvidence() ||
          !_alive ||
          generation != _generation) {
        return false;
      }
      if (state.clockIssue && !allowClockReview) {
        emit(state.copyWith(error: _clockIssueError));
        return false;
      }
      final result = await command();
      if (!_alive || generation != _generation) return false;
      final failure = result.fold<String?>(
        (failure) => failure.message,
        (_) => null,
      );
      if (failure != null) {
        // If a checked boundary fault rolled back with an enclosing command,
        // persist the exact locally captured observation after that rollback.
        await _flushClockEvidence();
        if (_alive && generation == _generation) {
          _tick();
          emit(state.copyWith(error: failure));
        }
        return false;
      }
      // A one-shot query makes the persisted outcome immediately actionable
      // without replacing the long-lived observation on each transition.
      final recovered = await repository.timers();
      if (!_alive || generation != _generation) return false;
      return recovered.fold<bool>(
        (failure) {
          emit(
            state.copyWith(
              ready: false,
              error: 'Timer saved, but its state could not be refreshed. Retry loading it.',
            ),
          );
          return false;
        },
        (snapshots) {
          _accept(snapshots, clearError: true);
          return true;
        },
      );
    } on Object {
      if (_alive && generation == _generation) {
        emit(
          state.copyWith(
            ready: false,
            error: 'Unable to change the timer. Refresh its saved state before retrying.',
          ),
        );
      }
      return false;
    } finally {
      _commandInFlight = false;
      if (_alive) emit(state.copyWith(busy: false));
      done.complete();
    }
  }

  /// Stops display/observation first, drains an already-started atomic command,
  /// then closes the workflow so the composition root can safely close SQLite.
  @override
  Future<void> close() async {
    _closing = true;
    ++_generation;
    _ticker?.cancel();
    if (_initial?.isCompleted == false) _initial!.complete(false);
    await _subscription?.cancel();
    await _ownerSubscription?.cancel();
    if (_commandDone?.isCompleted == false) await _commandDone!.future;
    final evidence = _clockWrite;
    if (evidence != null) await evidence;
    // A held transition samples its original monotonic clock while draining.
    _stopwatch.stop();
    await super.close();
  }
}
