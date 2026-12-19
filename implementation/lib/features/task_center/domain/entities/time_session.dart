// Pure timer/history values with original segments, append-only corrections and overlap
// results. Open segments have no saved duration.
//
import 'time_organization_attribution.dart';

import 'package:equatable/equatable.dart';

import 'work_target.dart';

/// Persisted timer lifecycle; transitions are transactional repository operations.
enum TimerSessionState {
  /// Timer has an open segment and occupies the sole active slot.
  running,

  /// Timer has no open segment and can resume explicitly.
  paused,

  /// Completed session; history may receive corrections.
  stopped,
}

/// Associated timer session with stable identity, target and lifecycle state. Standalone
/// manual records use history read models instead.
final class TimeSession extends Equatable {
  /// Creates TimeSession from its explicit dependencies and values.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  /// [state]: Current state/payload; reading it does not execute a transition.
  /// [createdAt]: Creation instant preserved across edits.
  /// [occurrenceId]: Optional occurrence identity validated against the same owner/target.
  const TimeSession({
    required this.id,
    required this.target,
    required this.state,
    required this.createdAt,
    this.occurrenceId,
  });

  /// Stable identity retained across edits and rehydration.
  final String id;

  /// Associated task/subtask; where nullable, null denotes a standalone manual record.
  final WorkTarget target;

  /// Current state/payload; reading it does not execute a transition.
  final TimerSessionState state;

  /// Creation instant preserved across edits.
  final DateTime createdAt;

  /// Optional occurrence identity validated against the same owner/target.
  final String? occurrenceId;

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [id, target, state, createdAt, occurrenceId];
}

/// Original interval belonging to a session. A null end represents an open segment;
/// corrections are stored separately.
final class TimeSegment extends Equatable {
  /// Creates TimeSegment from its explicit dependencies and values.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [sessionId]: Stable time-session identity grouping pause/resume segments.
  /// [startsAt]: Start instant, distinct from a nominal calendar date.
  /// [endsAt]: End instant; null on an open segment means no saved elapsed interval yet.
  const TimeSegment({
    required this.id,
    required this.sessionId,
    required this.startsAt,
    this.endsAt,
  });

  /// [id]: Stable identity retained across edits and rehydration.
  /// [sessionId]: Stable time-session identity grouping pause/resume segments.
  final String id, sessionId;

  /// Start instant, distinct from a nominal calendar date.
  final DateTime startsAt;

  /// End instant; null on an open segment means no saved elapsed interval yet.
  final DateTime? endsAt;

  /// Difference between this original segment's end/start, or null while open.
  /// Effective corrections and aggregate totals are separate repository queries.
  Duration? get recordedDuration => endsAt?.difference(startsAt);

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [id, sessionId, startsAt, endsAt];
}

/// Identifies the provenance of a clock observation without asserting elapsed work.
enum TimerClockEventKind {
  /// The original UTC start was reconstructed after losing its process anchor.
  reconstructed,

  /// A sampled wall/monotonic discrepancy or impossible boundary was observed.
  anomaly,
}

/// Explicit disposition of one observed anomaly. An absent value is unresolved.
enum TimerClockResolution {
  /// The original process anchor was revalidated; the interval stays open.
  revalidated,

  /// The user stopped the interval at its original start without uncertain credit.
  discarded,

  /// The user confirmed the end of the original interval and supplied a reason.
  confirmed,
}

/// Immutable observation and optional committed resolution of one exact segment.
/// Clock readings are evidence, not independently verified historical instants.
final class TimerClockEvent extends Equatable {
  /// Captures an observation identity and, on history reads, its resolution.
  const TimerClockEvent({
    required this.id,
    required this.segmentId,
    required this.kind,
    required this.observedAt,
    this.expectedAt,
    this.resolution,
    this.resolvedAt,
    this.creditedEnd,
    this.reason,
  });

  /// Stable event identity, reused for an idempotent write retry.
  final String id;

  /// Original timer segment to which the evidence belongs.
  final String segmentId;

  /// Whether this is restart provenance or an anomaly requiring a decision.
  final TimerClockEventKind kind;

  /// Wall clock reading when the evidence was observed.
  final DateTime observedAt;

  /// Expected wall reading from the original monotonic anchor, if available.
  final DateTime? expectedAt;

