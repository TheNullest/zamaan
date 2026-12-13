import 'dart:async';

import 'package:bloc/bloc.dart';

import '../../domain/entities/schedule/materialization_window.dart';
import '../../domain/entities/schedule/schedule_definition.dart';
import '../../domain/repositories/schedule_repository.dart';
import 'calendar_navigation.dart';

/// Loading and failure never masquerade as an empty successful result.
sealed class CalendarResult {
  /// Only this library defines query result variants.
  const CalendarResult();
}

/// Materialization or the first persisted snapshot is outstanding.
final class CalendarLoading extends CalendarResult {
  /// No previous owner/window rows are retained while loading.
  const CalendarLoading();
}

/// Complete persisted membership, including an explicitly successful empty list.
final class CalendarRows extends CalendarResult {
  /// Snapshots [rows] without exposing list mutation to consumers.
  CalendarRows._(List<ScheduleOccurrence> rows, this.sources)
    : rows = List.unmodifiable(rows);

  /// Read-only schedule-to-target context captured for this owner and request.
  final Map<String, CalendarSource> sources;

  /// Effective placement and original identity from the same committed row.
  final List<ScheduleOccurrence> rows;

  /// Traverses the stable SQL order in the direction selected by [navigation].
  Iterable<ScheduleOccurrence> ordered(CalendarNavigation navigation) =>
      navigation.descending ? rows.reversed : rows;
}

/// The window was not successfully resolved; no partial agenda is published.
final class CalendarFailure extends CalendarResult {
  /// Carries the scheduling or observation [message] for retry/reporting.
  const CalendarFailure(this.message);

  /// Explicit reason, including unsupported timezone coverage.
  final String message;
}

/// An immutable request captured before any asynchronous work.
typedef _Job = ({
  int token,
  List<CalendarSource> sources,
  MaterializationWindow window,
  CalendarFilters filters,
});

/// One route-scoped worker. Input changes can schedule work; placement
/// snapshots can only publish rows. At most one materialization is in flight
/// and one latest request pending, even during rapid navigation or travel.
final class CalendarCubit extends Cubit<CalendarResult> {
  /// Takes ownership of [navigation]; [repository] remains composition-owned.
  CalendarCubit(this.repository, this.navigation)
    : super(const CalendarLoading()) {
    navigation.addListener(_changed);
    refresh();
  }

  /// Existing atomic materializer and committed queries.
  final ScheduleRepository repository;

  /// Sole owner of date, preferences and filters.
  final CalendarNavigation navigation;

  /// Input and output have separate lifetimes and dependencies.
  StreamSubscription<List<CalendarSource>>? _inputs;

  /// Cancelled on any new request, before accepting another snapshot.
  StreamSubscription<List<ScheduleOccurrence>>? _rows;

  /// Identity of the currently authorized input subscription.
  int _scope = 0;

  /// Changes for every invalidation, including within a single input stream.
  int _token = 0;

  /// Latest input batch not yet claimed by the single worker.
  _Job? _pending;

  /// Completes after stale in-flight materialization exits.
  Future<void>? _worker;

  /// Reject lifecycle callbacks as soon as shutdown begins, not only after
  /// the last outstanding materialization and stream cancellation complete.
  bool _closing = false;

  /// Display-only changes do not restart the data pipeline.
  (String?, int, int, CalendarFilters)? _selection;

  /// Projection-affecting navigation inputs; sort/display remain local.
  (String?, int, int, CalendarFilters) get _query =>
      (navigation.owner, navigation.first, navigation.span, navigation.filters);

  /// Restarts only for a changed owner, visible day range or filter.
  void _changed() {
    if (_selection != _query) refresh();
  }

  /// Recaptures local boundaries and requests fresh device-zone projection.
  /// Used on resume and explicit retry, even for an unchanged selected day.
  void refresh() {
    if (_closing) return;
    final scope = ++_scope;
    _invalidate();
    unawaited(_inputs?.cancel());
    _inputs = null;
    final filters = navigation.filters;
    _selection = _query;
    if (navigation.owner == null) {
      emit(CalendarRows._(const [], const {}));
      return;
    }
    try {
      final window = navigation.window;
      _inputs = repository
          .watchCalendarInputs(
            projectId: filters.project,
            categoryId: filters.category,
            tagId: filters.tag,
          )
          .listen(
            (sources) {
              if (scope != _scope) return;
              _invalidate();
              _pending = (
                token: _token,
                sources: sources,
                window: window,
                filters: filters,
              );
              _worker ??= _drain();
            },
            onError: (Object error) {
              if (scope == _scope) {
                _invalidate();
                emit(CalendarFailure(error.toString()));
              }
            },
          );
    } catch (error) {
      emit(CalendarFailure(error.toString()));
    }
  }

  /// Drop output authority synchronously; late callbacks cannot refill state.
  void _invalidate() {
    _token++;
    _pending = null;
    unawaited(_rows?.cancel());
    _rows = null;
    emit(const CalendarLoading());
  }

  /// Serially materialize per schedule using existing recurrence cursor budgets.
  /// A superseded job stops between schedules; an already-started transaction
  /// retains the repository's revision, identity and rollback protections.
  Future<void> _drain() async {
    // Defer entry until the future is assigned, even for an empty batch.
    await Future<void>.value();
    while (_pending != null) {
      final job = _pending!;
      _pending = null;
      try {
        for (final source in job.sources) {
          if (job.token != _token) break;
          final definition = source.definition;
          // A legacy source contributes its persisted rows, but never expands.
          if (definition == null) continue;
          final result = await repository.materialize(definition, job.window);
          result.fold((failure) => throw StateError(failure.message), (_) {});
        }
        if (job.token != _token) continue;
        final sources = Map<String, CalendarSource>.unmodifiable({
          for (final source in job.sources) source.scheduleId: source,
        });
        final window = job.window;
        _rows = repository
            .watchPlacements(
              window.from,
              window.until,
              civilFrom: window.civilFrom,
              civilUntil: window.civilUntil,
              projectId: job.filters.project,
              categoryId: job.filters.category,
              tagId: job.filters.tag,
            )
            .listen(
              (rows) {
                // A concurrent membership edit can notify the placement stream
                // first. Wait for its matching input generation, never attach
                // stale or missing target metadata to a newly visible record.
                if (job.token == _token &&
                    rows.every((r) => sources.containsKey(r.scheduleId))) {
                  emit(CalendarRows._(rows, sources));
                }
              },
              onError: (Object error) {
                if (job.token == _token) {
                  emit(CalendarFailure(error.toString()));
                }
              },
            );
      } catch (error) {
        if (job.token == _token) emit(CalendarFailure(error.toString()));
      }
    }
    _worker = null;
  }

  /// Revokes publication and starts both subscription cancellations before
  /// awaiting storage work, so a hidden dashboard detaches both observers.
  @override
  Future<void> close() async {
    _closing = true;
    _scope++;
    _token++;
    _pending = null;
    navigation.removeListener(_changed);
    navigation.dispose();
    await Future.wait([
      if (_inputs case final inputs?) inputs.cancel(),
      if (_rows case final rows?) rows.cancel(),
    ]);
    await _worker;
    await super.close();
  }
}
