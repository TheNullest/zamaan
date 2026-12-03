import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:zamaan/core/error/exceptions/failure.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/core/utils/uuid.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/task_goal_repository.dart';

import 'quantity_input.dart';

class TaskGoalsState {
  TaskGoalsState({
    List<TaskGoal> goals = const [],
    List<QuantityUnit> units = const [],
    Map<String, GoalProgressValue> progress = const {},
    this.loading = true,
    this.saving = false,
    this.error,
  }) : goals = List.unmodifiable(goals),
       units = List.unmodifiable(units),
       progress = Map.unmodifiable(progress);
  final List<TaskGoal> goals;
  final List<QuantityUnit> units;
  final Map<String, GoalProgressValue> progress;
  final bool loading, saving;
  final String? error;

  TaskGoalsState copyWith({
    List<TaskGoal>? goals,
    List<QuantityUnit>? units,
    Map<String, GoalProgressValue>? progress,
    bool? loading,
    bool? saving,
    String? error,
    bool clearError = false,
  }) => TaskGoalsState(
    goals: goals ?? this.goals,
    units: units ?? this.units,
    progress: progress ?? this.progress,
    loading: loading ?? this.loading,
    saving: saving ?? this.saving,
    error: clearError ? null : (error ?? this.error),
  );
}

class TaskGoalsCubit extends Cubit<TaskGoalsState> {
  TaskGoalsCubit({required this.repository, required this.target})
    : super(TaskGoalsState()) {
    load();
  }
  final TaskGoalRepository repository;
  final WorkTarget target;
  StreamSubscription<List<TaskGoal>>? _goals;
  final _progress = <StreamSubscription<GoalProgressValue>>[];
  int _generation = 0;
  bool _closing = false;

  Future<void> load() async {
    if (state.saving || isClosed || _closing) return;
    final generation = ++_generation;
    await _goals?.cancel();
    await _cancelProgress();
    if (isClosed || _closing || generation != _generation) return;
    emit(state.copyWith(loading: true, clearError: true));
    final units = await repository.units();
    if (isClosed || _closing || generation != _generation) return;
    units.fold((failure) => _failed(failure), (values) {
      emit(state.copyWith(units: values));
      _goals = repository
          .watchForTarget(target)
          .listen(_observeGoals, onError: _failed);
    });
  }

  void _observeGoals(List<TaskGoal> goals) {
    if (isClosed || _closing) return;
    final generation = ++_generation;
    for (final subscription in _progress) {
      unawaited(subscription.cancel());
    }
    _progress.clear();
    emit(state.copyWith(goals: goals, progress: {}, loading: false));
    for (final goal in goals.where(
      (g) => g.scope == TaskGoalScope.cumulative,
    )) {
      _progress.add(
        repository
            .watchProgress(goal)
            .listen(
              (value) {
                if (!isClosed && !_closing && generation == _generation) {
                  emit(
                    state.copyWith(
                      progress: {...state.progress, goal.id: value},
                    ),
                  );
                }
              },
              onError: (Object error) {
                if (generation == _generation) _failed(error);
              },
            ),
      );
    }
  }

  void _failed(Object error) {
    if (isClosed || _closing) return;
    emit(
      state.copyWith(
        loading: false,
        error: switch (error) {
          Failure f => f.message,
          ArgumentError e => e.message.toString(),
          _ => 'Unable to load or save goals. Please retry.',
        },
      ),
    );
  }

  Future<bool> _save<T>(Future<EResult<T>> Function() action) async {
    if (isClosed || _closing || state.loading || state.saving) return false;
    emit(state.copyWith(saving: true, clearError: true));
    try {
      final result = await action();
      if (isClosed || _closing) return false;
      return result.fold<bool>((failure) {
        _failed(failure);
        return false;
      }, (_) => true);
    } on Object catch (error) {
      _failed(error);
      return false;
    } finally {
      if (!isClosed && !_closing) emit(state.copyWith(saving: false));
    }
  }

  Future<bool> createDuration(String minutes) => _save(() {
    final amount = parseQuantity(minutes, 0);
    if (amount > 9007199254740991 ~/ Duration.microsecondsPerMinute) {
      throw ArgumentError('Duration exceeds the supported range.');
    }
    return repository.create(
      id: uuidGenerator,
      target: target,
      scope: TaskGoalScope.cumulative,
      value: DurationGoalTarget(Duration(minutes: amount)),
    );
  });

  Future<bool> createQuantity(String amount, QuantityUnit unit) => _save(
    () => repository.create(
      id: uuidGenerator,
      target: target,
      scope: TaskGoalScope.cumulative,
      value: QuantityGoalTarget(
        minorUnits: parseQuantity(amount, unit.decimalPlaces),
        unitId: unit.id,
      ),
    ),
  );

  Future<bool> createUnit(String label, int decimalPlaces) async {
    final saved = await _save(
      () => repository.createUnit(
        QuantityUnit(
          id: uuidGenerator,
          label: label,
          decimalPlaces: decimalPlaces,
        ),
      ),
    );
    if (saved && !isClosed && !_closing) {
      final units = await repository.units();
      if (!isClosed && !_closing) {
        units.fold(_failed, (values) => emit(state.copyWith(units: values)));
      }
    }
    return saved;
  }

  Future<bool> record(TaskGoal goal, String amount, QuantityUnit unit) =>
      _save(() {
        if (!state.goals.contains(goal) ||
            goal.scope != TaskGoalScope.cumulative ||
            goal.value is! QuantityGoalTarget ||
            (goal.value as QuantityGoalTarget).unitId != unit.id) {
          throw ArgumentError('Reload the goal before recording progress.');
        }
        return repository.record(
          GoalProgressRecord(
            id: uuidGenerator,
            goalId: goal.id,
            goalRevision: goal.revision,
            delta: parseQuantity(amount, unit.decimalPlaces),
            recordedAt: DateTime.now().toUtc(),
          ),
        );
      });

  Future<void> _cancelProgress() async {
    final subscriptions = [..._progress];
    _progress.clear();
    await Future.wait(
      subscriptions.map((subscription) => subscription.cancel()),
    );
  }

  @override
  Future<void> close() async {
    _closing = true;
    ++_generation;
    await Future.wait([
      if (_goals != null) _goals!.cancel(),
      _cancelProgress(),
    ]);
    return super.close();
  }
}
