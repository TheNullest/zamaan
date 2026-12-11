// Shared target/occurrence ownership checks, clock and row conversions for productivity
// repositories; no recurrence or notification policy.
//
import 'package:drift/drift.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

import '../../domain/entities/work_target.dart';

/// Shared ownership checks for records that may refer to a task or one subtask.
class WorkRecordAccess {
  /// Creates WorkRecordAccess from its explicit dependencies and values.
  ///
  /// [sql]: Injected SQL/transaction mechanics; business policy remains here.
  /// [identity]: Injected local-profile owner/selection, not remote authentication.
  /// [clock]: Wall-clock sample with civil components in the editing context.
  /// Production uses a local sample; tests may inject deterministic UTC.
  WorkRecordAccess(this.sql, this.identity, {DateTime Function()? clock})
    : clock = clock ?? DateTime.now;

  /// Injected SQL/transaction mechanics; business policy remains here.
  final SqlStore sql;

  /// Injected local-profile owner/selection, not remote authentication.
  final CurrentUserProvider identity;

  /// Same source for UTC instant comparisons and the editing civil date.
  final DateTime Function() clock;

  /// Selected local-profile identity; throws StateError if none is available.
  String get owner {
    if (identity.userId.isEmpty) {
      throw StateError('A local profile is required.');
    }
    return identity.userId;
  }

  /// Injected current clock instant in UTC epoch milliseconds.
  int get now => clock().toUtc().millisecondsSinceEpoch;

  /// Converts epoch milliseconds into a UTC DateTime.
  DateTime instant(int ms) =>
      DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);

  /// Mutually exclusive task/subtask foreign-key slots for an associated work target.
  List<Object?> columns(WorkTarget target) => [
    target.kind == WorkTargetKind.task ? target.id : null,
    target.kind == WorkTargetKind.subtask ? target.id : null,
  ];

  /// Maps the non-null associated task/subtask columns into a work identity. Standalone
  /// rows must be handled separately.
  WorkTarget target(QueryRow row) => row.readNullable<String>('task_id') != null
      ? WorkTarget.task(row.read<String>('task_id'))
      : WorkTarget.subtask(row.read<String>('subtask_id'));

  /// Rejects tasks/subtasks missing from the current local profile.
  Future<void> validateTarget(WorkTarget target) async {
    final table = target.kind == WorkTargetKind.task ? 'tasks' : 'subtasks';
    if (await sql.select('SELECT id FROM $table WHERE id=? AND owner_id=?', [
          target.id,
          owner,
        ]).getSingleOrNull() ==
        null) {
      throw StateError('Target not found in this profile.');
    }
  }

  /// Checks that an optional occurrence belongs to the same target/owner; null needs no
  /// lookup. An obsolete projection cannot acquire new activity.
  Future<void> validateOccurrence(WorkTarget work, String? id) async {
    if (id == null) return;
    final row = await sql.select(
      'SELECT s.task_id,s.subtask_id FROM scheduled_occurrences o JOIN schedules s ON s.id=o.schedule_id AND s.owner_id=o.owner_id WHERE o.id=? AND o.owner_id=? AND o.retired=0',
      [id, owner],
    ).getSingleOrNull();
    if (row == null || target(row) != work) {
      throw StateError('Occurrence does not belong to this task or subtask.');
    }
  }

  /// Validates a new activity association in the enclosing write transaction.
  /// Completed slots allow explicit late activity; skipped, cancelled and
  /// retired slots cannot acquire new activity. Historical reads/corrections
  /// use [validateOccurrence] instead so their original association survives.
  Future<void> validateNewOccurrence(WorkTarget work, String? id) async {
    if (id == null) return;
    await validateOccurrence(work, id);
    final row = await sql
        .select(
          """SELECT o.id FROM scheduled_occurrences o
      WHERE o.id=? AND o.owner_id=? AND o.retired=0 AND o.status!='cancelled'
      AND NOT EXISTS (SELECT 1 FROM schedule_exceptions e
        WHERE e.owner_id=o.owner_id AND e.schedule_id=o.schedule_id
        AND e.nominal_key=o.nominal_key AND e.kind='skip')""",
          [id, owner],
        )
        .getSingleOrNull();
    if (row == null) {
      throw StateError('This occurrence cannot receive new activity.');
    }
  }
}
