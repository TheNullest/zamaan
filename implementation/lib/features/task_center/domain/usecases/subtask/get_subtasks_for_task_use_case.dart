import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/subtask_repository.dart';
import 'package:zamaan/shared/domain/use_cases/base_use_case.dart';

/// Returns all subtasks belonging to a given task.
class GetSubtasksForTaskUseCase
    extends UseCaseWithParams<SubtaskRepository, List<SubtaskEntity>, String> {
  GetSubtasksForTaskUseCase(super.repository);

  @override
  EResultFuture<List<SubtaskEntity>> call(String params) async => repository.getByTaskId(params);
}
