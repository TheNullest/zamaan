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

  /// Clock inconsistency detected in this process; no automatic repair is made.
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
/// Clock divergence only blocks commands and exposes an error: it never changes
/// historical timestamps or decides an unresolved clock-recovery policy.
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
      'Device clock changed. Timer data is unchanged; restore/review the clock before continuing.';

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

  /// Whether callbacks/commands may publish state during the current lifecycle.
  bool get _alive => !_closing && !isClosed;

  /// Monotonic time since this process/test clock started.
  Duration get _monotonicNow => _monotonicClock?.call() ?? _stopwatch.elapsed;

  /// Retries observation after a recoverable read failure without resetting data.
  Future<bool> refresh() async {
    if (!_alive || _commandInFlight) return false;
    return _observe();
  }

  /// Rechecks the current running segment against its existing clock anchor.
  ///
  /// Returns true only for a ready, live, non-busy observation with consistent
  /// clock samples. No subscription is replaced, no boundary is changed, and
  /// no elapsed time is persisted. An unavailable observation requires
  /// [refresh], not a new clock anchor. Clear only a resolved clock rejection,
  /// leaving unrelated command or read errors intact.
  bool recheckClock() {
    if (!_alive ||
        !state.ready ||
        _commandInFlight ||
        state.active == null ||
        _anchorWall == null) {
      return false;
    }
    _tick();
    if (state.clockIssue) return false;
    if (state.error == _clockIssueError) {
      emit(state.copyWith(clearError: true));
    }
    return true;
  }

  /// Removes stale owner data immediately, then reloads after any atomic command
  /// drains. Profile creation can therefore recover an initially ownerless app.
  Future<void> _ownerChanged() async {
    if (!_alive) return;
    ++_generation;
    if (_initial?.isCompleted == false) _initial!.complete(false);
    emit(TimerState(busy: _commandInFlight));
    if (_commandDone?.isCompleted == false) await _commandDone!.future;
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

  /// Recomputes elapsed display independently of frame/ticker delays. A negative
  /// open interval or significant clock divergence is shown as untrusted; only
  /// committed duration is displayed until the clock is consistent again.
  /// This fallback is presentation-only and never closes or repairs a segment.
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
    final issue =
        now.isBefore(running.runningSince!) ||
        monotonic.isNegative ||
        openElapsed.isNegative ||
        discrepancy.abs() > clockTolerance;
    emit(
      state.copyWith(
        elapsed: issue ? running.recorded : running.recorded + openElapsed,
        clockIssue: issue,
      ),
    );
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
            );
      final result = selection == null
          ? await command()
          : await selection.commit(command);
      return result.map((_) {});
    });
  }

  /// Closes a running interval but retains its session for explicit resumption.
  Future<bool> pause(String id) => _run(() => repository.pause(id));

  /// Resumes this retained session, optionally switching atomically from the
  /// active timer identified in a user confirmation.
  Future<bool> resume(String id, {String? switchFromSessionId}) async {
    if (!_alive || !state.ready || _commandInFlight) return false;
    if (state.active?.id == id) return true;
    if (!_confirm(switchFromSessionId)) return false;
    return _run(
      () => repository.resume(id, switchingFromSessionId: switchFromSessionId),
    );
  }

  /// Stops a running or paused session. Omitting [id] selects the current runner.
  Future<bool> stop([String? id]) async {
    final selected = id ?? state.active?.id;
    if (selected == null) return false;
    return _run(() => repository.stop(selected));
  }

  /// Keeps a command busy through its persisted outcome and current snapshot read.
  /// Exceptions and read failures do not unlock a competing in-flight command.
  Future<bool> _run(Future<EResult<void>> Function() command) async {
    if (!_alive || !state.ready || _commandInFlight) return false;
    _tick();
    if (state.clockIssue) {
      emit(state.copyWith(error: _clockIssueError));
      return false;
    }
    // A profile transition invalidates both the command response and its
    // subsequent snapshot, even if the original profile is selected again.
    final generation = _generation;
    _commandInFlight = true;
    final done = Completer<void>();
    _commandDone = done;
    emit(state.copyWith(busy: true, clearError: true));
    try {
      final result = await command();
      if (!_alive || generation != _generation) return false;
      final failure = result.fold<String?>(
        (failure) => failure.message,
        (_) => null,
      );
      if (failure != null) {
        emit(state.copyWith(error: failure));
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
    _stopwatch.stop();
    if (_initial?.isCompleted == false) _initial!.complete(false);
    await _subscription?.cancel();
    await _ownerSubscription?.cancel();
    if (_commandDone?.isCompleted == false) await _commandDone!.future;
    await super.close();
  }
}
