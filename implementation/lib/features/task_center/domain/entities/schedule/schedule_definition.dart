import 'package:equatable/equatable.dart';

import '../work_target.dart';
import 'recurrence_rule.dart';

/// Immutable rule snapshot for one stable, owned work target.
final class ScheduleDefinition extends Equatable {
  /// Pairs stable [id], [ownerId] and [target] with the numbered [revision]
  /// and its [rule]. A revision token is not an effective timeline.
  const ScheduleDefinition({
    required this.id,
    required this.ownerId,
    required this.target,
    required this.rule,
    required this.revision,
    this.lifecycleRetired = false,
  });

  /// Stable schedule identity.
  final String id;

  /// Local profile owning the target and all schedule records.
  final String ownerId;

  /// Exactly one saved task or subtask.
  final WorkTarget target;

  /// Immutable intent for this revision.
  final RecurrenceRule rule;

  /// Revision token, beginning at one.
  final int revision;

  /// Whether this series is read-only after an explicit task lifecycle action.
  /// This is target-list metadata and does not change the immutable revision.
  final bool lifecycleRetired;

  /// Snapshot identity and persisted intent.
  @override
  List<Object?> get props => [id, ownerId, target, rule, revision];
}

/// Effective interval in an original slot sequence. A replacement can start a
/// new origin without interpreting the previous sequence in its new calendar.
final class ScheduleSegment {
  /// Describes [definition] at [originRevision], with inclusive [lowerSlot]
  /// and exclusive [upperSlot] coordinates. Null boundaries are unbounded.
  /// [replacesRevision] records the previous effective segment at the cut.
  /// [historical] freezes this prefix; [historicalDeviceZone] records the
  /// explicit IANA projection context if it follows the device.
  const ScheduleSegment({
    required this.definition,
    required this.originRevision,
    this.lowerSlot,
    this.upperSlot,
    this.replacesRevision,
    this.historical = false,
    this.historicalDeviceZone,
  });

  /// Immutable rule and owner/target.
  final ScheduleDefinition definition;

  /// First revision that introduced this original sequence.
  final int originRevision;

  /// Inclusive lower coordinate within the original sequence.
  final String? lowerSlot;

  /// Exclusive upper coordinate within the original sequence.
  final String? upperSlot;

  /// Replaced segment at the cut, if any.
  final int? replacesRevision;

  /// Whether this nominal prefix is no longer editable by a series command.
  final bool historical;

  /// Named device projection context for uncached slots in a frozen prefix.
  /// An explicitly supplied context is not a record of the device's past
  /// setting. Stored placements retain their own authoritative resolved zone.
  final String? historicalDeviceZone;

  /// Tests original-sequence membership, not effective placement.
  bool contains(OriginalScheduleSlot slot) =>
      slot.originRevision == originRevision &&
      slot.calendar == definition.rule.calendar &&
      (lowerSlot == null || slot.coordinate.compareTo(lowerSlot!) >= 0) &&
      (upperSlot == null || slot.coordinate.compareTo(upperSlot!) < 0);
}

/// Original civil coordinates before clamping, zone resolution or a move.
final class OriginalScheduleSlot extends Equatable {
  /// Constructs a structured slot in the given [originRevision] and [calendar].
  /// [date] may be an invalid month day eligible for clamping. [minuteOfDay]
  /// is null for a floating date. Invalid origin or minute throws [ArgumentError].
  OriginalScheduleSlot({
    required this.originRevision,
    required this.calendar,
    required this.date,
    this.minuteOfDay,
  }) {
    if (originRevision < 1 ||
        (minuteOfDay != null && (minuteOfDay! < 0 || minuteOfDay! > 1439))) {
      throw ArgumentError('Invalid original slot.');
    }
    date.dayNumber(calendar, clamp: true);
  }

  /// Stable origin, independent of later placement-only revisions.
  final int originRevision;

  /// Original calendar, not necessarily the display or replacement calendar.
  final ScheduleCalendar calendar;

