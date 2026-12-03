import 'package:drift/drift.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

import '../../domain/entities/work_target.dart';

/// Shared ownership checks for records that may refer to a task or one subtask.
class WorkRecordAccess {
  WorkRecordAccess(this.sql, this.identity, {DateTime Function()? clock})
    : clock = clock ?? DateTime.now;
  final SqlStore sql;
  final CurrentUserProvider identity;
  final DateTime Function() clock;
  String get owner {
    if (identity.userId.isEmpty) {
      throw StateError('A local profile is required.');
    }
    return identity.userId;
  }

  int get now => clock().toUtc().millisecondsSinceEpoch;
  DateTime instant(int ms) =>
      DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  List<Object?> columns(WorkTarget target) => [
    target.kind == WorkTargetKind.task ? target.id : null,
    target.kind == WorkTargetKind.subtask ? target.id : null,
  ];
  WorkTarget target(QueryRow row) => row.readNullable<String>('task_id') != null
      ? WorkTarget.task(row.read<String>('task_id'))
      : WorkTarget.subtask(row.read<String>('subtask_id'));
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

  Future<void> validateOccurrence(WorkTarget work, String? id) async {
    if (id == null) return;
    final row = await sql.select(
      'SELECT s.task_id,s.subtask_id FROM scheduled_occurrences o JOIN schedules s ON s.id=o.schedule_id WHERE o.id=? AND o.owner_id=?',
      [id, owner],
    ).getSingleOrNull();
    if (row == null || target(row) != work) {
      throw StateError('Occurrence does not belong to this task or subtask.');
    }
  }
}