  /// Explicit resolution, or null while an anomaly remains pending.
  final TimerClockResolution? resolution;

  /// Observed wall reading when the resolution committed, not a duration.
  final DateTime? resolvedAt;

  /// Confirmed original close boundary for a terminal recovery action.
  final DateTime? creditedEnd;

  /// User explanation for a confirmed interval, retained independently of corrections.
  final String? reason;

  /// Fields participating in identity-independent value comparison.
  @override
  List<Object?> get props => [
    id,
    segmentId,
    kind,
    observedAt,
    expectedAt,
    resolution,
    resolvedAt,
    creditedEnd,
    reason,
  ];
}

/// Captures a wall sample and original-anchor expectation at a transition decision.
final class TimerClockSample {
  /// [consistent] is false when the original monotonic sample is invalid or diverges.
  const TimerClockSample({
    required this.segmentId,
    required this.observedAt,
    required this.expectedAt,
    required this.consistent,
    this.anomalyId,
  });

  /// The exact open segment whose process anchor supplies the sample.
  final String segmentId;

  /// UTC boundary to use for a checked transition if consistent.
  final DateTime observedAt;

  /// Expected UTC instant derived from the process-local monotonic anchor.
  final DateTime expectedAt;

  /// Whether the original anchor and the current readings agree.
  final bool consistent;

  /// Stable identity of a newly detected anomaly, retained across rejected writes.
  final String? anomalyId;
}

/// Samples the existing process anchor synchronously at the repository decision.
/// Callers must reject obsolete profile/segment authority rather than reanchor.
typedef TimerClockGuard = TimerClockSample Function();

/// Persisted state needed to render/recover one running or paused timer.
///
/// Closed elapsed time is derived from effective segments. The open segment is
/// exposed separately so presentation can advance its display monotonically
/// without writing a second authoritative elapsed counter.
final class TimerSnapshot extends Equatable {
  /// Creates a repository snapshot; [runningSince]/[openSegmentId] are present
  /// exactly when [session] is running. [recorded] excludes that open segment.
  const TimerSnapshot({
    required this.session,
    required this.label,
    required this.recorded,
    this.runningSince,
    this.openSegmentId,
    this.clockReviewId,
    this.reconstructed = false,
  });

  /// Stable persisted session and association/lifecycle metadata.
  final TimeSession session;

  /// Current owner-scoped task/subtask label for presentation.
  final String label;

  /// Sum of saved intervals in this session, excluding time spent paused.
  final Duration recorded;

  /// Persisted UTC boundary of the open segment, or null while paused.
  final DateTime? runningSince;

  /// Identifies a specific resume interval, allowing a display anchor to reset
  /// only when a new segment starts rather than on unrelated query updates.
  final String? openSegmentId;

  /// Exact unresolved incident, if the running segment is durably blocked.
  final String? clockReviewId;

  /// True if the current open interval has lost its original process anchor.
  final bool reconstructed;

  /// Fields participating in persisted timer snapshot equality.
  @override
  List<Object?> get props => [
    session,
    label,
    recorded,
    runningSince,
    openSegmentId,
    clockReviewId,
    reconstructed,
  ];
}

/// Committed manual/correction outcome and other intersecting segment identities. Overlaps
/// are warnings, not rejected or removed.
final class ManualTimeResult {
  /// Creates ManualTimeResult from its explicit dependencies and values.
  ///
  /// [sessionId]: Stable time-session identity grouping pause/resume segments.
  ManualTimeResult(this.sessionId, List<String> overlaps)
    : overlappingSegmentIds = List.unmodifiable(overlaps);

  /// Stable time-session identity grouping pause/resume segments.
  final String sessionId;

  /// Intersecting effective intervals retained as overlap warnings.
  final List<String> overlappingSegmentIds;
}

/// Whether a completed/observed interval originated from a timer or explicit manual entry.
enum TimeRecordSource {
  /// Recorded through timer lifecycle transitions.
  timer,

  /// Explicitly entered completed interval.
  manual,
}

