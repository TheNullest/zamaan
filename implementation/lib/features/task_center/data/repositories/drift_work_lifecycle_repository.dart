import 'package:zamaan/core/utils/typedef.dart';

import '../../domain/entities/work_target.dart';
import '../../domain/repositories/task/work_lifecycle_repository.dart';
import 'work_record_access.dart';

/// Applies explicit lifecycle transitions without deleting execution evidence.
/// Only the exact target is affected. Child scheduling remains independent.
final class DriftWorkLifecycleRepository implements WorkLifecycleRepository {
  /// Shares [access] with scheduling and timers so checks use the same store.
  DriftWorkLifecycleRepository(this.access);

  /// Owns the profile scope, database and clock.
  final WorkRecordAccess access;

  /// Loads a consistent review for the currently selected profile.
  @override
  EResultFuture<WorkLifecycleReview> review(WorkTarget target) =>
      access.sql.attempt(() {
        final owner = access.owner;
        return access.sql.transaction(() => _review(target, owner));
      });

  /// Reads only the exact affected rows. Independently scheduled children
  /// are counted for disclosure and are outside the write set.
  Future<WorkLifecycleReview> _review(WorkTarget target, String owner) async {
    final task = target.kind == WorkTargetKind.task;
    final table = task ? 'tasks' : 'subtasks';
    final row = await access.sql
        .select(
          '''
      SELECT w.status_code,w.updated_at_ms,${task ? 'w.archived' : 'EXISTS(SELECT 1 FROM subtask_archives a WHERE a.subtask_id=w.id AND a.owner_id=w.owner_id)'} AS archived,
      (SELECT count(*) FROM time_sessions ts WHERE ts.owner_id=w.owner_id
        AND ts.task_id IS ? AND ts.subtask_id IS ? AND ts.state!='stopped') AS timers,
      (SELECT count(*) FROM schedules s WHERE s.owner_id=w.owner_id
        AND s.task_id IS ? AND s.subtask_id IS ?
        AND NOT EXISTS (SELECT 1 FROM schedule_lifecycle_cutoffs c WHERE c.schedule_id=s.id)) AS schedules,
      ${task ? '''(SELECT count(*) FROM subtasks child
        WHERE child.task_id=w.id AND child.owner_id=w.owner_id AND child.status_code!='cancelled'
        AND EXISTS(SELECT 1 FROM schedules s WHERE s.subtask_id=child.id AND s.owner_id=child.owner_id
          AND NOT EXISTS(SELECT 1 FROM schedule_lifecycle_cutoffs c WHERE c.schedule_id=s.id)))''' : '0'} AS children
      FROM $table w WHERE w.id=? AND w.owner_id=?
      ''',
          [
            ...access.columns(target),
            ...access.columns(target),
            target.id,
            owner,
          ],
        )
        .getSingleOrNull();
    if (row == null || access.owner != owner) {
      throw StateError('This work is unavailable in the current profile.');
    }
    return (
      target: target,
      owner: owner,
      status: row.read<String>('status_code'),
      archived: row.read<int>('archived') != 0,
      updatedAt: row.readNullable<int>('updated_at_ms'),
      timers: row.read<int>('timers'),
      schedules: row.read<int>('schedules'),
      independentlyScheduledChildren: row.read<int>('children'),
    );
  }

  /// Verifies the reviewed target and consequences, then writes status and
  /// schedule cutoffs together. The reminder worker observes committed cutoffs.
  @override
  EResultFuture<void> change(
    WorkTarget target,
    WorkLifecycleAction action,
    WorkLifecycleReview expected, {
    required bool Function() current,
  }) => access.sql.attempt(
    () => access.sql.transaction(() async {
      if (expected.target != target ||
          !current() ||
          access.owner != expected.owner) {
        throw StateError('The workspace changed. Review the action again.');
      }
      final before = await _review(target, expected.owner);
      if (before != expected || before.timers != 0) {
        throw StateError('Resolve timers and review the current consequences.');
      }
      final task = target.kind == WorkTargetKind.task;
      final allowed = switch (action) {
        WorkLifecycleAction.cancel =>
          !before.archived &&
              !const {'cancelled', 'done', 'done_late'}.contains(before.status),
        WorkLifecycleAction.reopen =>
          !before.archived && before.status == 'cancelled',
        WorkLifecycleAction.archive => !before.archived,
        WorkLifecycleAction.unarchive => before.archived,
      };
      if (!allowed) throw StateError('This lifecycle change is unavailable.');

      final sample = access.clock();
      // Floating dates are compared on the civil axis. They never acquire an
      // implicit UTC timestamp. Preserve the active/archive state on legacy
      // data until an explicit transition establishes its first known cutoff.
      final day =
          DateTime.utc(
            sample.year,
            sample.month,
            sample.day,
          ).millisecondsSinceEpoch ~/
          Duration.millisecondsPerDay;
      final now = sample.millisecondsSinceEpoch;
      final owner = before.owner;
      await access.sql.write(
        '''
      INSERT INTO schedule_lifecycle_cutoffs(schedule_id,owner_id,cutoff_ms,cutoff_day)
      SELECT id,owner_id,?,? FROM schedules s WHERE owner_id=?
      AND task_id IS ? AND subtask_id IS ?
      AND NOT EXISTS (SELECT 1 FROM schedule_lifecycle_cutoffs c WHERE c.schedule_id=s.id)
      ''',
        [now, day, owner, ...access.columns(target)],
        {'schedule_lifecycle_cutoffs'},
      );
      // Archive membership commits with the cutoff and the child revision.
      if (!task && action == WorkLifecycleAction.archive) {
        await access.sql.write(
          'INSERT INTO subtask_archives(subtask_id,owner_id) VALUES (?,?)',
          [target.id, owner],
          {'subtask_archives'},
        );
      }
      if (!task && action == WorkLifecycleAction.unarchive) {
        await access.sql.write(
          'DELETE FROM subtask_archives WHERE subtask_id=? AND owner_id=?',
          [target.id, owner],
          {'subtask_archives'},
        );
      }
      final assignments = switch (action) {
        WorkLifecycleAction.cancel => "status_code='cancelled',",
        WorkLifecycleAction.reopen => "status_code='pending',",
        WorkLifecycleAction.archive => task ? 'archived=1,' : '',
        WorkLifecycleAction.unarchive => task ? 'archived=0,' : '',
      };
      final table = task ? 'tasks' : 'subtasks';
      await access.sql.write(
        'UPDATE $table SET $assignments updated_at_ms=? WHERE id=? AND owner_id=?',
        [now, target.id, owner],
        {table},
      );
      if (!current() || access.owner != owner) {
        throw StateError('The workspace changed. Review the action again.');
      }
    }),
  );
}
