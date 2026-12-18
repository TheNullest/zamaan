import '../../domain/entities/schedule/recurrence_rule.dart';

/// Normalizes Persian and Arabic-Indic numerals at parse time.
/// Controllers keep the user's raw input and separators still follow the
/// field grammar, so partial edits and cursor positions remain intact.
String normalizeScheduleDigits(String input) =>
    input.replaceAllMapped(RegExp(r'[۰-۹٠-٩]'), (match) {
      // Each supported Unicode digit block is consecutive. Subtract its zero
      // code unit before adding the resulting value to ASCII zero.
      final digit = match[0]!.codeUnitAt(0);
      return String.fromCharCode(
        0x30 + digit - (digit >= 0x06f0 ? 0x06f0 : 0x0660),
      );
    });

/// Raw text inputs retained independently of the visible fields.
enum ScheduleField {
  /// Original civil anchor.
  date('Date'),

  /// Wall-clock start minute.
  start('Start time'),

  /// Wall-clock end minute.
  end('End time'),

  /// Positive recurrence interval.
  step('Repeat every'),

  /// Positive number of valid slots.
  count('Number of occurrences'),

  /// Inclusive final civil date.
  until('End date'),

  /// Fixed named time zone.
  zone('Time zone name');

  /// Gives the field a reusable [label] for input and validation.
  const ScheduleField(this.label);

  /// Field name shown to the user.
  final String label;
}

/// Mutually exclusive termination options in the editor.
enum ScheduleTermination {
  /// No termination limit.
  unlimited,

  /// End after a positive valid-slot count.
  count,

  /// End on an inclusive date in the selected calendar.
  date,
}

/// Validated result with either a complete rule or contextual input errors.
typedef ScheduleValidation = ({
  RecurrenceRule? rule,
  Map<ScheduleField, String> fields,
  String? message,
});

/// Editor-owned mutable input. Hidden fields keep their raw values; only Save
/// turns the currently applicable inputs into a validated immutable rule.
final class ScheduleDraft {
  /// Seeds from the original stored [rule], or a new floating Gregorian
  /// schedule on local [today]. The view must not rebuild this on mode changes.
  ScheduleDraft(DateTime today, [RecurrenceRule? rule])
    : calendar = rule?.calendar ?? ScheduleCalendar.gregorian,
      shape = rule?.time.shape ?? ScheduleShape.date,
      frequency = rule?.frequency,
      unit = rule?.intervalUnit ?? RecurrenceStepUnit.days,
      days = {...?rule?.weekdays},
      invalidDates = rule?.invalidDatePolicy,
      zone = rule?.time.zoneMode ?? ScheduleZoneMode.device,
      overnight = rule?.time.endsNextDay ?? false,
      termination = rule?.occurrenceLimit != null
          ? ScheduleTermination.count
          : rule?.inclusiveEndDate != null
          ? ScheduleTermination.date
          : ScheduleTermination.unlimited,
      text = {
        ScheduleField.date:
            (rule?.anchor ?? CivilDate(today.year, today.month, today.day))
                .coordinate,
        ScheduleField.start: wallTimeLabel(rule?.time.minuteOfDay ?? 540),
        ScheduleField.end: wallTimeLabel(rule?.time.endMinute ?? 600),
        ScheduleField.step: (rule?.interval ?? 1).toString(),
        ScheduleField.count: rule?.occurrenceLimit?.toString() ?? '',
        ScheduleField.until: rule?.inclusiveEndDate?.coordinate ?? '',
        ScheduleField.zone: rule?.time.timezoneId ?? '',
      };

  /// Calendar of the entered date components, not of the device.
  ScheduleCalendar calendar;

  /// Active shape; unused timing fields still remain in [text].
  ScheduleShape shape;

  /// Null is the once preset. Choosing a preset does not normalize other fields.
  RecurrenceFrequency? frequency;

  /// Interval unit retained even when a different preset is visible.
  RecurrenceStepUnit unit;

  /// Weekly selection retained if the user switches to a different frequency.
  final Set<int> days;

  /// Explicit invalid-date choice; a new variable-month rule requires selection.
  InvalidDatePolicy? invalidDates;

  /// Stored zone intent, not the device's current UTC offset.
  ScheduleZoneMode zone;

  /// Whether a range ends on the following civil day.
  bool overnight;

  /// Termination choice; switching retains both raw alternative values.
  ScheduleTermination termination;

  /// Raw field text, including partial or invalid entries during editing.
  final Map<ScheduleField, String> text;

  /// Whether month lengths may remove a candidate under the active grammar.
  bool get requiresInvalidDatePolicy =>
      frequency == RecurrenceFrequency.monthly ||
      frequency == RecurrenceFrequency.yearly ||
      (frequency == RecurrenceFrequency.interval &&
          (unit == RecurrenceStepUnit.months ||
              unit == RecurrenceStepUnit.years));

