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

  /// SQL predicate scoped to the task/subtask columns of the named row.
  /// Completion still permits explicitly recorded late activity.
  static String executableTarget(String alias) =>
      """
      NOT EXISTS(SELECT 1 FROM tasks t WHERE t.id=$alias.task_id
        AND t.owner_id=$alias.owner_id AND (t.archived=1 OR t.status_code='cancelled'))
      AND NOT EXISTS(SELECT 1 FROM subtasks st WHERE st.id=$alias.subtask_id
        AND st.owner_id=$alias.owner_id AND st.status_code='cancelled')
      AND NOT EXISTS(SELECT 1 FROM subtask_archives a
        WHERE a.subtask_id=$alias.subtask_id AND a.owner_id=$alias.owner_id)
      """;

  /// Whether this stable schedule has crossed a recorded lifecycle boundary.
  static String hasLifecycleCutoff(String alias) =>
      '''
      EXISTS(SELECT 1 FROM schedule_lifecycle_cutoffs cut
        WHERE cut.schedule_id=$alias.id AND cut.owner_id=$alias.owner_id)
      ''';

  /// Suppression compares a timed interval's end (or point start) with the
  /// retirement instant, and a floating placement with the saved civil day.
  static String visibleScheduleHistory(String alias) =>
      """
      EXISTS(SELECT 1 FROM schedules lifecycle_schedule
        WHERE lifecycle_schedule.id=$alias.schedule_id AND lifecycle_schedule.owner_id=$alias.owner_id
        AND ((${executableTarget('lifecycle_schedule')}) OR
          (${hasLifecycleCutoff('lifecycle_schedule')})))
      AND NOT EXISTS(SELECT 1 FROM schedule_lifecycle_cutoffs cut
        WHERE cut.schedule_id=$alias.schedule_id AND cut.owner_id=$alias.owner_id
        AND CASE WHEN $alias.shape='date' THEN $alias.civil_day>=cut.cutoff_day
          WHEN $alias.shape='range' THEN $alias.end_ms>cut.cutoff_ms
          ELSE $alias.start_ms>=cut.cutoff_ms END)
      """;

  /// New activity needs an executable owner and an unretired series. This
  /// differs from [visibleScheduleHistory], which also shows elapsed rows.
  static String scheduledExecution(String alias) =>
      '''
      EXISTS(SELECT 1 FROM schedules lifecycle_schedule
        WHERE lifecycle_schedule.id=$alias.schedule_id AND lifecycle_schedule.owner_id=$alias.owner_id
        AND (${executableTarget('lifecycle_schedule')})
        AND NOT (${hasLifecycleCutoff('lifecycle_schedule')}))
      ''';

  /// Requires a currently executable target in the enclosing transaction.
  /// Existing history and corrections continue to use [validateTarget].
  Future<void> validateExecutableTarget(WorkTarget target) async {
    final task = target.kind == WorkTargetKind.task;
    final table = task ? 'tasks' : 'subtasks';
    final row = await sql.select(
      "SELECT w.id FROM $table w WHERE w.id=? AND w.owner_id=? AND w.status_code!='cancelled' "
      "${task ? 'AND w.archived=0' : 'AND NOT EXISTS(SELECT 1 FROM subtask_archives a WHERE a.subtask_id=w.id AND a.owner_id=w.owner_id)'}",
      [target.id, owner],
    ).getSingleOrNull();
    if (row == null) {
      throw StateError('This work is archived, cancelled or unavailable.');
    }
  }

  /// Refuses new schedule/exception edits to a lifecycle-retired series. Its
  /// saved placements and immutable rules remain readable.
  Future<void> validateScheduleExecution(String scheduleId) async {
    final row = await sql
        .select(
          """
      SELECT s.id FROM schedules s WHERE s.id=? AND s.owner_id=?
      AND (${executableTarget('s')}) AND NOT EXISTS(
        SELECT 1 FROM schedule_lifecycle_cutoffs cut WHERE cut.schedule_id=s.id)
      """,
          [scheduleId, owner],
        )
        .getSingleOrNull();
    if (row == null) {
      throw StateError('This schedule has been retired from execution.');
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
      AND (${scheduledExecution('o')})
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
