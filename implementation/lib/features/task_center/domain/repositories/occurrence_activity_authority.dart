import 'package:zamaan/core/utils/typedef.dart';

import '../entities/schedule/schedule_definition.dart';
import '../entities/schedule/schedule_edit.dart';
import '../entities/work_target.dart';

/// Validates the exact observed series, placement, execution state and durable
/// exception token. An activity may protect a slot without invalidating it.
/// Comparing the exception version also detects a move followed by restoration.
bool matchesOccurrenceActivity(
  OccurrenceEditState expected,
  OccurrenceEditState actual,
) =>
    expected.schedule == actual.schedule &&
    expected.occurrence == actual.occurrence &&
    expected.occurrence.original != null &&
    expected.occurrence.moved == actual.occurrence.moved &&
    expected.version == actual.version &&
    actual.occurrence.state != ScheduledOccurrenceState.cancelled &&
    (actual.exception == null || actual.exception!.destination != null);

/// Read-only identity and retained placement facts for an already linked
/// activity. Legacy records can have no civil date; no date is reconstructed
/// from the time-entry interval or goal-progress timestamp.
final class OccurrenceActivityReference {
  /// Captures a stored series, original identity and effective timing. The
  /// owner/target association has already been checked by the read contract.
  const OccurrenceActivityReference({
    required this.scheduleId,
    required this.nominalKey,
    required this.civilDay,
    required this.startsAt,
    required this.endsAt,
    required this.zone,
    required this.moved,
  });

  /// Builds display facts from a committed structured or legacy occurrence.
  factory OccurrenceActivityReference.fromOccurrence(ScheduleOccurrence row) =>
      OccurrenceActivityReference(
        scheduleId: row.scheduleId,
        nominalKey: row.nominalKey,
        civilDay: row.placement.civilDay,
        startsAt: row.startsAt,
        endsAt: row.placement.endsAt,
        zone: row.placement.resolvedTimezone,
        moved: row.moved,
      );

  /// Stable series identifier; distinguishes slots from overlapping series.
  final String scheduleId;

  /// Original structured key, or untouched historical legacy identity.
  final String nominalKey;

  /// Stored civil ordinal; null for an opaque legacy placement.
  final int? civilDay;

  /// Stored start instant; null for a floating date.
  final DateTime? startsAt;

  /// Stored exclusive end, if present.
  final DateTime? endsAt;

  /// Persisted resolution zone, never guessed from the current device.
  final String? zone;

  /// Whether a committed exception supplies the effective placement.
  final bool moved;
}

/// Scope-specific command coordination and historical-reference reads. The
/// implementation must share the same transaction authority as the repositories
/// called by the command, so no schedule edit can interleave with its write.
abstract interface class OccurrenceActivityAuthority {
  /// Returns distinct saved occurrence IDs for this exact task or subtask.
  /// Includes timer, quantity and occurrence effort history. Cleared plans
  /// still count as retained evidence. This read transfers IDs only.
  Future<List<String>> savedActivityIds(WorkTarget target);

  /// Runs one new activity [command] after comparing [observed] inside the
  /// same transaction. The command must only call existing persistence
  /// operations on that connection, not UI, subscriptions or external work.
  /// A failure or revoked [current] rolls the enclosing transaction back.
  EResultFuture<T> commit<T>(
    OccurrenceEditState observed,
    EResultFuture<T> Function() command, {
    required bool Function() current,
  });

  /// Reads the exact retained [occurrenceId] for [target] and the current
  /// owner. Includes historical rows; never materializes or binds anything.
  Future<OccurrenceActivityReference?> reference(
    WorkTarget target,
    String occurrenceId,
  );
}
