import 'dart:convert';

import 'package:equatable/equatable.dart';

import '../../task_center/domain/entities/schedule/recurrence_rule.dart';
import '../../task_center/domain/entities/schedule/schedule_definition.dart';
import '../../task_center/domain/services/schedule_temporal_resolver.dart';

/// Boundary or civil coordinate chosen for a one-shot occurrence reminder.
enum ReminderTrigger {
  /// Notify at the resolved start of a point or range.
  atStart,

  /// Notify a positive number of elapsed minutes before the resolved start.
  beforeStart,

  /// Notify at the resolved end of a range.
  atEnd,

  /// Notify a positive number of elapsed minutes before the resolved end.
  beforeEnd,

  /// Resolve an explicitly chosen wall minute on a floating occurrence's day.
  civilTime,
}

/// Immutable portable reminder intent. Identity within a configuration is the
/// exact trigger, minute and zone; editing creates a replacement value.
final class ReminderDefinition extends Equatable {
  /// Constructs [trigger] with zero minutes at a boundary, positive elapsed
  /// [minutes] before a boundary, or a wall minute (0–1439) and explicit named
  /// [zone] for civil timing. Rejects invalid combinations with [ArgumentError].
  ReminderDefinition(this.trigger, {this.minutes = 0, this.zone}) {
    final valid = switch (trigger) {
      ReminderTrigger.atStart ||
      ReminderTrigger.atEnd => minutes == 0 && zone == null,
      ReminderTrigger.beforeStart || ReminderTrigger.beforeEnd =>
        minutes > 0 && minutes <= maximumOffsetMinutes && zone == null,
      ReminderTrigger.civilTime =>
        minutes >= 0 &&
            minutes < Duration.minutesPerDay &&
            zone != null &&
            isNamedScheduleZone(zone!),
    };
    if (!valid) {
      throw ArgumentError('Invalid reminder trigger, minute or zone.');
    }
  }

  /// Largest elapsed offset representable between supported Gregorian days.
  static final maximumOffsetMinutes =
      (ScheduleCalendar.gregorian.lastDayNumber -
          ScheduleCalendar.gregorian.firstDayNumber +
          1) *
      Duration.minutesPerDay;

  /// Boundary selection and minute interpretation.
  final ReminderTrigger trigger;

  /// Explicit wall minute or elapsed offset, according to [trigger].
  final int minutes;

  /// Explicit named zone for civil reminders on otherwise floating dates.
  final String? zone;

  /// Stable semantic identity used for canonical storage order and tie breaks.
  String get key => jsonEncode(props);

  /// Rejects follow-on edits that would silently reinterpret this definition.
  void validateShape(ScheduleShape shape) {
    final valid = switch (trigger) {
      ReminderTrigger.atStart || ReminderTrigger.beforeStart =>
        shape == ScheduleShape.point || shape == ScheduleShape.range,
      ReminderTrigger.atEnd ||
      ReminderTrigger.beforeEnd => shape == ScheduleShape.range,
      ReminderTrigger.civilTime => shape == ScheduleShape.date,
    };
    if (!valid) {
      throw ArgumentError(
        'Reminder trigger is incompatible with the effective schedule shape.',
      );
    }
  }

  /// Calculates the trigger from [placement] using [resolver] for civil timing.
  /// Throws for incompatible shapes, unavailable zones or out-of-range instants.
  DateTime instant(
    SchedulePlacement placement,
    ScheduleTemporalResolver resolver,
  ) {
    validateShape(placement.shape);
    final millis = switch (trigger) {
      ReminderTrigger.civilTime =>
        resolver
            .resolveWallMinute(placement.civilDay!, minutes, zone!)
            .utcMillis,
      ReminderTrigger.atEnd || ReminderTrigger.beforeEnd =>
        placement.endsAt!.millisecondsSinceEpoch - elapsedOffsetMillis,
      ReminderTrigger.atStart || ReminderTrigger.beforeStart =>
        placement.startsAt!.millisecondsSinceEpoch - elapsedOffsetMillis,
    };
    if (millis <
            ScheduleCalendar.gregorian.firstDayNumber *
                Duration.millisecondsPerDay ||
        millis >=
            (ScheduleCalendar.gregorian.lastDayNumber + 1) *
                Duration.millisecondsPerDay) {
      throw ArgumentError(
        'Reminder instant is outside supported calendar limits.',
      );
    }
    return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
  }

  /// Translation from trigger instants to the committed UTC boundary window.
  int get elapsedOffsetMillis => trigger == ReminderTrigger.civilTime
      ? 0
      : minutes * Duration.millisecondsPerMinute;

  /// Semantic value fields independent of persistence or platform identifiers.
  @override
  List<Object?> get props => [trigger.name, minutes, zone];
}

/// Selects how an exact stable occurrence obtains its configuration.
enum ReminderOverrideMode {
  /// Use the saved defaults for the occurrence's schedule.
  inherit,

  /// Suppress all reminders for this occurrence.
  disabled,

  /// Use only the replacement reminder definitions on this occurrence.
  replace,
}

/// Immutable occurrence-level intent, independent of move/skip exceptions.
final class ReminderOverride {
  /// Uses [mode] and, only for replacement, a nonempty distinct [definitions]
  /// collection. Throws [ArgumentError] for an invalid payload.
  ReminderOverride(
    this.mode, [
    Iterable<ReminderDefinition> definitions = const [],
  ]) : definitions = distinctReminderDefinitions(definitions) {
    if ((mode == ReminderOverrideMode.replace) != this.definitions.isNotEmpty) {
      throw ArgumentError('Only replacement requires reminder definitions.');
    }
  }

  /// How this occurrence resolves its complete configuration.
  final ReminderOverrideMode mode;

  /// The independent configuration for replacement mode.
  final List<ReminderDefinition> definitions;

  /// Returns the complete effective set using [defaults] when inherited.
  List<ReminderDefinition> effective(List<ReminderDefinition> defaults) =>
      mode == ReminderOverrideMode.inherit ? defaults : definitions;
}

/// Copies [definitions] into immutable canonical order and rejects duplicates.
List<ReminderDefinition> distinctReminderDefinitions(
  Iterable<ReminderDefinition> definitions,
) {
  final unique = <ReminderDefinition>{};
  for (final definition in definitions) {
    if (!unique.add(definition)) {
      throw ArgumentError('Duplicate reminder definition.');
    }
  }
  return List.unmodifiable(
    unique.toList()..sort((a, b) => a.key.compareTo(b.key)),
  );
}