  /// Original nominal date, which can retain an unclamped month day.
  final CivilDate date;

  /// Original wall minute; null for a floating day.
  final int? minuteOfDay;

  /// Sortable within one origin/calendar, including sub-day recurrence.
  String get coordinate =>
      '${date.coordinate}/${minuteOfDay?.toString().padLeft(4, '0') ?? 'date'}';

  /// Versioned lookup identity. Never derived from the UTC or moved placement.
  String get key => 'v1:$originRevision:${calendar.name}:$coordinate';

  /// All coordinates used for stable slot identity.
  @override
  List<Object?> get props => [originRevision, calendar, date, minuteOfDay];
}

/// Persisted execution state. An override is not an execution transition.
enum ScheduledOccurrenceState {
  /// Eligible for explicit completion.
  planned,

  /// Explicitly completed; its placement and revision remain historical.
  completed,

  /// Preserved legacy cancellation, not a manual skip or a missed state.
  cancelled,
}

/// Placement of an occurrence, separate from the rule and original identity.
final class SchedulePlacement extends Equatable {
  /// Stores a floating [civilDay] ordinal and no instant or resolved zone.
  const SchedulePlacement.date(int this.civilDay)
    : shape = ScheduleShape.date,
      startsAt = null,
      endsAt = null,
      resolvedTimezone = null;

  /// Stores a timed placement at [startsAt], optionally ending at [endsAt].
  /// The [civilDay] still represents the effective civil date. A nonpositive
  /// resolved range (including DST collapse) or invalid zone throws [ArgumentError].
  SchedulePlacement.timed({
    required int this.civilDay,
    required DateTime startsAt,
    required String this.resolvedTimezone,
    DateTime? endsAt,
  }) : startsAt = _utcMillis(startsAt),
       endsAt = endsAt == null ? null : _utcMillis(endsAt),
       shape = endsAt == null ? ScheduleShape.point : ScheduleShape.range {
    if (!isNamedScheduleZone(resolvedTimezone) ||
        (this.endsAt != null && !this.endsAt!.isAfter(this.startsAt!))) {
      throw ArgumentError('Invalid resolved schedule placement.');
    }
  }

  /// Reads historical UTC timing as stored, without inferring civil placement
  /// or a range rule from a legacy projected end.
  const SchedulePlacement.fromLegacy(
    DateTime this.startsAt,
    this.endsAt,
    String this.resolvedTimezone,
  ) : civilDay = null,
      shape = ScheduleShape.legacy;

  /// Canonicalizes a projection to SQLite's stored UTC millisecond precision
  /// so an exact replay observes the same value it inserted.
  static DateTime _utcMillis(DateTime instant) =>
      DateTime.fromMillisecondsSinceEpoch(
        instant.millisecondsSinceEpoch,
        isUtc: true,
      );

  /// Temporal representation of the effective placement.
  final ScheduleShape shape;

  /// Effective day ordinal; absent only when historical coordinates are unknown.
  final int? civilDay;

  /// Resolved start for timed placements only.
  final DateTime? startsAt;

  /// Resolved end for ranges or legacy projections with a stored end.
  final DateTime? endsAt;

  /// Named zone snapshot, absent for date-only placements.
  final String? resolvedTimezone;

  /// Effective placement facts, independent of slot identity.
  @override
  List<Object?> get props => [
    shape,
    civilDay,
    startsAt,
    endsAt,
    resolvedTimezone,
  ];
}

/// An opaque persistent identity with original coordinates and projected placement.
final class ScheduleOccurrence extends Equatable {
  /// Constructs a known slot with stable [id]. [scheduleRevision] identifies
  /// the source rule snapshot, [original] the unchanged slot, and [placement]
  /// the effective placement. [state] is execution state, not an exception.
  ScheduleOccurrence({
    required this.id,
    required this.scheduleId,
    required this.scheduleRevision,
    required OriginalScheduleSlot this.original,
    required this.placement,
    this.moved = false,
    this.protected = false,
    this.state = ScheduledOccurrenceState.planned,
  }) : nominalKey = original.key {
    if (id.isEmpty ||
        scheduleId.isEmpty ||
        scheduleRevision < 1 ||
        placement.shape == ScheduleShape.legacy) {
      throw ArgumentError('Invalid structured occurrence.');
    }
  }

