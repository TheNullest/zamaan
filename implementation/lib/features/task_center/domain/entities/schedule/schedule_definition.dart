// Immutable schedule revisions and stable occurrence identities, distinct from projected
// execution instants.
//
import 'package:equatable/equatable.dart';

import '../work_target.dart';
import 'recurrence_rule.dart';

/// Current or retained schedule revision pairing owner/target with nominal recurrence intent.
final class ScheduleDefinition extends Equatable {
  /// Creates ScheduleDefinition from its explicit dependencies and values.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [ownerId]: Stable local-profile owner used by scoped relationships.
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  /// [rule]: Validated nominal recurrence intent; storage does not expand it.
  /// [revision]: Persisted revision number used for history and stale-edit checks.
  const ScheduleDefinition({
    required this.id,
    required this.ownerId,
    required this.target,
    required this.rule,
    required this.revision,
  });

  /// [id]: Stable identity retained across edits and rehydration.
  /// [ownerId]: Stable local-profile owner used by scoped relationships.
  final String id, ownerId;

  /// Associated task/subtask; where nullable, null denotes a standalone manual record.
  final WorkTarget target;

  /// Validated nominal recurrence intent; storage does not expand it.
  final RecurrenceRule rule;

  /// Persisted revision number used for history and stale-edit checks.
  final int revision;

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [id, ownerId, target, rule, revision];
}

/// Immutable schedule revisions and stable occurrence identities, distinct from
/// projected execution instants.
enum ScheduledOccurrenceState {
  /// Planned variant of ScheduledOccurrenceState.
  planned,

  /// Completed variant of ScheduledOccurrenceState.
  completed,

  /// Cancelled variant of ScheduledOccurrenceState.
  cancelled,
}

/// Stable occurrence identity, rule revision and projected start/zone. Completion history
/// must not be rewritten by later series changes.
final class ScheduleOccurrence extends Equatable {
  /// Constructs ScheduleOccurrence from supplied fields, rejecting the invariant
  /// violations below with ArgumentError before the value is used.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [scheduleId]: Stable schedule identity owning the occurrence.
  /// [scheduleRevision]: Rule revision used for the occurrence projection.
  /// [nominalKey]: Stable nominal identity independent of occurrence projection.
  /// [startsAt]: Start instant, distinct from a nominal calendar date.
  /// [resolvedTimezone]: Zone label used for the stored occurrence projection.
  /// [endsAt]: End instant; null on an open segment means no saved elapsed interval yet.
  /// [state]: Current state/payload; reading it does not execute a transition.
  ScheduleOccurrence({
    required this.id,
    required this.scheduleId,
    required this.scheduleRevision,
    required this.nominalKey,
    required this.startsAt,
    required this.resolvedTimezone,
    this.endsAt,
    this.state = ScheduledOccurrenceState.planned,
  }) {
    if (id.isEmpty ||
        nominalKey.isEmpty ||
        resolvedTimezone.isEmpty ||
        scheduleRevision < 1 ||
        (endsAt != null && endsAt!.isBefore(startsAt))) {
      throw ArgumentError('Invalid occurrence.');
    }
  }

  /// [id]: Stable identity retained across edits and rehydration.
  /// [scheduleId]: Stable schedule identity owning the occurrence.
  /// [nominalKey]: Stable nominal identity independent of occurrence projection.
  /// [resolvedTimezone]: Zone label used for the stored occurrence projection.
  final String id, scheduleId, nominalKey, resolvedTimezone;

  /// Rule revision used for the occurrence projection.
  final int scheduleRevision;

  /// Start instant, distinct from a nominal calendar date.
  final DateTime startsAt;

  /// End instant; null on an open segment means no saved elapsed interval yet.
  final DateTime? endsAt;

  /// Current state/payload; reading it does not execute a transition.
  final ScheduledOccurrenceState state;

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [
    id,
    scheduleId,
    scheduleRevision,
    nominalKey,
    startsAt,
    endsAt,
    resolvedTimezone,
    state,
  ];
}