  /// Whether Simple should flag additional rule information rather than
  /// suggesting that only its visible preset/date fields will be saved.
  bool get hasDetails =>
      calendar != ScheduleCalendar.gregorian ||
      (shape != ScheduleShape.date && zone == ScheduleZoneMode.fixed) ||
      (frequency != null &&
          (frequency == RecurrenceFrequency.interval ||
              normalizeScheduleDigits(text[ScheduleField.step]!.trim()) !=
                  '1' ||
              (frequency == RecurrenceFrequency.weekly && days.isNotEmpty) ||
              termination != ScheduleTermination.unlimited ||
              invalidDates == InvalidDatePolicy.clamp));

  /// Applies a frequency choice without resetting interval, termination, weekday
  /// or policy inputs. A first weekly selection starts on the valid anchor day.
  void selectFrequency(RecurrenceFrequency? next) {
    frequency = next;
    if (next != RecurrenceFrequency.weekly || days.isNotEmpty) return;
    try {
      final anchor = _date(text[ScheduleField.date]!);
      days.add((anchor.dayNumber(calendar) + 3) % 7 + 1);
    } on ArgumentError {
      // An unparseable anchor must not produce an invented weekday.
    }
  }

  /// Returns a valid Gregorian anchor for a picker, or null for a partial,
  /// invalid or Jalali input. Constructing DateTime before civil validation
  /// would silently roll invalid dates into a different month.
  DateTime? gregorianPickerDate() {
    if (calendar != ScheduleCalendar.gregorian) return null;
    try {
      final anchor = _date(text[ScheduleField.date]!);
      return DateTime(anchor.year, anchor.month, anchor.day);
    } on ArgumentError {
      return null;
    }
  }

  /// Parses a civil coordinate without using DateTime normalization.
  CivilDate _date(String input) {
    final parts = RegExp(r'^([0-9]{1,4})-([0-9]{1,2})-([0-9]{1,2})$')
        .firstMatch(normalizeScheduleDigits(input.trim()));
    if (parts == null) throw ArgumentError('Use YYYY-MM-DD.');
    final date = CivilDate(
      int.parse(parts[1]!),
      int.parse(parts[2]!),
      int.parse(parts[3]!),
    );
    date.dayNumber(calendar);
    return date;
  }

  /// Parses a wall time into minutes; never resolves a zone or rolls over.
  int _minute(String input) {
    final parts = RegExp(r'^([0-9]{1,2}):([0-9]{2})$')
        .firstMatch(normalizeScheduleDigits(input.trim()));
    if (parts == null ||
        int.parse(parts[1]!) > 23 ||
        int.parse(parts[2]!) > 59) {
      throw ArgumentError('Use a time from 00:00 to 23:59.');
    }
    return int.parse(parts[1]!) * 60 + int.parse(parts[2]!);
  }

  /// Parses a positive integer in SQLite's signed integer range.
  int _positive(String input) {
    final value = int.tryParse(
      normalizeScheduleDigits(input.trim()),
      radix: 10,
    );
    if (value == null || value < 1) {
      throw ArgumentError('Enter a positive whole number.');
    }
    return value;
  }

