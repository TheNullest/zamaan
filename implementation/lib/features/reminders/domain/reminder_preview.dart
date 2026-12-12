import '../../task_center/domain/entities/schedule/schedule_definition.dart';
import '../../task_center/domain/services/schedule_temporal_resolver.dart';
import 'reminder_intent.dart';

/// Timing evidence for a single definition on an existing effective placement.
typedef ReminderTiming = ({DateTime instant, DateTime wallTime, String zone});

/// Resolves timing using the same instant calculation as reconciliation.
/// The wall value encodes local components in the named [ReminderTiming.zone]
/// for formatting only. Throws if the configuration or zone rules are unusable.
ReminderTiming previewReminder(
  ReminderDefinition definition,
  SchedulePlacement placement,
  ScheduleTemporalResolver resolver,
) {
  final instant = definition.instant(placement, resolver);
  final zone = definition.zone ?? placement.resolvedTimezone!;
  final millis = instant.millisecondsSinceEpoch;
  final period = resolver.timezones.lookup(zone)?.periodAt(millis);
  if (period == null) throw StateError('The scheduling zone is unavailable.');
  return (
    instant: instant,
    wallTime: DateTime.fromMillisecondsSinceEpoch(
      millis + period.offsetMillis,
      isUtc: true,
    ),
    zone: zone,
  );
}
