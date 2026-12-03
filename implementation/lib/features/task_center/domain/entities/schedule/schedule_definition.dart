import 'package:equatable/equatable.dart';

import '../work_target.dart';
import 'recurrence_rule.dart';

final class ScheduleDefinition extends Equatable {
  const ScheduleDefinition({
    required this.id,
    required this.ownerId,
    required this.target,
    required this.rule,
    required this.revision,
  });
  final String id, ownerId;
  final WorkTarget target;
  final RecurrenceRule rule;
  final int revision;
  @override
  List<Object?> get props => [id, ownerId, target, rule, revision];
}

enum ScheduledOccurrenceState { planned, completed, cancelled }

final class ScheduleOccurrence extends Equatable {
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
  final String id, scheduleId, nominalKey, resolvedTimezone;
  final int scheduleRevision;
  final DateTime startsAt;
  final DateTime? endsAt;
  final ScheduledOccurrenceState state;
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