  /// Rehydrates a pre-v4 row byte-for-byte without parsing [nominalKey].
  const ScheduleOccurrence.fromLegacy({
    required this.id,
    required this.scheduleId,
    required this.scheduleRevision,
    required this.nominalKey,
    this.moved = false,
    this.protected = false,
    required this.placement,
    required this.state,
  }) : original = null;

  /// Opaque ID referenced by progress and time records.
  final String id;

  /// Stable owning schedule ID.
  final String scheduleId;

  /// Source snapshot (retained for protected slots).
  final int scheduleRevision;

  /// Versioned slot key, or an untouched opaque pre-v4 key.
  final String nominalKey;

  /// Original sequence coordinates; absent only on pre-v4 records.
  final OriginalScheduleSlot? original;

  /// Effective projection, potentially replaced by a move.
  final SchedulePlacement placement;

  /// Positive persisted move evidence, never inferred from display-zone offsets.
  final bool moved;

  /// Positive protection evidence at read time; not an edit authorization.
  final bool protected;

  /// Independent execution state.
  final ScheduledOccurrenceState state;

  /// Convenience start for existing timed consumers; null on date-only slots.
  DateTime? get startsAt => placement.startsAt;

  /// Derives missed status for a visible, planned structured occurrence.
  /// [now] supplies both the current instant and the application's civil date
  /// (device-local in production). Floating dates have no named zone. A point
  /// becomes missed strictly after its start, a range strictly after its end,
  /// and a date-only slot on the next civil day. Legacy, completed and cancelled
  /// rows are not classified as missed. Callers must exclude explicit skips.
  /// This pure query never changes persisted execution or placement.
  bool isMissedAt(DateTime now) {
    if (state != ScheduledOccurrenceState.planned || original == null) {
      return false;
    }
    if (placement.shape == ScheduleShape.date) {
      final today = CivilDate(
        now.year,
        now.month,
        now.day,
      ).dayNumber(ScheduleCalendar.gregorian);
      return today > placement.civilDay!;
    }
    return now.isAfter(placement.endsAt ?? placement.startsAt!);
  }

  /// Identity, provenance, placement and execution state. Joined exception and
  /// protection evidence describes the read context, not a change to the slot.
  @override
  List<Object?> get props => [
    id,
    scheduleId,
    scheduleRevision,
    nominalKey,
    placement,
    state,
  ];
}

/// Nominal destination of a moved slot, before time-zone projection.
final class ScheduleDestination extends Equatable {
  /// Validates [date] in [calendar], with [time] as the replacement wall intent.
  ScheduleDestination({
    required this.calendar,
    required this.date,
    required this.time,
  }) {
    date.dayNumber(calendar);
    if (time.shape == ScheduleShape.legacy) {
      throw ArgumentError('A move requires a known temporal shape.');
    }
  }

  /// Calendar of the destination, which may differ from the original calendar.
  final ScheduleCalendar calendar;

  /// Actual destination date, not the original slot coordinate.
  final CivilDate date;

  /// Floating day or replacement wall timing and zone intent.
  final ScheduleTime time;

  /// Nominal destination components persisted independently of projection.
  @override
  List<Object?> get props => [calendar, date, time];
}

/// One durable, versioned override per original occurrence.
final class ScheduleException {
  /// Pairs [nominalKey] with [version] and optional move [destination].
  /// A null destination represents manual suppression, not cancellation.
  const ScheduleException({
    required this.nominalKey,
    required this.version,
    this.destination,
  });

  /// Original identity, never the move destination.
  final String nominalKey;

  /// Comparison token, incremented on each committed edit.
  final int version;

  /// Replacement intent, or null for a manual skip.
  final ScheduleDestination? destination;
}
