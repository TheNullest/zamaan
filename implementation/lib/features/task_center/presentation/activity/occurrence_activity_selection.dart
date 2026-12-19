import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:zamaan/core/error/exceptions/local_exception.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

import '../../domain/entities/schedule/schedule_definition.dart';
import '../../domain/entities/schedule/schedule_edit.dart';
import '../../domain/entities/work_target.dart';
import '../../domain/repositories/occurrence_activity_authority.dart';
import '../../domain/repositories/schedule_repository.dart';

/// One explicitly selected committed slot and its durable observed edit token.
/// A profile transition permanently revokes this route, including away/back.
/// The transaction authority revalidates the token with every new write.
final class OccurrenceActivitySelection extends ChangeNotifier {
  /// Captures the exact [observed] series/slot/exception token and the display
  /// [label] seen by the user. The parent route owns disposal after its children.
  OccurrenceActivitySelection({
    required this.repository,
    required this.authority,
    required this.identity,
    required this.observed,
    required this.label,
    this.historyOnly = false,
  }) {
    _profiles = identity.userChanges.listen(
      (user) {
        if (user?.id != schedule.ownerId) {
          _revoke();
        }
      },
      onError: (Object _) => _revoke(),
      onDone: _revoke,
    );
    if (identity.userId != schedule.ownerId) {
      _revoke();
    }
  }

  /// Read contract for rechecking the captured slot before new activity.
  final ScheduleRepository repository;

  /// Atomic command authority sharing the application persistence connection.
  final OccurrenceActivityAuthority authority;

  /// Exact saved-reference navigation allows reconciliation and corrections
  /// without authorizing any new activity, even for an otherwise active row.
  final bool historyOnly;

  /// Live profile authority, never a separate stored identity.
  final CurrentUserProvider identity;

  /// Observed current series token, slot placement and durable override version.
  final OccurrenceEditState observed;

  /// Localized placement description captured at explicit selection.
  final String label;

  /// Observed series and exact work target.
  ScheduleDefinition get schedule => observed.schedule;

  /// Selected stable occurrence identity and placement, not an activity date.
  ScheduleOccurrence get occurrence => observed.occurrence;

  /// Subscription owned by this selection, not the application.
  late final StreamSubscription<Object?> _profiles;

  /// Permanent profile revocation flag.
  bool _revoked = false;

  /// Whether the selection's owning route has been disposed.
  bool _disposed = false;

  /// Last explicit stale-selection or eligibility failure.
  String? error;

  /// Exact work owner of this selected slot.
  WorkTarget get target => schedule.target;

  /// True only while this route remains authorized for its original profile.
  bool get current =>
      !_disposed && !_revoked && identity.userId == schedule.ownerId;

  /// Cancelled/stale slots cannot receive new activity. History remains readable
  /// for the owning profile and repository-validated corrections stay available.
  bool get allowNew =>
      current &&
      !historyOnly &&
      !schedule.lifecycleRetired &&
      error == null &&
      occurrence.original != null &&
      occurrence.state != ScheduledOccurrenceState.cancelled &&
      (observed.exception == null || observed.exception!.destination != null);

  /// Revokes the route without replacing it with a different profile's data.
  void _revoke() {
    if (_disposed || _revoked) {
      return;
    }
    _revoked = true;
    notifyListeners();
  }

  /// Marks a stale selection without changing its historical association.
  void _stale() {
    if (!current) {
      return;
    }
    error = 'Occurrence changed or is unavailable. Select it again.';
    notifyListeners();
  }

  /// Provides early feedback before a command. This is not write authority:
  /// [commit] performs the same comparison again in the write transaction.
  Future<bool> confirm() async {
    if (!allowNew) {
      return false;
    }
    try {
      final result = await repository.occurrenceForEdit(
        schedule,
        occurrence.id,
      );
      if (!current) {
        return false;
      }
      if (result.fold<bool>(
        (_) => false,
        (actual) =>
            !actual.schedule.lifecycleRetired &&
            matchesOccurrenceActivity(observed, actual),
      )) {
        return true;
      }
    } on Object {
      if (!current) {
        return false;
      }
    }
    _stale();
    return false;
  }

  /// Runs one persistence command with the original captured token. Existing
  /// corrections/resumes intentionally do not use this new-activity gate.
  EResultFuture<T> commit<T>(EResultFuture<T> Function() command) async {
    if (!allowNew) {
      return Left(
        LocalException(
          message: 'Occurrence unavailable. Select it again.',
          stackTrace: StackTrace.current,
        ),
      );
    }
    final result = await authority.commit(
      observed,
      command,
      current: () => current,
    );
    // A competing edit may have won after the UI preflight. Expose a stale
    // context rather than silently updating the selected token for a retry.
    if (current && result.isLeft()) {
      await confirm();
    }
    return result;
  }

  /// Cancels profile observation before releasing the route-owned notifier.
  @override
  void dispose() {
    _disposed = true;
    unawaited(_profiles.cancel());
    super.dispose();
  }
}
