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
class DriftTaskRepository implements TaskRepository, CheckedTaskEditor {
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
      _get("status_code IN ('done','done_late')");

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

  /// Reads both sides of the editor graph within the caller's transaction.
  Future<TaskDraftSnapshot> _snapshot(String id, String owner) async {
    if (records.owner != owner) {
      throw StateError('Local profile changed.');
    }
    final task = (await records.tasks('id=?', [id])).firstOrNull;
    if (task == null || task.userId != owner) {
      throw StateError('Task not found in this profile.');
    }
    final children = await records.subtasks('task_id=?', [id]);
    if (records.owner != owner || children.any((c) => c.userId != owner)) {
      throw StateError('Local profile changed.');
    }
    return TaskDraftSnapshot(task, children);
  }

  /// Loads a consistent editor baseline, rather than independently sampled
  /// parent and child snapshots.
  @override
  EResultFuture<TaskDraftSnapshot> loadDraft(String id) =>
      records.sql.attempt(() {
        final owner = records.owner;
        return records.sql.transaction(() => _snapshot(id, owner));
      });

  /// Creation remains compatible with existing callers; an existing task
  /// cannot be replaced without an explicitly observed baseline.
  @override
  EResultFuture<void> save(TaskEntity task, List<SubtaskEntity> subtasks) =>
      saveChecked(task, subtasks, expected: null);

  /// Rejects unapproved lifecycle transitions. A completed task can be
  /// reopened to pending; an ordinary open task can be explicitly completed.
  /// No timer, schedule, goal, parent or child is implicitly changed.
  void _checkStatus(TaskStatus before, TaskStatus after) {
    if (before == after ||
        (before.canComplete && after == TaskStatus.done) ||
        (before.isCompleted && after == TaskStatus.pending)) {
      return;
    }
    throw StateError('Unsupported task status change.');
  }

  /// Reports the existing foreign-key deletion restrictions before attempting
  /// removal. The transaction and database constraints still govern rollback.
  Future<void> _requireRemovableSubtask(String id, String owner) async {
    final row = await records.sql
        .select(
          '''
      SELECT
        EXISTS(SELECT 1 FROM schedules WHERE subtask_id=? AND owner_id=?) OR
        EXISTS(SELECT 1 FROM task_goals WHERE subtask_id=? AND owner_id=?) OR
        EXISTS(SELECT 1 FROM time_sessions WHERE subtask_id=? AND owner_id=?)
        AS linked
      ''',
          [id, owner, id, owner, id, owner],
        )
        .getSingle();
    if (row.read<int>('linked') != 0) {
      throw StateError(
        'A removed subtask still has a schedule, goal, or time history. Reopen the task to keep it.',
      );
    }
  }

  /// Saves a complete draft only if its original metadata and child membership
  /// still match the database. Derived time changes do not create conflicts.
  @override
  EResultFuture<void> saveChecked(
    TaskEntity task,
    List<SubtaskEntity> subtasks, {
    required TaskDraftSnapshot? expected,
    bool Function()? current,
  }) => records.sql.attempt(() {
    final owner = records.owner;
    final children = List<SubtaskEntity>.unmodifiable(subtasks);
    final draft = task.copyWith(
      fixedTagIds: List.unmodifiable(task.fixedTagIds),
    );
    // Capture authority before waiting for SQLite, and recheck inside the same
    // transaction after the last await. A failed check rolls all writes back.
    void requireCurrent() {
      if (records.owner != owner ||
          draft.userId != owner ||
          current?.call() == false) {
        throw StateError('Task editor access changed. Reopen the task.');
      }
    }

    return records.sql.transaction(() async {
      requireCurrent();
      if (children.map((s) => s.id).toSet().length != children.length) {
        throw ArgumentError('Duplicate subtasks.');
      }
      if (children.any((s) => s.taskId != draft.id || s.userId != owner)) {
        throw ArgumentError('Subtask must belong to this task and profile.');
      }
      if (draft.isNew != (expected == null)) {
        throw StateError(
          'Existing task edits require a fresh editor snapshot.',
        );
      }
      final Map<String, SubtaskEntity> previous;
      if (expected == null) {
        previous = {};
        await records.putTask(draft, create: true);
      } else {
        if (expected.task.id != draft.id || expected.task.userId != owner) {
          throw StateError('Task editor snapshot does not match the draft.');
        }
        final observed = await _snapshot(draft.id, owner);
        requireCurrent();
        if (!expected.matches(observed)) {
          throw StateError(
            'Task or subtasks changed. Reopen the task before saving.',
          );
        }
        _checkStatus(observed.task.taskStatus, draft.taskStatus);
        previous = {for (final child in observed.subtasks) child.id: child};
        if (!TaskDraftSnapshot.sameTask(observed.task, draft)) {
          await records.putTask(draft, create: false);
        }
      }
      // The exact observed child set was checked above, so omission now means
      // an explicit draft removal, not a child inserted by another editor.
      final keep = children.map((s) => s.id).toSet();
      for (final old in previous.values.where((s) => !keep.contains(s.id))) {
        await _requireRemovableSubtask(old.id, owner);
        requireCurrent();
        if (await records.sql.write(
              'DELETE FROM subtasks WHERE id=? AND owner_id=? AND task_id=?',
              [old.id, owner, draft.id],
              {'subtasks'},
            ) !=
            1) {
          throw StateError('Subtask changed before removal.');
        }
      }
      for (final child in children) {
        final old = previous[child.id];
        if (old == null && !child.isNew) {
          throw StateError(
            'Existing subtask is absent from the editor snapshot.',
          );
        }
        if (old != null) {
          _checkStatus(old.status, child.status);
        }
        if (old == null || !TaskDraftSnapshot.sameChild(old, child)) {
          await records.putSubtask(child, create: old == null);
        }
      }
      requireCurrent();
    });
  });
}
