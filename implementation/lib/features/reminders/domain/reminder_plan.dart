import '../../task_center/domain/entities/schedule/schedule_definition.dart';
import '../../task_center/domain/services/schedule_temporal_resolver.dart';
import 'reminder_intent.dart';

/// Maximum installed one-shots per device across all reconciliation passes.
const reminderDeviceCapacity = 64;

/// A reminder's stable device identity, independent of placement and revision.
typedef ReminderKey = ({String owner, String occurrence, String trigger});

/// One eligible request with the exact committed authority used to plan it.
final class DesiredReminder {
  /// Binds the stable [key] to [instant] and the repository's [authority] token.
  const DesiredReminder(this.key, this.instant, this.authority);

  /// Exact owned occurrence and trigger configuration.
  final ReminderKey key;

  /// Resolved one-shot UTC instant.
  final DateTime instant;

  /// Snapshot checked again before and after the platform operation.
  final String authority;

  /// Orders by time, then exact identity, for deterministic capacity selection.
  static int compare(DesiredReminder first, DesiredReminder second) {
    final time = first.instant.compareTo(second.instant);
    if (time != 0) return time;
    final occurrence = first.key.occurrence.compareTo(second.key.occurrence);
    return occurrence == 0
        ? first.key.trigger.compareTo(second.key.trigger)
        : occurrence;
  }
}

/// Determines one desired request from committed facts and a captured clock.
/// Hidden, retired and non-planned slots have no requests. The strict lower
/// bound prevents catch-up. The upper bound limits installation, not intent.
DesiredReminder? planReminder({
  required String owner,
  required String occurrenceId,
  required SchedulePlacement placement,
  required ScheduledOccurrenceState state,
  required bool suppressed,
  required ReminderDefinition definition,
  required ScheduleTemporalResolver resolver,
  required String authority,
  required DateTime now,
  required DateTime until,
}) {
  if (suppressed || state != ScheduledOccurrenceState.planned) return null;
  final instant = definition.instant(placement, resolver);
  if (!instant.isAfter(now) || !instant.isBefore(until)) return null;
  return DesiredReminder(
    (owner: owner, occurrence: occurrenceId, trigger: definition.key),
    instant,
    authority,
  );
}
