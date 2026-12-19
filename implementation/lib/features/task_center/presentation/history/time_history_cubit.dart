// Owns observed history and serialized manual/correction commands. Preserves failures and
// guards disposal without duplicating persisted time.
//
import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:zamaan/core/error/exceptions/failure.dart';
import 'package:zamaan/core/utils/uuid.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';

import '../activity/occurrence_activity_selection.dart';
import '../../domain/entities/time_accounting.dart';
import '../../domain/repositories/time_history_queries.dart';

/// Immutable observed audit rows and manual/correction command outcome; overlap warnings
/// belong to the last committed result.
class TimeHistoryState {
  /// Creates TimeHistoryState from its explicit dependencies and values. Copies supplied
  /// collections where the initializer makes them immutable.
  ///
  /// [entries]: Immutable query snapshot including original time and corrections.
  /// [loading]: Whether initial/retry data is still loading.
  /// [saving]: Busy guard while awaiting a persisted mutation result.
  /// [error]: User-visible failure; failed writes retain editable input.
  /// [lastResult]: Last committed manual/correction result including overlap warnings.
  TimeHistoryState({
    List<TimeHistoryEntry> entries = const [],
    this.loading = true,
    this.saving = false,
    this.error,
    this.lastResult,
    this.page,
  }) : entries = List.unmodifiable(entries);

  /// Immutable query snapshot including original time and corrections.
  final List<TimeHistoryEntry> entries;

  /// [loading]: Whether initial/retry data is still loading.
  /// [saving]: Busy guard while awaiting a persisted mutation result.
  final bool loading, saving;

  /// Full query totals and the current page, when using paged storage.
  final TimeHistoryPage? page;

  /// User-visible failure; failed writes retain editable input.
  final String? error;

  /// Last committed manual/correction result including overlap warnings.
  final ManualTimeResult? lastResult;

  /// Copies observed history/flags while retaining an earlier result and error unless
  /// explicitly replaced or clearError is true.
  TimeHistoryState copyWith({
    List<TimeHistoryEntry>? entries,
    bool? loading,
    bool? saving,
    String? error,
    bool clearError = false,
    ManualTimeResult? lastResult,
    TimeHistoryPage? page,
    bool clearRead = false,
  }) => TimeHistoryState(
    entries: clearRead ? const [] : entries ?? this.entries,
    loading: loading ?? this.loading,
    saving: saving ?? this.saving,
    error: clearError ? null : (error ?? this.error),
    lastResult: lastResult ?? this.lastResult,
    page: clearRead ? null : page ?? this.page,
  );
}

/// Owns observed history and serialized manual/correction commands. Preserves failures
/// and guards disposal without duplicating persisted time.
class TimeHistoryCubit extends Cubit<TimeHistoryState> {
  /// Creates TimeHistoryCubit from its explicit dependencies and values. Construction starts
  /// the repository observations/initial load shown below; the owning provider must dispose
  /// it.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  /// [selection]: Optional explicit slot; the route owns its lifetime.
  TimeHistoryCubit({required this.repository, this.target, this.selection})
    : super(TimeHistoryState()) {
    final store = queries;
    _owner = store?.historyOwner;
    _profiles = store?.historyOwners.listen(
      (owner) {
        if (owner != _owner) _revoke();
      },
      onError: (Object _) => _revoke(),
      onDone: _revoke,
    );
    load();
  }

  /// Injected persistence contract; workflows do not resolve it globally.
  final TimeTrackingRepository repository;

  /// Associated task/subtask; where nullable, null denotes a standalone manual record.
  final WorkTarget? target;

  /// Fixed occurrence context for selected-slot history and new manual writes.
  final OccurrenceActivitySelection? selection;

  /// Interactive read capability, when supplied by the backing repository.
  TimeHistoryQueries? get queries => repository is TimeHistoryQueries
      ? repository as TimeHistoryQueries
      : null;

  /// Profile captured before the first read, including for retries and paging.
  late final String? _owner;

  /// Cancels profile observation when this Cubit is closed.
  StreamSubscription<String>? _profiles;

  /// A departed profile never regains authority for this retained workflow.
  bool _revoked = false;

  /// Revokes all read and write authority before clearing the rendered page.
  void _revoke() {
    if (_revoked || _closing || isClosed) return;
    _revoked = true;
    ++_generation;
    unawaited(_subscription?.cancel());
    emit(TimeHistoryState(loading: false));
  }

