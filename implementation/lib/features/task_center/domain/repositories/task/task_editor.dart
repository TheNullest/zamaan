import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';

/// One transaction for a task draft and its explicitly retained children.
abstract interface class TaskEditor {
  EResultFuture<void> save(TaskEntity task, List<SubtaskEntity> subtasks);
  Stream<List<TaskEntity>> watchTasks();
}
