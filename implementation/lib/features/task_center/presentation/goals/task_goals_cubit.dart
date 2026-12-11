// Coordinates cumulative goal/unit/progress commands through repository contracts. Streams
// remain authoritative; generation/lifecycle guards reject stale callbacks.
//
import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:zamaan/core/error/exceptions/failure.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/core/utils/uuid.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/task_goal_repository.dart';

import '../../domain/entities/occurrence_goal_attribution.dart';
import '../activity/occurrence_activity_selection.dart';
import 'quantity_input.dart';

/// Immutable presentation snapshot of definitions, units and observed progress with
/// independent loading/save/error flags.
class TaskGoalsState {
  /// Creates TaskGoalsState from its explicit dependencies and values. Copies supplied
  /// collections where the initializer makes them immutable.
  ///
  /// [progress]: Observed progress keyed by goal identity, not a second stored counter.
  /// [loading]: Whether initial/retry data is still loading.
  /// [saving]: Busy guard while awaiting a persisted mutation result.
  /// [error]: User-visible failure; failed writes retain editable input.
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

  /// Retained goals component of this task goals state value.
  final List<TaskGoal> goals;

  /// Lists owned named units in label/identity order with fixed decimal precision.
  final List<QuantityUnit> units;

  /// Observed progress keyed by goal identity, not a second stored counter.
  final Map<String, GoalProgressValue> progress;

  /// [loading]: Whether initial/retry data is still loading.
  /// [saving]: Busy guard while awaiting a persisted mutation result.
  final bool loading, saving;

  /// User-visible failure; failed writes retain editable input.
  final String? error;

  /// Copies the snapshot, retaining lists/progress/flags unless supplied. Errors persist
  /// unless replaced or clearError is true.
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

/// Coordinates cumulative goal/unit/progress commands through repository contracts.
/// Streams remain authoritative; generation/lifecycle guards reject stale callbacks.
class TaskGoalsCubit extends Cubit<TaskGoalsState> {
  /// Creates TaskGoalsCubit from its explicit dependencies and values. Construction starts
  /// the repository observations/initial load shown below; the owning provider must dispose
  /// it.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  TaskGoalsCubit({required this.repository, required this.target})
    : super(TaskGoalsState()) {
    load();
  }

  /// Injected persistence contract; workflows do not resolve it globally.
  final TaskGoalRepository repository;

  /// Associated task/subtask; where nullable, null denotes a standalone manual record.
  final WorkTarget target;

  /// Owned observation cancelled on retry/disposal to prevent late emissions.
  StreamSubscription<List<TaskGoal>>? _goals;

  /// Owned observation cancelled on retry/disposal to prevent late emissions.
  final _progress = <StreamSubscription<GoalProgressValue>>[];

  /// Observation generation used to ignore callbacks from obsolete loads/subscriptions.
  int _generation = 0;

  /// Lifecycle guard rejecting callbacks after disposal has started.
  bool _closing = false;

  /// Reloads persisted/observed data; lifecycle/generation guards below prevent stale
  /// asynchronous results.
  Future<void> load() async {
    if (state.saving || isClosed || _closing) return;
    // Each replacement owns a generation; late stream events from cancelled
    // observations must not overwrite progress for the newer goal snapshot.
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

  /// Replaces goal subscriptions and advances the generation so old streams cannot
  /// overwrite current progress.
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

  /// Publishes a user-facing error while preserving data/drafts; internal SQL details are
  /// not exposed.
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

  /// Serializes asynchronous mutation and clears busy state in finally; failure retains
  /// editable input.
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

  /// Parses positive whole minutes and persists a cumulative duration goal without
  /// changing completion.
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

  /// Parses an exact decimal amount with unit precision and persists a cumulative quantity
  /// goal.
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

  /// Creates a named unit with explicit decimal precision, then reloads choices. Failure
  /// returns false and keeps the editor draft.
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

  /// Parses positive exact quantity input and records scoped progress; stale/mismatched
  /// goals fail without clearing input.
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

  /// Records a positive exact quantity from the observed S8 snapshot. A bound
  /// revision may be older than the current definition. Unresolved history has
  /// no authority for a new quantity entry; the repository rechecks atomically.
  Future<bool> recordOccurrence(
    OccurrenceActivitySelection selection,
    OccurrenceGoalSnapshot snapshot,
    String amount,
    QuantityUnit unit,
  ) => _save(() async {
    final goal = snapshot.target;
    if (!selection.current ||
        selection.target != target ||
        snapshot.occurrenceId != selection.occurrence.id ||
        snapshot.attribution == OccurrenceGoalAttribution.unresolved ||
        goal == null ||
        goal.target != target ||
        goal.ownerId != selection.schedule.ownerId ||
        goal.scope != TaskGoalScope.occurrence ||
        !state.goals.any((current) => current.id == goal.id) ||
        goal.value is! QuantityGoalTarget ||
        (goal.value as QuantityGoalTarget).unitId != unit.id) {
      throw ArgumentError('Reload the selected occurrence and goal.');
    }
    final delta = parseQuantity(amount, unit.decimalPlaces);
    if (!await selection.confirm() ||
        !selection.current ||
        isClosed ||
        _closing) {
      throw ArgumentError('Occurrence unavailable. Select it again.');
    }
    // The observed revision remains authoritative inside the existing goal
    // repository; the outer transaction independently protects the slot token.
    return selection.commit(
      () => repository.record(
        GoalProgressRecord(
          id: uuidGenerator,
          goalId: goal.id,
          goalRevision: goal.revision,
          occurrenceId: snapshot.occurrenceId,
          delta: delta,
          recordedAt: DateTime.now().toUtc(),
        ),
      ),
    );
  });

  /// Appends a correction to an existing quantity record. The original slot
  /// and revision are copied verbatim; neither target nor scope is reassigned.
  /// The repository validates the original identity and aggregate constraint.
  Future<bool> correctOccurrence(
    OccurrenceActivitySelection selection,
    GoalProgressRecord original,
    String amount,
    QuantityUnit unit, {
    required bool subtract,
  }) => _save(() async {
    final goal = state.goals.where((g) => g.id == original.goalId).firstOrNull;
    if (!selection.current ||
        selection.target != target ||
        original.occurrenceId != selection.occurrence.id ||
        goal == null ||
        goal.target != target ||
        goal.ownerId != selection.schedule.ownerId ||
        goal.scope != TaskGoalScope.occurrence ||
        goal.value is! QuantityGoalTarget ||
        (goal.value as QuantityGoalTarget).unitId != unit.id) {
      throw ArgumentError('The correction does not belong to this occurrence.');
    }
    final delta = parseQuantity(amount, unit.decimalPlaces);
    return repository.record(
      GoalProgressRecord(
        id: uuidGenerator,
        goalId: original.goalId,
        goalRevision: original.goalRevision,
        occurrenceId: original.occurrenceId,
        delta: subtract ? -delta : delta,
        correctionOf: original.id,
        recordedAt: DateTime.now().toUtc(),
      ),
    );
  });

  /// Cancels obsolete goal-progress subscriptions.
  Future<void> _cancelProgress() async {
    final subscriptions = [..._progress];
    _progress.clear();
    await Future.wait(
      subscriptions.map((subscription) => subscription.cancel()),
    );
  }

  /// Cancels owned observations and prevents late callbacks from publishing state.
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
