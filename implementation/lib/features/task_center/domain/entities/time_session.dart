import 'package:equatable/equatable.dart';

import 'work_target.dart';

enum TimerSessionState { running, paused, stopped }

final class TimeSession extends Equatable {
  const TimeSession({
    required this.id,
    required this.target,
    required this.state,
    required this.createdAt,
    this.occurrenceId,
  });
  final String id;
  final WorkTarget target;
  final TimerSessionState state;
  final DateTime createdAt;
  final String? occurrenceId;
  @override
  List<Object?> get props => [id, target, state, createdAt, occurrenceId];
}

final class TimeSegment extends Equatable {
  const TimeSegment({
    required this.id,
    required this.sessionId,
    required this.startsAt,
    this.endsAt,
  });
  final String id, sessionId;
  final DateTime startsAt;
  final DateTime? endsAt;
  Duration? get recordedDuration => endsAt?.difference(startsAt);
  @override
  List<Object?> get props => [id, sessionId, startsAt, endsAt];
}

final class ManualTimeResult {
  ManualTimeResult(this.sessionId, List<String> overlaps)
    : overlappingSegmentIds = List.unmodifiable(overlaps);
  final String sessionId;
  final List<String> overlappingSegmentIds;
}

enum TimeRecordSource { timer, manual }

final class TimeCorrection extends Equatable {
  const TimeCorrection({
    required this.revision,
    required this.startsAt,
    required this.endsAt,
    required this.reason,
    required this.createdAt,
  });
  final int revision;
  final DateTime startsAt, endsAt, createdAt;
  final String reason;
  @override
  List<Object?> get props => [revision, startsAt, endsAt, reason, createdAt];
}

/// A read model retaining the original segment and its append-only revisions.
final class TimeHistoryEntry extends Equatable {
  TimeHistoryEntry({
    required this.original,
    required this.source,
    required this.state,
    required this.targetLabel,
    this.target,
    this.occurrenceId,
    List<TimeCorrection> corrections = const [],
  }) : corrections = List.unmodifiable(corrections);
  final TimeSegment original;
  final TimeRecordSource source;
  final TimerSessionState state;
  final WorkTarget? target;
  final String targetLabel;
  final String? occurrenceId;
  final List<TimeCorrection> corrections;
  DateTime get startsAt =>
      corrections.lastOrNull?.startsAt ?? original.startsAt;
  DateTime? get endsAt => corrections.lastOrNull?.endsAt ?? original.endsAt;
  int get revision => corrections.lastOrNull?.revision ?? 0;
  Duration? get duration => endsAt?.difference(startsAt);
  bool get canCorrect => state == TimerSessionState.stopped && endsAt != null;
  @override
  List<Object?> get props => [
    original,
    source,
    state,
    target,
    targetLabel,
    occurrenceId,
    corrections,
  ];
}
