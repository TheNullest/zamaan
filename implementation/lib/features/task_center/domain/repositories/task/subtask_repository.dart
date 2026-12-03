import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';
import 'package:zamaan/shared/domain/enums/enums.dart';

import 'package:zamaan/shared/domain/repositories/base_repository.dart';

/// Repository for [SubtaskEntity] operations.
abstract class SubtaskRepository extends BaseRepository<SubtaskEntity> {
  /// Retrieves all subtasks belonging to a parent [taskId].
  EResultFuture<List<SubtaskEntity>> getByTaskId(String taskId);

  /// Retrieves subtasks with a specific [status].
  EResultFuture<List<SubtaskEntity>> getByStatus(TaskStatus status);

  /// Retrieves all completed subtasks (shorthand).
  EResultFuture<List<SubtaskEntity>> getCompletedsubtasks();

  /// Retrieves subtasks with a specific [priority].
  EResultFuture<List<SubtaskEntity>> getByPriority(Priority priority);

  EResultFutureVoid deleteAllByTaskId(String taskId);
}
