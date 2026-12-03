import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zamaan/core/utils/uuid.dart';

import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/entities/schedule/schedule_definition.dart';
import '../../domain/entities/work_target.dart';
import '../../domain/repositories/schedule_repository.dart';

/// Save status only; committed definitions remain owned by the repository.
typedef ScheduleSaveState = ({bool saving, bool saved, String? error});

/// Executes one schedule creation or whole-definition revision for a saved
/// target. The form owns its raw draft and the repository owns saved records.
final class ScheduleEditorCubit extends Cubit<ScheduleSaveState> {
  /// Injects the schedule [repository], exact [target], observed [original]
  /// revision (null for create), and a local [clock] for floating-day edits.
  ScheduleEditorCubit({
    required this._repository,
    required this.target,
    this.original,
    required this._clock,
  }) : _id = original?.id ?? uuidGenerator,
       super((saving: false, saved: false, error: null)) {
    if (original != null && original!.target != target) {
      throw ArgumentError('The schedule must belong to this editor target.');
    }
  }

  /// Repository providing scoped and atomic schedule commands.
  final ScheduleRepository _repository;

  /// Supplies local civil today for comparisons, not timezone projection.
  final DateTime Function() _clock;

  /// Stable creation ID, retained for retries of the same draft.
  final String _id;

  /// Exact saved task or subtask; never derived from its parent's schedule.
  final WorkTarget target;

  /// Revision captured when editing starts, never silently rebased by a stream.
  final ScheduleDefinition? original;

  /// Saves validated [rule], rejects repeated submissions until completion,
  /// and keeps errors separate from the view's unsaved values.
  Future<void> save(RecurrenceRule rule) async {
    if (isClosed || state.saving || state.saved) return;
    if (rule == original?.rule) {
      emit((saving: false, saved: true, error: null));
      return;
    }
    emit((saving: true, saved: false, error: null));
    try {
      final current = original;
      final now = _clock().toLocal();
      final today = CivilDate(
        now.year,
        now.month,
        now.day,
      ).dayNumber(ScheduleCalendar.gregorian);
      final result = current == null
          ? await _repository.create(id: _id, target: target, rule: rule)
          : await _repository.revise(current, rule, civilToday: today);
      // A route may be disposed by external navigation while storage finishes.
      if (isClosed) return;
      result.fold(
        (failure) =>
            emit((saving: false, saved: false, error: failure.message)),
        (_) => emit((saving: false, saved: true, error: null)),
      );
    } catch (_) {
      if (!isClosed) {
        emit((
          saving: false,
          saved: false,
          error: 'Could not save this schedule. Try again.',
        ));
      }
    }
  }
}