  /// Builds rule intent through the domain constructors, never generating an
  /// occurrence. UI checks give field-specific messages for incomplete input.
  /// When [inheritTermination] is true, the repository supplies the suffix
  /// ending. Neither replacement-ending input is parsed, changed or forwarded.
  /// Definition edits keep the original active-ending behavior by default.
  ScheduleValidation validate({bool inheritTermination = false}) {
    final fields = <ScheduleField, String>{};

    /// Parses one applicable field and retains its contextual failure.
    T? read<T>(ScheduleField field, T Function(String) parse) {
      try {
        return parse(text[field]!);
      } on ArgumentError catch (error) {
        fields[field] = error.message.toString();
        return null;
      }
    }

    final anchor = read(ScheduleField.date, _date);
    final start = shape == ScheduleShape.date
        ? null
        : read(ScheduleField.start, _minute);
    final end = shape == ScheduleShape.range
        ? read(ScheduleField.end, _minute)
        : null;
    final zoneId = shape != ScheduleShape.date && zone == ScheduleZoneMode.fixed
        ? read(ScheduleField.zone, (input) {
            final name = input.trim();
            if (!isNamedScheduleZone(name)) {
              throw ArgumentError('Enter a named zone, such as Asia/Tehran.');
            }
            return name;
          })
        : null;
    final step = frequency == null ? null : read(ScheduleField.step, _positive);
    final activeEnding = frequency != null && !inheritTermination;
    final count = activeEnding && termination == ScheduleTermination.count
        ? read(ScheduleField.count, _positive)
        : null;
    final until = activeEnding && termination == ScheduleTermination.date
        ? read(ScheduleField.until, _date)
        : null;
    if (anchor != null && until != null && until.compareTo(anchor) < 0) {
      fields[ScheduleField.until] = 'End date cannot precede the start date.';
    }
    if (start != null && end != null && end + (overnight ? 1440 : 0) <= start) {
      fields[ScheduleField.end] =
          'End must be after start. Select Next day for an overnight range.';
    }
    final message = switch (frequency) {
      RecurrenceFrequency.weekly when days.isEmpty =>
        'Select at least one weekday in advanced options.',
      RecurrenceFrequency.interval
          when shape == ScheduleShape.date &&
              (unit == RecurrenceStepUnit.minutes ||
                  unit == RecurrenceStepUnit.hours) =>
        'Date-only schedules need an interval of days or longer.',
      _ when requiresInvalidDatePolicy && invalidDates == null =>
        'Choose how to handle dates missing from a month.',
      _ => null,
    };
    if (fields.isNotEmpty || message != null) {
      return (rule: null, fields: fields, message: message);
    }
    try {
      final timing = switch (shape) {
        ScheduleShape.date => const ScheduleTime.date(),
        ScheduleShape.point => ScheduleTime.point(
          start!,
          zone,
          timezoneId: zoneId,
        ),
        ScheduleShape.range => ScheduleTime.range(
          minuteOfDay: start!,
          endMinute: end!,
          endsNextDay: overnight,
          zoneMode: zone,
          timezoneId: zoneId,
        ),
        ScheduleShape.legacy => throw ArgumentError(
          'Legacy schedules are read-only.',
        ),
      };
      final rule = frequency == null
          ? RecurrenceRule.once(
              calendar: calendar,
              anchor: anchor!,
              time: timing,
            )
          : RecurrenceRule(
              calendar: calendar,
              anchor: anchor!,
              time: timing,
              frequency: frequency!,
              interval: step!,
              intervalUnit: frequency == RecurrenceFrequency.interval
                  ? unit
                  : null,
              weekdays: frequency == RecurrenceFrequency.weekly
                  ? days
                  : const {},
              // These grammars cannot produce a missing month day. Do not select
              // a policy by default for a rule whose behavior depends on it.
              invalidDatePolicy: invalidDates ?? InvalidDatePolicy.skip,
              occurrenceLimit: count,
              inclusiveEndDate: until,
            );
      return (rule: rule, fields: fields, message: null);
    } on ArgumentError catch (error) {
      return (rule: null, fields: fields, message: error.message.toString());
    }
  }
}

/// Formats a wall minute independently of locale, timezone and UTC.
String wallTimeLabel(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

/// Concise names shared by the presets, advanced editor and rule summary.
String recurrenceLabel(RecurrenceFrequency? frequency) => switch (frequency) {
  null => 'Does not repeat',
  RecurrenceFrequency.interval => 'Custom interval',
  _ => '${frequency.name[0].toUpperCase()}${frequency.name.substring(1)}',
};

/// Schedule calendar label, independent of application language.
String calendarLabel(ScheduleCalendar calendar) =>
    calendar == ScheduleCalendar.gregorian ? 'Gregorian' : 'Jalali';

/// Summary of rule intent, not a preview of projected occurrences.
String describeSchedule(RecurrenceRule rule) {
  final time = rule.time;
  final frequency = rule.frequency;
  final step = rule.interval;
  const weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final unit =
      rule.intervalUnit?.name ??
      switch (frequency) {
        RecurrenceFrequency.daily => 'days',
        RecurrenceFrequency.weekly => 'weeks',
        RecurrenceFrequency.monthly => 'months',
        RecurrenceFrequency.yearly => 'years',
        _ => '',
      };
  return [
    '${rule.anchor.coordinate} (${calendarLabel(rule.calendar)})',
    if (time.minuteOfDay case final minute?) ...[
      [
        wallTimeLabel(minute),
        if (time.endMinute case final end?) 'to ${wallTimeLabel(end)}',
        if (time.endsNextDay ?? false) '(next day)',
      ].join(' '),
      if (time.zoneMode == ScheduleZoneMode.fixed)
        time.timezoneId!
      else
        'Follow device zone',
    ] else
      'Date only',
    if (frequency == null)
      'Once'
    else if (step == 1 && rule.intervalUnit == null)
      recurrenceLabel(frequency)
    else
      'Every $step ${step == 1 && unit.endsWith('s') ? unit.substring(0, unit.length - 1) : unit}',
    if (rule.weekdays.isNotEmpty)
      ([...rule.weekdays]..sort()).map((d) => weekdayNames[d - 1]).join(', '),
    if (rule.occurrenceLimit case final limit?) '$limit occurrences',
    if (rule.inclusiveEndDate case final until?) 'Through ${until.coordinate}',
    if (frequency != null &&
        step != null &&
        rule.occurrenceLimit == null &&
        rule.inclusiveEndDate == null)
      'No end',
  ].join(' · ');
}
