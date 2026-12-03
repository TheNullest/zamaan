import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';

final class TimerState extends Equatable {
  const TimerState({this.active, this.busy = false, this.error});
  final TimeSession? active;
  final bool busy;
  final String? error;
  @override
  List<Object?> get props => [active, busy, error];
}

class TimerCubit extends Cubit<TimerState> {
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
  final TimeTrackingRepository repository;
  late final StreamSubscription<TimeSession?> _subscription;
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

  Future<void> stop() async {
    final active = state.active;
    if (active == null || state.busy) return;
    await _run(() => repository.stop(active.id));
  }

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

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
