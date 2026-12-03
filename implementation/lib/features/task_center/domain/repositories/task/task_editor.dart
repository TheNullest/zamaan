// Pure contract for task editor operations. Implementations own storage/integrity; legacy
// contracts may remain unregistered.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';

/// One transaction for a task draft and its explicitly retained children.
abstract interface class TaskEditor {
  /// Persists the requested draft/command before reporting success; failed writes preserve
  /// existing data.
  ///
  /// [subtasks]: Child drafts; project/category context remains on their parent.
  EResultFuture<void> save(TaskEntity task, List<SubtaskEntity> subtasks);

  /// Observes committed task/tag/time changes and assembles consistent task snapshots.
  Stream<List<TaskEntity>> watchTasks();
}
