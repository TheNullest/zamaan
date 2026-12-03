// Persists tasks and atomic task/child drafts. Reactive reads follow commit; linked history
// restricts destructive deletion.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_editor.dart';
import 'package:zamaan/shared/domain/enums/enums.dart';

import 'drift_task_records.dart';

/// Persists tasks and atomic task/child drafts. Reactive reads follow commit; linked
/// history restricts destructive deletion.
class DriftTaskRepository implements TaskRepository, TaskEditor {
  /// Creates DriftTaskRepository from its explicit dependencies and values.
  ///
  /// [records]: Injected task/subtask mapper and owner-scoped operations.
  DriftTaskRepository(this.records);

  /// Injected task/subtask mapper and owner-scoped operations.
  final DriftTaskRecords records;

  /// Loads owner-scoped filtered rows with bound parameters and converts failures at the
  /// repository boundary.
  EResultFuture<List<TaskEntity>> _get([
    String filter = '1',
    List<Object?> args = const [],
  ]) => records.sql.attempt(() => records.tasks(filter, args));

  /// Returns owner-scoped records through the asynchronous success/failure result; an
  /// empty list is valid.
  @override
  EResultFuture<List<TaskEntity>> get() => _get();

  /// Looks up an identity within the owner scope; absence returns null.
  @override
  EResultFuture<TaskEntity?> getById(String id) => records.sql.attempt(
    () async => (await records.tasks('id=?', [id])).firstOrNull,
  );

  /// Returns existing owner-scoped matches, omitting missing identities.
  @override
  EResultFuture<List<TaskEntity>> getByIds(List<String> ids) =>
      records.sql.attempt(
        () async =>
            (await records.tasks()).where((t) => ids.contains(t.id)).toList(),
      );

  /// Persists a new owned record and returns its identity/payload after success;
  /// validation/constraint failures remain explicit results.
  @override
  EResultFuture<String> create(TaskEntity entity) => records.sql.attempt(
    () => records.sql.transaction(() async {
      await records.putTask(entity, create: true);
      return entity.id;
    }),
  );

  /// Edits an existing owned record; missing/foreign identities fail rather than creating
  /// replacements.
  @override
  EResultFuture<void> update(TaskEntity entity) => records.sql.attempt(
    () => records.sql.transaction(() => records.putTask(entity, create: false)),
  );

  /// Deletes one identity through the repository restrictions, without silently detaching
  /// history.
  @override
  EResultFuture<void> delete(String id) => deleteBatch([id]);

  /// Deletes atomically; an assigned or missing record aborts all removals in the
  /// transaction.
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

  /// Reports whether the identity exists within this owner scope.
  @override
  EResultFuture<bool> exists(String id) => records.sql.attempt(
    () async => (await records.tasks('id=?', [id])).isNotEmpty,
  );

  /// Returns owner-scoped by status matches without mutating tasks or inferring scheduling
  /// policy.
  @override
  EResultFuture<List<TaskEntity>> getByStatus(TaskStatus status) =>
      _get('status_code=?', [records.statusCode(status)]);

  /// Returns owner-scoped completed tasks matches without mutating tasks or inferring
  /// scheduling policy.
  @override
  EResultFuture<List<TaskEntity>> getCompletedTasks() =>
      getByStatus(TaskStatus.done);

  /// Returns owner-scoped by priority matches without mutating tasks or inferring
  /// scheduling policy.
  @override
  EResultFuture<List<TaskEntity>> getByPriority(Priority p) =>
      _get('priority_code=?', [records.priorityCode(p)]);

  /// Returns owner-scoped by category matches without mutating tasks or inferring
  /// scheduling policy.
  @override
  EResultFuture<List<TaskEntity>> getByCategory(String id) =>
      _get('category_id=?', [id]);

  /// Returns owner-scoped by project matches without mutating tasks or inferring
  /// scheduling policy.
  @override
  EResultFuture<List<TaskEntity>> getByProject(String id) =>
      _get('project_id=?', [id]);

  /// Returns owner-scoped by tag matches without mutating tasks or inferring scheduling
  /// policy.
  @override
  EResultFuture<List<TaskEntity>> getByTag(String id) =>
      _get('id IN (SELECT task_id FROM task_tags WHERE tag_id=?)', [id]);

  /// Returns owner-scoped archived matches without mutating tasks or inferring scheduling
  /// policy.
  @override
  EResultFuture<List<TaskEntity>> getArchived() => _get('archived=1');

  /// Returns owner-scoped search matches without mutating tasks or inferring scheduling
  /// policy.
  @override
  EResultFuture<List<TaskEntity>> search(String query) => _get(
    "instr(lower(title),lower(?))>0 OR instr(lower(coalesce(description,'')),lower(?))>0",
    [query, query],
  );

  /// Returns owner-scoped overdue matches without mutating tasks or inferring scheduling
  /// policy.
  @override
  EResultFuture<List<TaskEntity>> getOverdue() =>
      getByStatus(TaskStatus.overdue);

  /// Observes committed task/tag/time changes and assembles consistent task snapshots.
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

  /// Persists the requested draft/command before reporting success; failed writes preserve
  /// existing data.
  @override
  EResultFuture<void> save(
    TaskEntity task,
    List<SubtaskEntity> subtasks,
  ) => records.sql.attempt(
    () => records.sql.transaction(() async {
      if (subtasks.map((s) => s.id).toSet().length != subtasks.length) {
        throw ArgumentError('Duplicate subtasks.');
      }
      // Keep task fields, tag links and child edits in the same transaction.
      // A late child/history constraint failure must restore the entire draft.
      await records.putTask(task, create: task.isNew);
      final previous = await records.subtasks('task_id=?', [task.id]);
      // Only missing children are deletion candidates; retained identities are
      // updated in place so goals/time/schedule foreign keys remain stable.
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
          throw ArgumentError('Subtask must belong to this task and profile.');
        }
        await records.putSubtask(
          subtask,
          create: !previous.any((s) => s.id == subtask.id),
        );
      }
    }),
  );
}