  /// Current effective read scope. Command targets remain independently pinned.
  TimeHistoryScope? _scope;

  /// Applies the view's confirmed filter and returns to the first page.
  void filter(TimeHistoryScope scope) {
    _scope = scope;
    if (queries != null) _loadPage(0);
  }

  /// Owned observation cancelled on retry/disposal to prevent late emissions.
  StreamSubscription<Object>? _subscription;

  /// Lifecycle guard rejecting callbacks after disposal has started.
  bool _closing = false;

  /// Observation generation used to ignore callbacks from obsolete loads/subscriptions.
  int _generation = 0;

  /// Whether this workflow can still emit state before disposal starts.
  bool get _active =>
      !_revoked &&
      !_closing &&
      !isClosed &&
      selection?.current != false &&
      (_owner == null || queries?.historyOwner == _owner);

  /// Whether this route can still display or act on its originating profile.
  bool get available => _active;

  /// Reloads persisted/observed data; lifecycle/generation guards below prevent stale
  /// asynchronous results.
  Future<void> load() => _loadPage(state.page?.page ?? 0);

  /// Replaces the observation with one page of the established filter.
  Future<void> _loadPage(int page) async {
    if (!_active) return;
    final generation = ++_generation;
    // The superseded observer can still be releasing an in-flight read.
    // Generation checks fence its callbacks while the next query starts.
    unawaited(_subscription?.cancel());
    emit(state.copyWith(loading: true, clearError: true, clearRead: true));
    try {
      if (queries case final store?) {
        final scope = _scope;
        _subscription = store
            .watchHistoryPage((
              target: target ?? scope?.target,
              standalone: target == null && (scope?.standalone ?? false),
              occurrenceId: selection?.occurrence.id,
              window: scope?.window ?? const TimeAccountingWindow(),
              now: scope?.now ?? DateTime.now(),
            ), page)
            .listen(
              (result) {
                if (_active && generation == _generation) {
                  emit(
                    state.copyWith(
                      entries: result.entries,
                      page: result,
                      loading: false,
                    ),
                  );
                }
              },
              onError: (Object error) {
                if (generation == _generation) _failed(error);
              },
            );
        return;
      }
      _subscription = repository
          .watchHistory(target: target)
          .listen(
            (entries) {
              if (_active && generation == _generation) {
                emit(
                  state.copyWith(
                    entries: selection == null
                        ? entries
                        : entries
                              .where(
                                (entry) =>
                                    entry.occurrenceId ==
                                    selection!.occurrence.id,
                              )
                              .toList(),
                    loading: false,
                  ),
                );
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

  /// Requests the next or previous page without changing save authority.
  void browse(int change) => _loadPage((state.page?.page ?? 0) + change);

  /// Publishes a user-facing error while preserving data/drafts; internal SQL details are
  /// not exposed.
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

  /// Serializes manual/correction persistence, converts instants to UTC and checks the
  /// observed revision. Returns false on failure/disposal; overlaps publish only after
  /// commit. A selected new record uses the atomic observed-slot gate;
  /// existing corrections retain their recorded association.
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
      final selected = selection;
      if (selected != null) {
        if (this.target != selected.target ||
            (correcting != null &&
                (correcting.target != selected.target ||
                    correcting.occurrenceId != selected.occurrence.id))) {
          throw ArgumentError('The record does not belong to this selection.');
        }
        if (correcting == null && !await selected.confirm()) {
          throw ArgumentError('Occurrence unavailable. Select it again.');
        }
        if (!_active) return false;
      }

      /// Persists the draft without updating UI state inside the transaction.
      EResultFuture<ManualTimeResult> record() => repository.recordManual(
        sessionId: uuidGenerator,
        target: this.target ?? target,
        from: from.toUtc(),
        until: until.toUtc(),
        occurrenceId: selected?.occurrence.id,
      );
      final result = correcting == null
          ? (selected == null ? await record() : await selected.commit(record))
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

  /// Cancels owned observations and prevents late callbacks from publishing state.
  @override
  Future<void> close() async {
    _closing = true;
    ++_generation;
    final history = _subscription?.cancel();
    final profiles = _profiles?.cancel();
    await history;
    await profiles;
    return super.close();
  }
}
