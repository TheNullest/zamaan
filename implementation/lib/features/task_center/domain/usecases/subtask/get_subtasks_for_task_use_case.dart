// Repository-injected get subtasks for task operation. Delegates storage/failures through
// contracts without resolving dependencies.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/subtask_repository.dart';
import 'package:zamaan/shared/domain/use_cases/base_use_case.dart';

/// Returns all subtasks belonging to a given task.
class GetSubtasksForTaskUseCase
    extends UseCaseWithParams<SubtaskRepository, List<SubtaskEntity>, String> {
  /// Creates GetSubtasksForTaskUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  GetSubtasksForTaskUseCase(super.repository);

  /// Executes the use case through its injected contract and returns its asynchronous
  /// success/failure result.
  @override
  EResultFuture<List<SubtaskEntity>> call(String params) async =>
      repository.getByTaskId(params);
}
