import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/entities/schedule/schedule_definition.dart';
import '../../domain/entities/schedule/schedule_edit.dart';
import 'schedule_draft.dart';

/// Validated destination or field errors, with no recurrence or projection.
typedef DestinationValidation = ({
  ScheduleDestination? destination,
  Map<ScheduleField, String> fields,
  String? message,
});

/// Adapts the existing schedule validator to single-slot wall-clock intent.
/// The route owns this mutable draft; it is not a persisted placement or token.
final class OccurrenceDestinationDraft {
  /// Seeds the once-only validator from an explicit nominal destination.
  OccurrenceDestinationDraft(ScheduleDestination seed)
    : _draft = ScheduleDraft(
        DateTime(
          2000,
        ), // The supplied rule supplies all applicable seed values.
        RecurrenceRule.once(
          calendar: seed.calendar,
          anchor: seed.date,
          time: seed.time,
        ),
      );

  /// Reuses validation without exposing recurrence controls or termination.
  final ScheduleDraft _draft;

  /// Current destination calendar, independent of the calendar display mode.
  ScheduleCalendar get calendar => _draft.calendar;

  /// Changes the interpretation of entered coordinates, not their numbers.
  set calendar(ScheduleCalendar value) => _draft.calendar = value;

  /// Selected destination temporal shape.
  ScheduleShape get shape => _draft.shape;

  /// Retains inactive timing inputs when switching shape.
  set shape(ScheduleShape value) => _draft.shape = value;

  /// Explicit fixed or follow-device wall-clock intent.
  ScheduleZoneMode get zone => _draft.zone;

  /// Retains the fixed-zone name when switching to follow-device.
  set zone(ScheduleZoneMode value) => _draft.zone = value;

  /// Whether a range ends on the following civil day.
  bool get overnight => _draft.overnight;

  /// Changes only the end-day intent.
  set overnight(bool value) => _draft.overnight = value;

  /// Raw applicable and hidden timing input; no recurrence fields are exposed.
  String value(ScheduleField field) {
    if (!fields.contains(field)) {
      throw ArgumentError('Not a destination field.');
    }
    return _draft.text[field]!;
  }

  /// Updates a timing input without parsing or normalizing partial text.
  void update(ScheduleField field, String value) {
    if (!fields.contains(field)) {
      throw ArgumentError('Not a destination field.');
    }
    _draft.text[field] = value;
  }

  /// All text fields owned by a destination editor, including hidden fields.
  static const fields = [
    ScheduleField.date,
    ScheduleField.start,
    ScheduleField.end,
    ScheduleField.zone,
  ];

  /// Uses the existing validation grammar; never produces a recurring rule.
  /// Timezone existence, DST and edit eligibility remain repository checks.
  DestinationValidation validate() {
    final result = _draft.validate();
    final rule = result.rule;
    return (
      destination: rule == null
          ? null
          : ScheduleDestination(
              calendar: rule.calendar,
              date: rule.anchor,
              time: rule.time,
            ),
      fields: result.fields,
      message: result.message,
    );
  }
}

/// Selects nominal move input without converting a displayed instant into wall
/// intent. [segments] is required for a base slot; an active move supplies its
/// own destination. Ambiguous, skipped or opaque input fails rather than guesses.
/// A generated two-day carry cannot be represented by the existing same-/next-day
/// destination editor; report that limitation instead of shortening the range.
ScheduleDestination seedOccurrenceDestination(
  OccurrenceEditState observed,
  Iterable<ScheduleSegment> segments,
) {
  final row = observed.occurrence;
  final slot = row.original;
  if (slot == null || row.scheduleId != observed.schedule.id) {
    throw ArgumentError('Original occurrence identity is unavailable.');
  }
  if (observed.exception case final exception?) {
    if (exception.nominalKey != row.nominalKey ||
        exception.version != observed.version ||
        exception.destination == null) {
      throw ArgumentError('An active move destination is unavailable.');
    }
    return exception.destination!;
  }
  if (row.moved) {
    throw ArgumentError('Move provenance is unavailable.');
  }
  final matches = segments.where((segment) => segment.contains(slot)).toList();
  if (matches.length != 1) {
    throw ArgumentError('The original slot has no unique effective rule.');
  }
  final definition = matches.single.definition;
  if (definition.id != observed.schedule.id ||
      definition.ownerId != observed.schedule.ownerId ||
      definition.target != observed.schedule.target) {
    throw ArgumentError(
      'The effective rule does not belong to this occurrence.',
    );
  }
  final rule = definition.rule;
  final day = slot.date.dayNumber(
    slot.calendar,
    clamp: rule.invalidDatePolicy == InvalidDatePolicy.clamp,
  );
  final date = slot.calendar.dateFromDayNumber(day);
  final timing = rule.time;
  final minute = slot.minuteOfDay;
  if ((minute == null) != (timing.shape == ScheduleShape.date)) {
    throw ArgumentError('Original timing does not match the effective rule.');
  }
  // Share the domain endpoint calculation. Never seed from resolved UTC,
  // because DST can change elapsed length without changing nominal intent.
  final end = minute == null ? null : rule.nominalRangeEnd(minute);
  if (end != null) {
    if (end.dayOffset > 1) {
      throw ScheduleEditFailure(
        ScheduleEditError.invalid,
        'This occurrence ends two civil days after its start. The move editor '
        'supports only same-day or next-day destinations; no change was made. '
        'Reload to use other occurrence actions.',
        occurrenceId: row.id,
      );
    }
    return ScheduleDestination(
      calendar: slot.calendar,
      date: date,
      time: ScheduleTime.range(
        minuteOfDay: minute!,
        endMinute: end.minute,
        endsNextDay: end.dayOffset == 1,
        zoneMode: timing.zoneMode!,
        timezoneId: timing.timezoneId,
      ),
    );
  }
  final time = switch (timing.shape) {
    ScheduleShape.date => const ScheduleTime.date(),
    ScheduleShape.point => ScheduleTime.point(
      minute!,
      timing.zoneMode!,
      timezoneId: timing.timezoneId,
    ),
    ScheduleShape.range => throw StateError(
      'Nominal range endpoint is unavailable.',
    ),
    ScheduleShape.legacy => throw ArgumentError('Legacy timing is read-only.'),
  };
  return ScheduleDestination(calendar: slot.calendar, date: date, time: time);
}

/// Describes proposed nominal intent, never a resolved UTC preview.
String describeOccurrenceDestination(ScheduleDestination destination) {
  final time = destination.time;
  return [
    '${destination.date.coordinate} (${calendarLabel(destination.calendar)})',
    if (time.shape == ScheduleShape.date)
      'Date only'
    else ...[
      [
        wallTimeLabel(time.minuteOfDay!),
        if (time.endMinute case final end?) 'to ${wallTimeLabel(end)}',
        if (time.endsNextDay == true) '(next day)',
      ].join(' '),
      time.zoneMode == ScheduleZoneMode.fixed
          ? 'Fixed zone: ${time.timezoneId}'
          : 'Follow device zone',
    ],
  ].join(' · ');
}
