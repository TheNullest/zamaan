import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_edit.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/occurrence_destination_draft.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/schedule_draft.dart';

/// The same calendar and stable target are used across isolated seed fixtures.
const _gregorian = ScheduleCalendar.gregorian;

/// Builds immutable rules of different revisions without a database or clock.
ScheduleDefinition _definition(
  RecurrenceRule rule, {
  int revision = 1,
  String owner = 'owner',
}) => ScheduleDefinition(
  id: 'series',
  ownerId: owner,
  target: WorkTarget.task('task'),
  rule: rule,
  revision: revision,
);

/// Base occurrence with distinct original coordinates and effective placement.
OccurrenceEditState _observed(
  ScheduleDefinition current,
  OriginalScheduleSlot slot,
  SchedulePlacement placement, {
  ScheduleException? exception,
  int version = 0,
}) => OccurrenceEditState(
  schedule: current,
  occurrence: ScheduleOccurrence(
    id: 'slot',
    scheduleId: current.id,
    scheduleRevision: 1,
    original: slot,
    placement: placement,
    moved: exception?.destination != null,
  ),
  version: version,
  exception: exception,
);

/// A date-only destination suitable for the reusable raw-input adapter.
ScheduleDestination _date({ScheduleCalendar calendar = _gregorian}) =>
    ScheduleDestination(
      calendar: calendar,
      date: calendar == _gregorian
          ? CivilDate(2030, 1, 2)
          : CivilDate(1408, 1, 1),
      time: const ScheduleTime.date(),
    );

