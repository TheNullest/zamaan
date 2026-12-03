import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:zamaan/core/error/exceptions/failure.dart';
import 'package:zamaan/core/utils/uuid.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';

class TimeHistoryState {
  TimeHistoryState({
    List<TimeHistoryEntry> entries = const [],
    this.loading = true,
    this.saving = false,
    this.error,
    this.lastResult,
  }) : entries = List.unmodifiable(entries);
  final List<TimeHistoryEntry> entries;
  final bool loading, saving;
  final String? error;
  final ManualTimeResult? lastResult;

  TimeHistoryState copyWith({
    List<TimeHistoryEntry>? entries,
    bool? loading,
    bool? saving,
    String? error,
    bool clearError = false,
    ManualTimeResult? lastResult,
  }) => TimeHistoryState(
    entries: entries ?? this.entries,
    loading: loading ?? this.loading,
    saving: saving ?? this.saving,
    error: clearError ? null : (error ?? this.error),
    lastResult: lastResult ?? this.lastResult,
  );
}

class TimeHistoryCubit extends Cubit<TimeHistoryState> {
  TimeHistoryCubit({required this.repository, this.target})
    : super(TimeHistoryState()) {
    load();
  }
  final TimeTrackingRepository repository;
  final WorkTarget? target;
  StreamSubscription<List<TimeHistoryEntry>>? _subscription;
  bool _closing = false;
  int _generation = 0;
  bool get _active => !_closing && !isClosed;

  Future<void> load() async {
    if (!_active || state.saving) return;
    final generation = ++_generation;
    await _subscription?.cancel();
    if (!_active || generation != _generation) return;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      _subscription = repository
          .watchHistory(target: target)
          .listen(
            (entries) {
              if (_active && generation == _generation) {
                emit(state.copyWith(entries: entries, loading: false));
              }
            },
            onError: (Object error) {
              if (generation == _generation) _failed(error);
            },
          );
    } on Object catch (error) {
      _failed(error);
    }
  }

  void _failed(Object error) {
    if (!_active) return;
    emit(
      state.copyWith(
        loading: false,
        error: switch (error) {
          Failure f => f.message,
          ArgumentError e => e.message.toString(),
          _ => 'Unable to load or save time history. Please retry.',
        },
      ),
    );
  }

  Future<bool> save({
    required DateTime from,
    required DateTime until,
    WorkTarget? target,
    TimeHistoryEntry? correcting,
    String reason = '',
  }) async {
    if (!_active || state.saving || state.loading) return false;
    emit(state.copyWith(saving: true, clearError: true));
    try {
      final result = correcting == null
          ? await repository.recordManual(
              sessionId: uuidGenerator,
              target: this.target ?? target,
              from: from.toUtc(),
              until: until.toUtc(),
            )
          : await repository.correct(
              segmentId: correcting.original.id,
              from: from.toUtc(),
              until: until.toUtc(),
              reason: reason,
              expectedRevision: correcting.revision,
            );
      if (!_active) return false;
      return result.fold<bool>(
        (failure) {
          _failed(failure);
          return false;
        },
        (value) {
          emit(state.copyWith(lastResult: value));
          return true;
        },
      );
    } on Object catch (error) {
      _failed(error);
      return false;
    } finally {
      if (_active) emit(state.copyWith(saving: false));
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    ++_generation;
    await _subscription?.cancel();
    return super.close();
  }
}
