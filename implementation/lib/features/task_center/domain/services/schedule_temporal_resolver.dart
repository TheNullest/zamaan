import '../entities/schedule/recurrence_rule.dart';
import '../entities/schedule/schedule_definition.dart';
import 'schedule_timezone.dart';

/// Projects an already generated nominal slot without selecting revisions,
/// applying exceptions, assigning occurrence IDs or writing records.
final class ScheduleTemporalResolver {
  /// Injects offline [timezones] and one [deviceTimezoneId] captured outside
  /// the domain for the entire batch. Null is allowed until a device-mode
  /// slot is projected. Neither dependency is consulted for floating dates.
  const ScheduleTemporalResolver({
    required this.timezones,
    required this.deviceTimezoneId,
  });

  /// Source of offset periods, independent of Flutter and platform APIs.
  final ScheduleTimezoneDatabase timezones;

  /// Exact named device timezone snapshot; never a live lookup or offset.
  final String? deviceTimezoneId;

  /// Resolves [slot] using its effective [rule]. The caller supplies a slot
  /// already admitted by recurrence. Sub-day ranges retain their anchor's
  /// nominal wall duration; endpoints resolve independently. Only the placement
  /// is returned, preserving the original slot, key and existing opaque ID.
  ///
  /// Throws [ArgumentError] for incompatible inputs, unsupported calendar
  /// coordinates or a nonpositive resolved range; [ScheduleTimezoneException]
  /// for missing/unknown zone identities or unavailable offset data.
  SchedulePlacement resolve(OriginalScheduleSlot slot, RecurrenceRule rule) {
    final time = rule.time;
    final startMinute = slot.minuteOfDay;
    if (slot.calendar != rule.calendar ||
        time.shape == ScheduleShape.legacy ||
        (startMinute == null) != (time.shape == ScheduleShape.date)) {
      throw ArgumentError('The slot and rule have incompatible coordinates.');
    }

    // Both calendars share day zero (Gregorian 1970-01-01). Convert only
    // the placement date; CLAMP must never rewrite the slot's original day.
    final day = slot.date.dayNumber(
      slot.calendar,
      clamp: rule.invalidDatePolicy == InvalidDatePolicy.clamp,
    );
    if (startMinute == null) return SchedulePlacement.date(day);

    final nominalEnd = rule.nominalRangeEnd(startMinute);
    // Translate the nominal endpoint before asking the zone to resolve either
    // wall coordinate. A DST shift at the start must not move this end again.
    final endDay = day + (nominalEnd?.dayOffset ?? 0);
    if (nominalEnd != null && endDay > slot.calendar.lastDayNumber) {
      throw ArgumentError('Range end is outside the supported calendar.');
    }

    final zoneId = switch (time.zoneMode!) {
      ScheduleZoneMode.fixed => time.timezoneId,
      ScheduleZoneMode.device => deviceTimezoneId,
    };
    if (zoneId == null) {
      throw const ScheduleTimezoneException(
        null,
        'No device zone was captured.',
      );
    }
    final start = resolveWallMinute(day, startMinute, zoneId);
    DateTime? endInstant;
    if (nominalEnd != null) {
      final end = resolveWallMinute(endDay, nominalEnd.minute, zoneId);
      if (end.utcMillis <= start.utcMillis) {
        throw ArgumentError('Resolved range end must follow its start.');
      }
      endInstant = DateTime.fromMillisecondsSinceEpoch(
        end.utcMillis,
        isUtc: true,
      );
    }
    return SchedulePlacement.timed(
      civilDay: start.civilDay,
      startsAt: DateTime.fromMillisecondsSinceEpoch(
        start.utcMillis,
        isUtc: true,
      ),
      resolvedTimezone: zoneId,
      endsAt: endInstant,
    );
  }

  /// Resolves an explicit [minute] on civil [day] in the named [zoneId]. The
  /// result includes the UTC instant and the possibly shifted civil day.
  /// Invalid coordinates or unavailable zone coverage fail explicitly.
  ({int utcMillis, int civilDay}) resolveWallMinute(
    int day,
    int minute,
    String zoneId,
  ) {
    const calendar = ScheduleCalendar.gregorian;
    if (day < calendar.firstDayNumber || day > calendar.lastDayNumber) {
      throw ArgumentError.value(
        day,
        'day',
        'Outside the supported civil range.',
      );
    }
    if (minute < 0 || minute >= Duration.minutesPerDay) {
      throw ArgumentError.value(minute, 'minute', 'Expected a civil minute.');
    }
    if (!isNamedScheduleZone(zoneId)) {
      throw ScheduleTimezoneException(zoneId, 'Expected a named timezone.');
    }
    final zone = timezones.lookup(zoneId);
    if (zone == null) {
      throw ScheduleTimezoneException(
        zoneId,
        'Unknown or unsupported timezone.',
      );
    }
    return _resolveWall(day, minute, zoneId, zone);
  }

  /// Maps the requested civil [day] and wall [minute] to an instant and the
  /// effective local day, using only the supplied [zone]'s offset periods.
  static ({int utcMillis, int civilDay}) _resolveWall(
    int day,
    int minute,
    String zoneId,
    ScheduleTimezoneRules zone,
  ) {
    const dayMillis = Duration.millisecondsPerDay;
    // This scalar encodes a wall coordinate, not a UTC interpretation of it.
    final wall = day * dayMillis + minute * Duration.millisecondsPerMinute;
    var cursor = wall - zone.maxOffsetMillis;
    final latest = wall - zone.minOffsetMillis;
    var period = zone.periodAt(cursor);
    ({int utcMillis, int offsetMillis})? shifted;

    // All candidate instants are between wall minus the largest and smallest
    // offsets. Traverse only the periods in that interval, in UTC order.
    while (true) {
      final boundary = period.untilMillis;
      final candidate = wall - period.offsetMillis;
      if (candidate >= cursor && (boundary == null || candidate < boundary)) {
        // The first valid instant also wins an overlap. No second slot is made.
        return (utcMillis: candidate, civilDay: day);
      }
      if (boundary == null || boundary > latest) break;

      final next = zone.periodAt(boundary);
      final gapStart = boundary + period.offsetMillis;
      final gapEnd = boundary + next.offsetMillis;
      if (wall >= gapStart && wall < gapEnd) {
        // A forward transition omits [gapStart, gapEnd). Adding its entire
        // width then subtracting the new offset is equivalent to subtracting
        // the old offset. This preserves the requested position in the gap.
        shifted ??= (utcMillis: candidate, offsetMillis: next.offsetMillis);
      }
      cursor = boundary;
      period = next;
    }

    // Prefer a real match over a gap adjustment. Verify that a second offset
    // change has not already invalidated the shifted wall coordinate.
    if (shifted != null &&
        zone.periodAt(shifted.utcMillis).offsetMillis == shifted.offsetMillis) {
      final effectiveWall = shifted.utcMillis + shifted.offsetMillis;
      // Euclidean remainder keeps the correct day before the Unix epoch.
      final effectiveDay =
          (effectiveWall - effectiveWall % dayMillis) ~/ dayMillis;
      return (utcMillis: shifted.utcMillis, civilDay: effectiveDay);
    }
    throw ScheduleTimezoneException(
      zoneId,
      'No supported wall-time placement.',
    );
  }
}