/// Tests intent reconstruction and validation separately from projection.
void main() {
  test('Gregorian date validation rejects normalized and incomplete dates', () {
    final draft = OccurrenceDestinationDraft(_date());
    expect(draft.validate().destination, _date());
    draft.update(ScheduleField.date, '2030-02-31');
    expect(draft.validate().fields, contains(ScheduleField.date));
    draft.update(ScheduleField.date, '2030-');
    expect(draft.validate().destination, isNull);
    expect(draft.value(ScheduleField.date), '2030-');
  });

  test(
    'Jalali input stays in its own calendar and validates month lengths',
    () {
      final draft = OccurrenceDestinationDraft(
        _date(calendar: ScheduleCalendar.jalali),
      );
      expect(draft.validate().destination!.calendar, ScheduleCalendar.jalali);
      draft.update(ScheduleField.date, '1408-07-31');
      expect(draft.validate().fields, contains(ScheduleField.date));
      draft.update(ScheduleField.date, '1408-07-30');
      expect(draft.validate().destination!.date, CivilDate(1408, 7, 30));
      draft.calendar = _gregorian;
      expect(draft.value(ScheduleField.date), '1408-07-30');
    },
  );

  test(
    'range validation requires explicit overnight and retains hidden fields',
    () {
      final draft = OccurrenceDestinationDraft(_date())
        ..shape = ScheduleShape.range;
      draft.update(ScheduleField.start, '22:30');
      draft.update(ScheduleField.end, '06:15');
      expect(draft.validate().fields, contains(ScheduleField.end));
      draft.overnight = true;
      draft.zone = ScheduleZoneMode.fixed;
      draft.update(ScheduleField.zone, 'Europe/Berlin');
      final expected = draft.validate().destination;
      expect(expected!.time.endsNextDay, isTrue);
      draft.shape = ScheduleShape.date;
      expect(draft.validate().destination!.time, const ScheduleTime.date());
      draft.shape = ScheduleShape.range;
      draft.zone = ScheduleZoneMode.device;
      expect(draft.validate().destination!.time.timezoneId, isNull);
      draft.zone = ScheduleZoneMode.fixed;
      expect(draft.validate().destination, expected);
    },
  );

  test('fixed zone syntax and wall minute errors use existing validation', () {
    final draft = OccurrenceDestinationDraft(_date())
      ..shape = ScheduleShape.point
      ..zone = ScheduleZoneMode.fixed;
    draft.update(ScheduleField.start, '24:00');
    draft.update(ScheduleField.zone, '+03:30');
    expect(
      draft.validate().fields.keys,
      containsAll([ScheduleField.start, ScheduleField.zone]),
    );
    draft.update(ScheduleField.start, '14:00');
    draft.update(ScheduleField.zone, 'Asia/Tehran');
    expect(
      draft.validate().destination!.time,
      ScheduleTime.point(
        840,
        ScheduleZoneMode.fixed,
        timezoneId: 'Asia/Tehran',
      ),
    );
    expect(() => draft.update(ScheduleField.count, '2'), throwsArgumentError);
  });

  test(
    'clamped base slot uses actual civil date but does not change original key',
    () {
      final base = _definition(
        RecurrenceRule(
          calendar: _gregorian,
          anchor: CivilDate(2030, 1, 31),
          time: const ScheduleTime.date(),
          frequency: RecurrenceFrequency.monthly,
          interval: 1,
          invalidDatePolicy: InvalidDatePolicy.clamp,
        ),
      );
      final slot = OriginalScheduleSlot(
        originRevision: 1,
        calendar: _gregorian,
        date: CivilDate(2030, 2, 31),
      );
      final observed = _observed(
        base,
        slot,
        SchedulePlacement.date(CivilDate(2030, 2, 28).dayNumber(_gregorian)),
      );
      final seed = seedOccurrenceDestination(observed, [
        ScheduleSegment(definition: base, originRevision: 1),
      ]);
      expect(seed.date, CivilDate(2030, 2, 28));
      expect(observed.occurrence.original!.date, CivilDate(2030, 2, 31));
      expect(observed.occurrence.nominalKey, slot.key);
    },
  );

  test('sub-day seed uses slot minute and old segment rather than current rule or projected instant', () {
    final old = _definition(
      RecurrenceRule(
        calendar: _gregorian,
        anchor: CivilDate(2030, 1, 2),
        time: ScheduleTime.point(
          540,
          ScheduleZoneMode.fixed,
          timezoneId: 'Europe/Berlin',
        ),
        frequency: RecurrenceFrequency.interval,
        interval: 30,
        intervalUnit: RecurrenceStepUnit.minutes,
        invalidDatePolicy: InvalidDatePolicy.skip,
      ),
    );
    final current = _definition(
      RecurrenceRule.once(
        calendar: _gregorian,
        anchor: CivilDate(2030, 3, 5),
        time: const ScheduleTime.date(),
      ),
      revision: 2,
    );
    final slot = OriginalScheduleSlot(
      originRevision: 1,
      calendar: _gregorian,
      date: CivilDate(2030, 1, 2),
      minuteOfDay: 570,
    );
    final observed = _observed(
      current,
      slot,
      SchedulePlacement.timed(
        civilDay: slot.date.dayNumber(_gregorian),
        startsAt: DateTime.utc(2030, 1, 2, 8, 30),
        resolvedTimezone: 'Europe/Berlin',
      ),
    );
    final seed = seedOccurrenceDestination(observed, [
      ScheduleSegment(definition: old, originRevision: 1),
      ScheduleSegment(definition: current, originRevision: 2),
    ]);
    expect(seed.time.minuteOfDay, 570);
    expect(seed.time.timezoneId, 'Europe/Berlin');
    expect(seed.date, slot.date);
  });

  test('DST-shifted effective start does not replace nominal wall timing', () {
    final date = CivilDate(2030, 3, 31);
    final time = ScheduleTime.point(
      150,
      ScheduleZoneMode.fixed,
      timezoneId: 'Europe/Berlin',
    );
    final base = _definition(
      RecurrenceRule.once(calendar: _gregorian, anchor: date, time: time),
    );
    final slot = OriginalScheduleSlot(
      originRevision: 1,
      calendar: _gregorian,
      date: date,
      minuteOfDay: 150,
    );
    final observed = _observed(
      base,
      slot,
      SchedulePlacement.timed(
        civilDay: date.dayNumber(_gregorian),
        startsAt: DateTime.utc(2030, 3, 31, 1, 30),
        resolvedTimezone: 'Europe/Berlin',
      ),
    );
    expect(
      seedOccurrenceDestination(observed, [
        ScheduleSegment(definition: base, originRevision: 1),
      ]).time,
      time,
    );
  });

  test('move intent is authoritative; a skip cannot invent the prior move', () {
    final date = _date();
    final base = _definition(
      RecurrenceRule.once(
        calendar: date.calendar,
        anchor: date.date,
        time: date.time,
      ),
    );
    final slot = OriginalScheduleSlot(
      originRevision: 1,
      calendar: date.calendar,
      date: date.date,
    );
    final moved = ScheduleDestination(
      calendar: ScheduleCalendar.jalali,
      date: CivilDate(1408, 1, 2),
      time: ScheduleTime.point(600, ScheduleZoneMode.device),
    );
    final placement = SchedulePlacement.timed(
      civilDay: moved.date.dayNumber(moved.calendar),
      startsAt: DateTime.utc(2029, 3, 22, 7),
      resolvedTimezone: 'Asia/Tehran',
    );
    final observed = _observed(
      base,
      slot,
      placement,
      version: 1,
      exception: ScheduleException(
        nominalKey: slot.key,
        version: 1,
        destination: moved,
      ),
    );
    expect(seedOccurrenceDestination(observed, []), same(moved));
    final skipped = _observed(
      base,
      slot,
      placement,
      version: 2,
      exception: ScheduleException(nominalKey: slot.key, version: 2),
    );
    expect(() => seedOccurrenceDestination(skipped, []), throwsArgumentError);
  });

  test(
    'missing, ambiguous and foreign segments fail without guessed intent',
    () {
      final date = _date();
      final rule = RecurrenceRule.once(
        calendar: date.calendar,
        anchor: date.date,
        time: date.time,
      );
      final base = _definition(rule);
      final slot = OriginalScheduleSlot(
        originRevision: 1,
        calendar: date.calendar,
        date: date.date,
      );
      final observed = _observed(
        base,
        slot,
        SchedulePlacement.date(date.date.dayNumber(date.calendar)),
      );
      final segment = ScheduleSegment(definition: base, originRevision: 1);
      expect(
        () => seedOccurrenceDestination(observed, []),
        throwsArgumentError,
      );
      expect(
        () => seedOccurrenceDestination(observed, [segment, segment]),
        throwsArgumentError,
      );
      expect(
        () => seedOccurrenceDestination(observed, [
          ScheduleSegment(
            definition: _definition(rule, owner: 'other'),
            originRevision: 1,
          ),
        ]),
        throwsArgumentError,
      );
    },
  );
}
