// Coordinates scoped goal/unit/progress commands through repository contracts. Streams
// remain authoritative; generation/lifecycle guards reject stale callbacks.
//
import 'dart:async';

import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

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
    this.revoked = false,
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

  /// Terminal route state after losing the original profile.
  final bool revoked;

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
    revoked: revoked,
    goals: goals ?? this.goals,
    units: units ?? this.units,
    progress: progress ?? this.progress,
    loading: loading ?? this.loading,
    saving: saving ?? this.saving,
    error: clearError ? null : (error ?? this.error),
  );
}

/// Coordinates scoped goal/unit/progress commands through repository contracts.
/// Streams remain authoritative; generation/lifecycle guards reject stale callbacks.
class TaskGoalsCubit extends Cubit<TaskGoalsState> {
  /// Creates TaskGoalsCubit from its explicit dependencies and values. Construction starts
  /// the repository observations/initial load shown below; the owning provider must dispose
  /// it.
  ///
  /// [identity] guards profile changes in production.
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  TaskGoalsCubit({
    required this.repository,
    required this.target,
    CurrentUserProvider? identity,
  }) : super(TaskGoalsState()) {
    // Production routes capture the original profile once. Even a rapid
    // away/back transition permanently invalidates pending edits.
    final owner = identity?.userId;
    _profiles = identity?.userChanges.listen(
      (user) {
        if (user?.id != owner) _revoke();
      },
      onError: (Object _) => _revoke(),
      onDone: _revoke,
    );
    load();
  }

  /// Production identity observation, cancelled with the route.
  StreamSubscription<Object?>? _profiles;

