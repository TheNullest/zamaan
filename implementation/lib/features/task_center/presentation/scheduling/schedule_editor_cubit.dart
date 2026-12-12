import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zamaan/core/utils/uuid.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

import '../../../reminders/application/reminder_contracts.dart';
import '../../../reminders/domain/reminder_intent.dart';
import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/entities/schedule/schedule_definition.dart';
import '../../domain/entities/work_target.dart';
import '../../domain/repositories/schedule_repository.dart';

/// Route state contains the observed settings and command result. Raw drafts
/// remain in the form and can survive a persistence failure.
typedef ScheduleSaveState = ({
  bool saving,
  bool saved,
  String? error,
  List<ReminderDefinition>? defaults,
  bool loadFailed,
  bool reminderSaveFailed,
  bool revoked,
});

/// Executes one atomic schedule creation or whole-definition revision.
final class ScheduleEditorCubit extends Cubit<ScheduleSaveState> {
  /// Pins the [target], observed [original] revision and active profile.
  /// [reminders] is supplied with [identity] in the composed application.
  /// [expectedOwner] optionally pins the caller's authority before the push.
  /// [clock] supplies the scheduling workflow's edit-time context.
  ScheduleEditorCubit({
    required this._repository,
    required this.target,
    this.original,
    required this._clock,
    ReminderManagement? reminders,
    CurrentUserProvider? identity,
    String? expectedOwner,
  }) : _reminders = reminders,
       _identity = identity,
       _owner = expectedOwner ?? identity?.userId,
       _id = original?.id ?? uuidGenerator,
       super((
         saving: false,
         saved: false,
         error: null,
         defaults: original == null || reminders == null ? const [] : null,
         loadFailed: false,
         reminderSaveFailed: false,
         revoked: false,
       )) {
    assert((reminders == null) == (identity == null));
    if (original != null && original!.target != target) {
      throw ArgumentError('The schedule must belong to this editor target.');
    }
    if (identity != null) {
      if (_owner!.isEmpty ||
          _owner != identity.userId ||
          (original != null && _owner != original!.ownerId)) {
        _revoke();
      }
      _profile = identity.userChanges.listen(
        (user) {
          if (user?.id != _owner) _revoke();
        },
        onError: (Object _) => _revoke(),
        onDone: _revoke,
      );
    }
    if (state.defaults == null) unawaited(loadReminders());
  }

  /// Repository providing the original schedule-only workflow for standalone hosts.
  final ScheduleRepository _repository;

  /// Supplies civil edit coordinates in the same context as persistence.
  final DateTime Function() _clock;

  /// Composes portable defaults and the scheduling transaction in the app.
  final ReminderManagement? _reminders;

  /// Live profile selection used to check command and response authority.
  final CurrentUserProvider? _identity;

  /// Opening owner for the lifetime of the route.
  final String? _owner;

  /// A profile transition irreversibly invalidates this editor.
  StreamSubscription<Object?>? _profile;

  /// Guards load results against a newer retry or a revoked route.
  int _loadGeneration = 0;

  /// Stable creation ID retained when retrying the same draft.
  final String _id;

  /// Exactly one saved task or subtask.
  final WorkTarget target;

  /// Revision captured when editing starts, never silently rebased.
  final ScheduleDefinition? original;

  /// Checks live authority as well as revocation history.
  bool get _owned => !state.revoked && _identity?.userId == _owner;

  /// Clears former-profile settings and invalidates pending responses.
  void _revoke() {
    if (isClosed || state.revoked) return;
    _loadGeneration++;
    emit((
      saving: false,
      saved: false,
      error: null,
      defaults: null,
      loadFailed: false,
      reminderSaveFailed: false,
      revoked: true,
    ));
  }

  /// Reads the exact revision's defaults. Saving is disabled until this
  /// observation succeeds, so a failed read cannot clear existing settings.
  Future<void> loadReminders() async {
    final repository = _reminders;
    final schedule = original;
    if (repository == null || schedule == null || !_owned || isClosed) return;
    final generation = ++_loadGeneration;
    _update(defaults: null);
    final result = await repository.defaults(schedule);
    if (isClosed || !_owned || generation != _loadGeneration) return;
    result.fold(
      (_) => _update(defaults: null, loadFailed: true),
      (defaults) => _update(defaults: defaults),
    );
  }

  /// Emits one non-revoked view of the current route command.
  void _update({
    required List<ReminderDefinition>? defaults,
    bool saving = false,
    bool saved = false,
    String? error,
    bool loadFailed = false,
    bool reminderSaveFailed = false,
  }) => emit((
    saving: saving,
    saved: saved,
    error: error,
    defaults: defaults,
    loadFailed: loadFailed,
    reminderSaveFailed: reminderSaveFailed,
    revoked: false,
  ));

  /// Saves the validated [rule] with changed [definitions], retaining the
  /// original observed values for compare-and-swap and for retries.
  Future<void> save(
    RecurrenceRule rule, {
    List<ReminderDefinition>? definitions,
  }) async {
    final expected = state.defaults;
    if (isClosed ||
        !_owned ||
        state.saving ||
        state.saved ||
        expected == null) {
      return;
    }
    final repository = _reminders;
    if (repository == null && rule == original?.rule) {
      _update(defaults: expected, saved: true);
      return;
    }
    _update(defaults: expected, saving: true);
    try {
      final current = original;
      final now = _clock();
      final today = CivilDate(
        now.year,
        now.month,
        now.day,
      ).dayNumber(ScheduleCalendar.gregorian);
      final result = repository != null
          ? await repository.saveSchedule(
              owner: _owner!,
              id: _id,
              target: target,
              original: current,
              rule: rule,
              civilToday: today,
              definitions: listEquals(expected, definitions)
                  ? null
                  : definitions,
              expected: expected,
            )
          : current == null
          ? await _repository.create(id: _id, target: target, rule: rule)
          : await _repository.revise(current, rule, civilToday: today);
      // A route may be disposed or revoked while storage finishes.
      if (isClosed || !_owned) return;
      result.fold(
        (failure) => _update(
          defaults: expected,
          error: repository == null ? failure.message : null,
          reminderSaveFailed: repository != null,
        ),
        (_) => _update(defaults: expected, saved: true),
      );
    } catch (_) {
      if (!isClosed && _owned) {
        _update(
          defaults: expected,
          error: repository == null
              ? 'Could not save this schedule. Try again.'
              : null,
          reminderSaveFailed: repository != null,
        );
      }
    }
  }

  /// Stops selection events when the owning navigation route is disposed.
  @override
  Future<void> close() async {
    _loadGeneration++;
    await _profile?.cancel();
    return super.close();
  }
}
