import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/subtask_repository.dart';
import 'package:zamaan/shared/domain/enums/enums.dart';

import 'drift_task_records.dart';

class DriftSubtaskRepository implements SubtaskRepository {
  DriftSubtaskRepository(this.records);
  final DriftTaskRecords records;
  EResultFuture<List<SubtaskEntity>> _get([
    String filter = '1',
    List<Object?> args = const [],
  ]) => records.sql.attempt(() => records.subtasks(filter, args));
  @override
  EResultFuture<List<SubtaskEntity>> get() => _get();
  @override
  EResultFuture<SubtaskEntity?> getById(String id) => records.sql.attempt(
    () async => (await records.subtasks('id=?', [id])).firstOrNull,
  );
  @override
  EResultFuture<List<SubtaskEntity>> getByIds(List<String> ids) =>
      records.sql.attempt(
        () async => (await records.subtasks())
            .where((s) => ids.contains(s.id))
            .toList(),
      );
  @override
  EResultFuture<String> create(SubtaskEntity s) => records.sql.attempt(
    () => records.sql.transaction(() async {
      await records.putSubtask(s, create: true);
      return s.id;
    }),
  );
  @override
  EResultFuture<void> update(SubtaskEntity s) => records.sql.attempt(
    () => records.sql.transaction(() => records.putSubtask(s, create: false)),
  );
  @override
  EResultFuture<void> delete(String id) => deleteBatch([id]);
  @override
  EResultFuture<void> deleteBatch(List<String> ids) => records.sql.attempt(
    () => records.sql.transaction(() async {
      for (final id in ids) {
        if (await records.sql.write(
              'DELETE FROM subtasks WHERE id=? AND owner_id=?',
              [id, records.owner],
              {'subtasks'},
            ) !=
            1) {
          throw StateError('Subtask not found.');
        }
      }
    }),
  );
  @override
  EResultFuture<bool> exists(String id) => records.sql.attempt(
    () async => (await records.subtasks('id=?', [id])).isNotEmpty,
  );
  @override
  EResultFuture<List<SubtaskEntity>> getByTaskId(String id) =>
      _get('task_id=?', [id]);
  @override
  EResultFuture<List<SubtaskEntity>> getByStatus(TaskStatus s) =>
      _get('status_code=?', [records.statusCode(s)]);
  @override
  EResultFuture<List<SubtaskEntity>> getByPriority(Priority p) =>
      _get('priority_code=?', [records.priorityCode(p)]);
  @override
  EResultFuture<List<SubtaskEntity>> getCompletedsubtasks() =>
      getByStatus(TaskStatus.done);
  @override
  EResultFuture<void> deleteAllByTaskId(String id) => records.sql.attempt(
    () => records.sql.transaction(() async {
      await records.sql.write(
        'DELETE FROM subtasks WHERE task_id=? AND owner_id=?',
        [id, records.owner],
        {'subtasks'},
      );
    }),
  );
}
