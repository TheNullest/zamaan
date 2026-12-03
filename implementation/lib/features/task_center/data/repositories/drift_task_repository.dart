import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_editor.dart';
import 'package:zamaan/shared/domain/enums/enums.dart';

import 'drift_task_records.dart';

class DriftTaskRepository implements TaskRepository, TaskEditor {
  DriftTaskRepository(this.records);
  final DriftTaskRecords records;
  EResultFuture<List<TaskEntity>> _get([
    String filter = '1',
    List<Object?> args = const [],
  ]) => records.sql.attempt(() => records.tasks(filter, args));
  @override
  EResultFuture<List<TaskEntity>> get() => _get();
  @override
  EResultFuture<TaskEntity?> getById(String id) => records.sql.attempt(
    () async => (await records.tasks('id=?', [id])).firstOrNull,
  );
  @override
  EResultFuture<List<TaskEntity>> getByIds(List<String> ids) =>
      records.sql.attempt(
        () async =>
            (await records.tasks()).where((t) => ids.contains(t.id)).toList(),
      );
  @override
  EResultFuture<String> create(TaskEntity entity) => records.sql.attempt(
    () => records.sql.transaction(() async {
      await records.putTask(entity, create: true);
      return entity.id;
    }),
  );
  @override
  EResultFuture<void> update(TaskEntity entity) => records.sql.attempt(
    () => records.sql.transaction(() => records.putTask(entity, create: false)),
  );
  @override
  EResultFuture<void> delete(String id) => deleteBatch([id]);
  @override
  EResultFuture<void> deleteBatch(List<String> ids) => records.sql.attempt(
    () => records.sql.transaction(() async {
      final owner = records.owner;
      for (final id in ids) {
        await records.sql.write(
          'DELETE FROM task_tags WHERE task_id=? AND owner_id=?',
          [id, owner],
          {'task_tags'},
        );
        // Children/history deliberately restrict deletion until an explicit policy is approved.
        if (await records.sql.write(
              'DELETE FROM tasks WHERE id=? AND owner_id=?',
              [id, owner],
              {'tasks'},
            ) !=
            1) {
          throw StateError('Task not found.');
        }
      }
    }),
  );
  @override
  EResultFuture<bool> exists(String id) => records.sql.attempt(
    () async => (await records.tasks('id=?', [id])).isNotEmpty,
  );
  @override
  EResultFuture<List<TaskEntity>> getByStatus(TaskStatus status) =>
      _get('status_code=?', [records.statusCode(status)]);
  @override
  EResultFuture<List<TaskEntity>> getCompletedTasks() =>
      getByStatus(TaskStatus.done);
  @override
  EResultFuture<List<TaskEntity>> getByPriority(Priority p) =>
      _get('priority_code=?', [records.priorityCode(p)]);
  @override
  EResultFuture<List<TaskEntity>> getByCategory(String id) =>
      _get('category_id=?', [id]);
  @override
  EResultFuture<List<TaskEntity>> getByProject(String id) =>
      _get('project_id=?', [id]);
  @override
  EResultFuture<List<TaskEntity>> getByTag(String id) =>
      _get('id IN (SELECT task_id FROM task_tags WHERE tag_id=?)', [id]);
  @override
  EResultFuture<List<TaskEntity>> getArchived() => _get('archived=1');
  @override
  EResultFuture<List<TaskEntity>> search(String query) => _get(
    "instr(lower(title),lower(?))>0 OR instr(lower(coalesce(description,'')),lower(?))>0",
    [query, query],
  );
  @override
  EResultFuture<List<TaskEntity>> getOverdue() =>
      getByStatus(TaskStatus.overdue);
  @override
  Stream<List<TaskEntity>> watchTasks() {
    final owner = records.owner;
    return records.sql
        .select(
          'SELECT id FROM tasks WHERE owner_id=?',
          [owner],
          {
            'tasks',
            'task_tags',
            'time_sessions',
            'time_segments',
            'time_corrections',
          },
        )
        .watch()
        .asyncMap((_) async {
          if (owner != records.owner) {
            throw StateError('Local profile changed.');
          }
          return records.tasks();
        });
  }

  @override
  EResultFuture<void> save(TaskEntity task, List<SubtaskEntity> subtasks) =>
      records.sql.attempt(
        () => records.sql.transaction(() async {
          if (subtasks.map((s) => s.id).toSet().length != subtasks.length) {
            throw ArgumentError('Duplicate subtasks.');
          }
          await records.putTask(task, create: task.isNew);
          final previous = await records.subtasks('task_id=?', [task.id]);
          final keep = subtasks.map((s) => s.id).toSet();
          for (final old in previous.where((s) => !keep.contains(s.id))) {
            await records.sql.write(
              'DELETE FROM subtasks WHERE id=? AND owner_id=?',
              [old.id, records.owner],
              {'subtasks'},
            );
          }
          for (final subtask in subtasks) {
            if (subtask.taskId != task.id || subtask.userId != task.userId) {
              throw ArgumentError(
                'Subtask must belong to this task and profile.',
              );
            }
            await records.putSubtask(
              subtask,
              create: !previous.any((s) => s.id == subtask.id),
            );
          }
        }),
      );
}
