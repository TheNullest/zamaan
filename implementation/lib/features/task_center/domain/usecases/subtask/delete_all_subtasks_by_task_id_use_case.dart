import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/subtask_repository.dart';
import 'package:zamaan/shared/domain/use_cases/base_use_case.dart';

class DeleteAllSubtasksByTaskIdUseCase extends UseCaseWithParams<SubtaskRepository, void, String> {
  DeleteAllSubtasksByTaskIdUseCase(super.repository);

  @override
  EResultFutureVoid call(String taskId) async => repository.deleteAllByTaskId(taskId);
}