  /// Stops new commands and removes old-profile data immediately.
  void _revoke() {
    if (_closing || isClosed) return;
    _closing = true;
    ++_generation;
    emit(TaskGoalsState(loading: false, revoked: true));
    unawaited(_goals?.cancel());
    unawaited(_cancelProgress());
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
    if (_closing || generation != _generation) return;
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

  /// The Cubit can be permanently revoked before Bloc finishes disposal.
  bool _current() => !_closing && !isClosed;

  /// Serializes asynchronous mutation and clears busy state in finally; failure retains
  /// editable input. [routeCurrent] suppresses stale results when the parent
  /// selection is revoked before its child Cubit is closed.
  Future<bool> _save<T>(
    Future<EResult<T>> Function() action, {
    bool Function()? routeCurrent,
  }) async {
    if (isClosed || _closing || state.loading || state.saving) return false;
    emit(state.copyWith(saving: true, clearError: true));
    try {
      final result = await action();
      if (!_current() || routeCurrent?.call() == false) return false;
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

  /// Validates whole [minutes] before constructing a platform-safe duration.
  DurationGoalTarget _duration(String minutes) {
    final amount = parseQuantity(minutes, 0);
    if (amount > 9007199254740991 ~/ Duration.microsecondsPerMinute) {
      throw ArgumentError('Duration exceeds the supported range.');
    }
    return DurationGoalTarget(Duration(minutes: amount));
  }

  /// Parses an amount against immutable [goal] metadata for review and save.
  GoalTarget replacement(TaskGoal goal, String amount) => switch (goal.value) {
    DurationGoalTarget() => _duration(amount),
    QuantityGoalTarget v => QuantityGoalTarget(
      unitId: v.unitId,
      minorUnits: parseQuantity(
        amount,
        state.units.singleWhere((u) => u.id == v.unitId).decimalPlaces,
      ),
    ),
  };

  /// Submits the original optimistic token, never rebasing a stale draft.
  Future<bool> revise(TaskGoal goal, String amount) => _save(() {
    if (!state.goals.contains(goal)) {
      throw ArgumentError('Goal changed. Reload before editing.');
    }
    return repository.revise(
      goal,
      replacement(goal, amount),
      current: _current,
    );
  });

  /// Binds the explicitly reviewed retained revision. History is independent
  /// of new activity eligibility. The repository checks conflicts atomically.
  Future<bool> assign(
    OccurrenceActivitySelection selection,
    OccurrenceGoalRepository authority,
    TaskGoal selected,
  ) => _save(() {
    if (!selection.current ||
        selection.target != target ||
        selected.target != target ||
        selected.ownerId != selection.schedule.ownerId ||
        !state.goals.any((g) => g.id == selected.id)) {
      throw ArgumentError('Reload the selected occurrence and goal.');
    }
    // The parent selection owns permanent profile revocation. The child
    // can also close independently while a binding write is in flight.
    return authority.assignHistoricalTarget(
      selected,
      selection.occurrence.id,
      current: () => _current() && selection.current,
    );
  }, routeCurrent: () => selection.current);

  /// Creates one duration definition at the selected [scope].
  Future<bool> createDuration(
    String minutes, [
    TaskGoalScope scope = TaskGoalScope.cumulative,
  ]) => _save(() {
    return repository.create(
      id: uuidGenerator,
      target: target,
      scope: scope,
      value: _duration(minutes),
      current: _current,
    );
  });

  /// Parses an exact decimal amount with unit precision and persists a scoped quantity
  /// goal.
  Future<bool> createQuantity(
    String amount,
    QuantityUnit unit, [
    TaskGoalScope scope = TaskGoalScope.cumulative,
  ]) => _save(
    () => repository.create(
      id: uuidGenerator,
      target: target,
      scope: scope,
      current: _current,
      value: QuantityGoalTarget(
        minorUnits: parseQuantity(amount, unit.decimalPlaces),
        unitId: unit.id,
      ),
    ),
  );

  /// Creates a named unit with explicit decimal precision under the route guard,
  /// then reloads choices. Failure returns false and retains the draft.
  Future<bool> createUnit(String label, int decimalPlaces) => _save(() async {
    final result = await repository.createUnit(
      QuantityUnit(
        id: uuidGenerator,
        label: label,
        decimalPlaces: decimalPlaces,
      ),
      current: _current,
    );
    // Hold the save guard until choices refresh. A read failure after a
    // successful commit must not invite a second insert of the same unit.
    if (result.isRight() && !isClosed && !_closing) {
      final units = await repository.units();
      if (!isClosed && !_closing) {
        units.fold(_failed, (values) => emit(state.copyWith(units: values)));
      }
    }
    return result;
  });

  /// Parses positive exact quantity input against the currently observed unit.
  /// The repository rechecks the revision and route inside its transaction;
  /// stale or mismatched values fail without clearing input.
  Future<bool> record(TaskGoal goal, String amount, QuantityUnit unit) =>
      _save(() {
        if (!state.goals.contains(goal) ||
            goal.scope != TaskGoalScope.cumulative ||
            goal.value is! QuantityGoalTarget ||
            (goal.value as QuantityGoalTarget).unitId != unit.id ||
            !state.units.contains(unit)) {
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
          current: _current,
        );
      });

  /// Appends an explicit signed correction for a cumulative quantity entry.
  /// The selected original retains its revision even after a target edit.
  /// Current observed goal/unit identity is checked before submission; the
  /// repository validates original identity, scope, nonnegative aggregate and
  /// route authorization atomically. No history row is overwritten.
  Future<bool> correctCumulative(
    TaskGoal goal,
    GoalProgressRecord original,
    String amount,
    QuantityUnit unit, {
    required bool subtract,
  }) => _save(() {
    if (!state.goals.contains(goal) ||
        goal.target != target ||
        goal.scope != TaskGoalScope.cumulative ||
        goal.value is! QuantityGoalTarget ||
        (goal.value as QuantityGoalTarget).unitId != unit.id ||
        !state.units.contains(unit) ||
        original.goalId != goal.id ||
        original.occurrenceId != null ||
        original.correctionOf != null ||
        original.delta <= 0) {
      throw ArgumentError(
        'Reload the original quantity entry before correcting.',
      );
    }
    final delta = parseQuantity(amount, unit.decimalPlaces);
    return repository.record(
      GoalProgressRecord(
        id: uuidGenerator,
        goalId: original.goalId,
        goalRevision: original.goalRevision,
        delta: subtract ? -delta : delta,
        correctionOf: original.id,
        recordedAt: DateTime.now().toUtc(),
      ),
      current: _current,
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
        (goal.value as QuantityGoalTarget).unitId != unit.id ||
        !state.units.contains(unit)) {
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
        current: () => _current() && selection.current,
      ),
    );
  }, routeCurrent: () => selection.current);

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
        (goal.value as QuantityGoalTarget).unitId != unit.id ||
        !state.units.contains(unit)) {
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
      current: () => _current() && selection.current,
    );
  }, routeCurrent: () => selection.current);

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
      if (_profiles != null) _profiles!.cancel(),
      if (_goals != null) _goals!.cancel(),
      _cancelProgress(),
    ]);
    return super.close();
  }
}
