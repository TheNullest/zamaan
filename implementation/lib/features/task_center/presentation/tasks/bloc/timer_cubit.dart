// Coordinates explicit timer commands and observes the authoritative active session.
// Persistence enforces one running timer per profile.
//
import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';

/// Observed active timer plus command busy/error metadata; does not store a separate
/// elapsed-time counter.
final class TimerState extends Equatable {
  /// Creates TimerState from its explicit dependencies and values. Copies supplied
  /// collections where the initializer makes them immutable.
  ///
  /// [active]: Observed running timer, or null when none is running.
  /// [busy]: Guard against competing commands while a mutation is pending.
  /// [error]: User-visible failure; failed writes retain editable input.
  const TimerState({this.active, this.busy = false, this.error});

  /// Observed running timer, or null when none is running.
  final TimeSession? active;

  /// Guard against competing commands while a mutation is pending.
  final bool busy;

  /// User-visible failure; failed writes retain editable input.
  final String? error;

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [active, busy, error];
}

/// Coordinates explicit timer commands and observes the authoritative active session.
/// Persistence enforces one running timer per profile.
class TimerCubit extends Cubit<TimerState> {
  /// Creates TimerCubit from its explicit dependencies and values. Construction starts the
  /// repository observations/initial load shown below; the owning provider must dispose it.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  TimerCubit(this.repository) : super(const TimerState()) {
    _subscription = repository.watchActive().listen(
      (active) {
        if (!isClosed) {
          emit(
            TimerState(active: active, busy: state.busy, error: state.error),
          );
        }
      },
      onError: (Object error) {
        if (!isClosed) {
          emit(
            TimerState(
              active: state.active,
              error: 'Unable to recover the active timer.',
            ),
          );
        }
      },
    );
  }

  /// Injected persistence contract; workflows do not resolve it globally.
  final TimeTrackingRepository repository;

  /// Owned observation cancelled on retry/disposal to prevent late emissions.
  late final StreamSubscription<TimeSession?> _subscription;

  /// Starts the requested target, or switches only when switchConfirmed is true. Unconfirmed
  /// switching emits a visible error; persistence enforces the active-session constraint.
  Future<void> start(WorkTarget target, {bool switchConfirmed = false}) async {
    if (state.busy) return;
    final active = state.active;
    if (active != null && !switchConfirmed) {
      emit(
        TimerState(
          active: active,
          error: 'Confirm switching the active timer.',
        ),
      );
      return;
    }
    await _run(() async {
      final result = active == null
          ? await repository.start(sessionId: const Uuid().v4(), target: target)
          : await repository.switchTo(
              currentSessionId: active.id,
              newSessionId: const Uuid().v4(),
              target: target,
            );
      return result.map((_) {});
    });
  }

  /// Atomically closes a running segment and stops its session; already-stopped sessions
  /// add no time.
  Future<void> stop() async {
    final active = state.active;
    if (active == null || state.busy) return;
    await _run(() => repository.stop(active.id));
  }

  /// Awaits a serialized timer command and publishes busy/error state without inventing
  /// elapsed time.
  Future<void> _run(Future<EResult<void>> Function() command) async {
    emit(TimerState(active: state.active, busy: true));
    final result = await command();
    if (isClosed) return;
    result.fold(
      (failure) =>
          emit(TimerState(active: state.active, error: failure.message)),
      (_) => emit(TimerState(active: state.active)),
    );
  }

  /// Cancels the active-session subscription before closing the Cubit; callers must await
  /// this asynchronous cleanup.
  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
