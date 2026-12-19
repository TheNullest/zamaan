// Pure task-editor contracts. Persistence owns atomicity and referential integrity.
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';

/// One transaction for a new task draft and its children; existing drafts use
/// [CheckedTaskEditor] so no caller can silently replace a stale child set.
abstract interface class TaskEditor {
  /// Persists a new task and its children atomically. Existing task replacement
  /// without an observed snapshot is rejected by the production implementation.
  EResultFuture<void> save(TaskEntity task, List<SubtaskEntity> subtasks);

  /// Observes committed task/tag/time changes and consistent task snapshots.
  Stream<List<TaskEntity>> watchTasks();
}

/// A consistent, immutable editor baseline. Derived time totals deliberately
/// do not participate in conflict detection: recording time does not edit a
/// task's metadata. No clock-generated revision is assumed to be unique.
final class TaskDraftSnapshot {
  /// Captures a task, its exact tag memberships and its entire child set.
  TaskDraftSnapshot(TaskEntity task, Iterable<SubtaskEntity> subtasks)
    : task = task.copyWith(fixedTagIds: List.unmodifiable(task.fixedTagIds)),
      subtasks = List.unmodifiable(subtasks);

  /// The task as observed in the same read transaction as [subtasks].
  final TaskEntity task;

  /// The complete observed child membership, not just displayed children.
  final List<SubtaskEntity> subtasks;

  /// Compares the persisted editable task fields and the observed timestamps.
  /// Tag order is immaterial because the database stores membership as a set.
  static bool sameTask(TaskEntity a, TaskEntity b) =>
      (
            a.id,
            a.userId,
            a.createdAt,
            a.updatedAt,
            a.title,
            a.description,
            a.colorCode,
            a.iconCode,
            a.priority,
            a.taskStatus,
            a.projectId,
            a.categoryId,
            a.archived,
            a.order,
          ) ==
          (
            b.id,
            b.userId,
            b.createdAt,
            b.updatedAt,
            b.title,
            b.description,
            b.colorCode,
            b.iconCode,
            b.priority,
            b.taskStatus,
            b.projectId,
            b.categoryId,
            b.archived,
            b.order,
          ) &&
      a.fixedTagIds.length == b.fixedTagIds.length &&
      a.fixedTagIds.toSet().length == a.fixedTagIds.length &&
      b.fixedTagIds.toSet().length == b.fixedTagIds.length &&
      a.fixedTagIds.toSet().containsAll(b.fixedTagIds);

  /// Compares persisted child metadata and archive membership without its
  /// derived recorded duration.
  static bool sameChild(SubtaskEntity a, SubtaskEntity b) =>
      (
        a.id,
        a.userId,
        a.taskId,
        a.createdAt,
        a.updatedAt,
        a.title,
        a.description,
        a.priority,
        a.status,
        a.archived,
        a.order,
      ) ==
      (
        b.id,
        b.userId,
        b.taskId,
        b.createdAt,
        b.updatedAt,
        b.title,
        b.description,
        b.priority,
        b.status,
        b.archived,
        b.order,
      );

  /// Checks the entire graph, independent of query ordering. A changed,
  /// inserted or removed child invalidates the previously observed draft.
  bool matches(TaskDraftSnapshot other) {
    if (!sameTask(task, other.task) ||
        subtasks.length != other.subtasks.length ||
        subtasks.map((child) => child.id).toSet().length != subtasks.length) {
      return false;
    }
    final children = {for (final child in other.subtasks) child.id: child};
    return children.length == subtasks.length &&
        subtasks.every((child) {
          final current = children[child.id];
          return current != null && sameChild(child, current);
        });
  }
}

/// Production editing authority with consistent reads and transactional
/// optimistic snapshot comparison. An optional route guard can permanently
/// revoke work even when the same local owner returns.
abstract interface class CheckedTaskEditor implements TaskEditor {
  /// Reads the task and full child collection in one owner-scoped transaction.
  EResultFuture<TaskDraftSnapshot> loadDraft(String id);

  /// Saves only against [expected], the snapshot originally shown to the user.
  /// New tasks require a null baseline. Existing tasks require a matching
  /// baseline. [current] is checked before work and before commit; a revoked
  /// route cannot authorize an uncommitted mutation.
  EResultFuture<void> saveChecked(
    TaskEntity task,
    List<SubtaskEntity> subtasks, {
    required TaskDraftSnapshot? expected,
    bool Function()? current,
  });
}
