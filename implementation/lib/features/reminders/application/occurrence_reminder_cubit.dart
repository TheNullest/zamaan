import 'package:bloc/bloc.dart';

import '../../task_center/domain/entities/schedule/schedule_edit.dart';
import '../domain/reminder_intent.dart';
import 'reminder_contracts.dart';

/// Result for one pinned occurrence revision. A commit can succeed while the
/// subsequent read fails, leaving `intent` unavailable until reload.
typedef OccurrenceReminderState = ({
  OccurrenceReminderIntent? intent,
  bool saving,
  bool saved,
  bool failed,
});

/// Owns the occurrence editor's durable commands. The parent route revokes
/// this child on a profile change or committed move.
final class OccurrenceReminderCubit extends Cubit<OccurrenceReminderState> {
  /// Pins the [observed] token and uses [repository] to compare and commit.
  OccurrenceReminderCubit(this.repository, this.observed)
    : super((intent: null, saving: false, saved: false, failed: false));

  /// Compares the exact observed occurrence, profile and saved mode in SQLite.
  final ReminderManagement repository;

  /// Pinned effective placement and comparison token.
  final OccurrenceEditState observed;

  /// Suppresses late replies from a superseded read.
  int _read = 0;

  /// Obtains inherited and explicit intent from the same authoritative read.
  Future<void> load() async {
    if (isClosed || state.saving) return;
    final token = ++_read;
    emit((intent: null, saving: false, saved: false, failed: false));
    final result = await repository.occurrenceIntent(observed);
    if (isClosed || token != _read) return;
    result.fold(
      (_) => emit((intent: null, saving: false, saved: false, failed: true)),
      (intent) =>
          emit((intent: intent, saving: false, saved: false, failed: false)),
    );
  }

  /// Saves only reminder intent and acknowledges it after SQLite commits.
  /// If the subsequent read fails, acknowledge the commit but withhold
  /// configuration and editing until a fresh authoritative read succeeds.
  Future<void> save(ReminderOverride value) async {
    final intent = state.intent;
    if (isClosed || state.saving || intent == null) return;
    emit((intent: intent, saving: true, saved: false, failed: false));
    final result = await repository.replaceOverride(
      observed,
      value,
      expected: intent.override,
    );
    if (isClosed) return;
    if (result.isLeft()) {
      emit((intent: intent, saving: false, saved: false, failed: true));
      return;
    }
    final refreshed = await repository.occurrenceIntent(observed);
    if (isClosed) return;
    refreshed.fold(
      (_) => emit((intent: null, saving: false, saved: true, failed: true)),
      (intent) =>
          emit((intent: intent, saving: false, saved: true, failed: false)),
    );
  }
}