/// Immutable audit revision replacing only the effective interval; retains the reason and
/// recording instant.
final class TimeCorrection extends Equatable {
  /// Creates TimeCorrection from its explicit dependencies and values.
  ///
  /// [revision]: Persisted revision number used for history and stale-edit checks.
  /// [startsAt]: Start instant, distinct from a nominal calendar date.
  /// [endsAt]: End instant; null on an open segment means no saved elapsed interval yet.
  /// [reason]: User explanation retained with the correction audit.
  /// [createdAt]: Creation instant preserved across edits.
  const TimeCorrection({
    required this.revision,
    required this.startsAt,
    required this.endsAt,
    required this.reason,
    required this.createdAt,
  });

  /// Persisted revision number used for history and stale-edit checks.
  final int revision;

  /// [startsAt]: Start instant, distinct from a nominal calendar date.
  /// [endsAt]: End instant; null on an open segment means no saved elapsed interval yet.
  /// [createdAt]: Creation instant preserved across edits.
  final DateTime startsAt, endsAt, createdAt;

  /// User explanation retained with the correction audit.
  final String reason;

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [revision, startsAt, endsAt, reason, createdAt];
}

/// Owner-scoped read model retaining the original segment and ordered corrections. The final
/// correction supplies effective times without erasing history.
final class TimeHistoryEntry extends Equatable {
  /// Creates TimeHistoryEntry from its explicit dependencies and values.
  ///
  /// [original]: Original persisted segment; append-only corrections never replace it.
  /// [source]: Whether time originated from timer transitions or completed manual input.
  /// [state]: Current state/payload; reading it does not execute a transition.
  /// [targetLabel]: Display label read from the owner-scoped target query.
  /// [target]: Associated task/subtask; where nullable, null denotes a standalone manual
  /// record.
  /// [occurrenceId]: Optional occurrence identity validated against the same owner/target.
  /// [corrections]: Ordered immutable audit revisions; the last supplies the effective
  /// interval.
  TimeHistoryEntry({
    required this.original,
    required this.source,
    required this.state,
    required this.targetLabel,
    this.target,
    this.occurrenceId,
    List<TimeCorrection> corrections = const [],
    List<TimerClockEvent> clockEvents = const [],
    List<TimeOrganizationAttribution> organizationHistory = const [],
  }) : organizationHistory = List.unmodifiable(organizationHistory),
       corrections = List.unmodifiable(corrections),
       clockEvents = List.unmodifiable(clockEvents);

  /// Original persisted segment; append-only corrections never replace it.
  final TimeSegment original;

  /// Whether time originated from timer transitions or completed manual input.
  final TimeRecordSource source;

  /// Current state/payload; reading it does not execute a transition.
  final TimerSessionState state;

  /// Associated task/subtask; where nullable, null denotes a standalone manual record.
  final WorkTarget? target;

  /// Display label read from the owner-scoped target query.
  final String targetLabel;

  /// Optional occurrence identity validated against the same owner/target.
  final String? occurrenceId;

  /// Ordered immutable audit revisions; the last supplies the effective interval.
  final List<TimeCorrection> corrections;

  /// Retained clock observations and explicit resolutions of the original interval.
  final List<TimerClockEvent> clockEvents;

  /// Immutable organization snapshots in revision order. A missing revision
  /// zero means that the original membership is unknown.
  final List<TimeOrganizationAttribution> organizationHistory;

  /// Latest explicitly recorded organization for this interval, if known.
  TimeOrganizationAttribution? get organization =>
      organizationHistory.lastOrNull;

  /// Latest corrected start, or the original segment start when no correction exists.
  DateTime get startsAt =>
      corrections.lastOrNull?.startsAt ?? original.startsAt;

  /// Latest corrected end, or the original nullable end for an uncorrected segment.
  DateTime? get endsAt => corrections.lastOrNull?.endsAt ?? original.endsAt;

  /// Latest correction revision, or zero when only the original segment exists.
  int get revision => corrections.lastOrNull?.revision ?? 0;

  /// Difference between effective end/start, or null while the segment is open.
  Duration? get duration => endsAt?.difference(startsAt);

  /// Whether the session is stopped and its effective interval has an end.
  bool get canCorrect => state == TimerSessionState.stopped && endsAt != null;

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [
    original,
    source,
    state,
    target,
    targetLabel,
    occurrenceId,
    corrections,
    clockEvents,
    organizationHistory,
  ];
}
