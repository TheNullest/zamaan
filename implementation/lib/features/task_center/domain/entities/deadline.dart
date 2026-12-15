import 'package:equatable/equatable.dart';

import 'schedule/recurrence_rule.dart';
import '../services/schedule_timezone.dart';

/// Independent deadline intent on the common civil-day axis. A date-only
/// deadline floats with the user's civil date; a timed deadline names a fixed
/// zone and wall minute. Calendar choice is presentation, not a second deadline.
final class DeadlineIntent extends Equatable {
  /// Validates a civil day and either a complete timed intent or no time fields.
  DeadlineIntent(this.civilDay, {this.minuteOfDay, this.timezoneId}) {
    ScheduleCalendar.gregorian.dateFromDayNumber(civilDay);
    if (minuteOfDay == null) {
      if (timezoneId != null) {
        throw ArgumentError('Date-only deadline has no zone.');
      }
    } else if (minuteOfDay! < 0 ||
        minuteOfDay! >= 1440 ||
        !isNamedScheduleZone(timezoneId)) {
      throw ArgumentError(
        'Timed deadline requires a wall minute and named zone.',
      );
    }
  }

  /// Nominal civil day, independent of Gregorian or Jalali input.
  final int civilDay;

  /// Null for date-only, otherwise the intended wall-clock minute.
  final int? minuteOfDay;

  /// Explicit fixed IANA identity for a timed deadline.
  final String? timezoneId;

  /// The exact intent participates in optimistic snapshot comparisons.
  @override
  List<Object?> get props => [civilDay, minuteOfDay, timezoneId];
}

/// A committed deadline. The UTC instant is resolved once at explicit save;
/// later timezone changes or rule-data updates do not silently move it.
final class DeadlineValue extends Equatable {
  /// Validates the retained projection without re-resolving historical zone
  /// rules. The same envelope as scheduling bounds historical offset evidence.
  DeadlineValue(this.intent, {this.dueMs}) {
    if ((intent.minuteOfDay == null) != (dueMs == null)) {
      throw ArgumentError('Deadline intent and projection do not agree.');
    }
    if (dueMs != null) {
      final wall =
          intent.civilDay * Duration.millisecondsPerDay +
          intent.minuteOfDay! * Duration.millisecondsPerMinute;
      if ((dueMs! - wall).abs() > maximumScheduleOffsetMillis) {
        throw ArgumentError(
          'Deadline projection is outside the supported offset envelope.',
        );
      }
    }
  }

  /// The original intent retained for display and editing.
  final DeadlineIntent intent;

  /// Fixed UTC epoch milliseconds for a timed deadline; otherwise null.
  final int? dueMs;

  /// Derived temporal status, independent of task, subtask, timer, goal or
  /// occurrence completion. Equality is not overdue; the next instant/day is.
  bool isOverdueAt(DateTime now) {
    if (dueMs case final due?) {
      return now.millisecondsSinceEpoch > due;
    }
    final today = CivilDate(
      now.year,
      now.month,
      now.day,
    ).dayNumber(ScheduleCalendar.gregorian);
    return today > intent.civilDay;
  }

  /// Compares the exact retained value, not just its display label.
  @override
  List<Object?> get props => [intent, dueMs];
}
