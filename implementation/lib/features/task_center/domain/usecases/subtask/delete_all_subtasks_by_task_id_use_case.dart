// Repository-injected delete all subtasks by task id operation. Delegates storage/failures
// through contracts without resolving dependencies.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/subtask_repository.dart';
import 'package:zamaan/shared/domain/use_cases/base_use_case.dart';

/// Repository-injected delete all subtasks by task id operation. Delegates
/// storage/failures through contracts without resolving dependencies.
class DeleteAllSubtasksByTaskIdUseCase
    extends UseCaseWithParams<SubtaskRepository, void, String> {
  /// Creates DeleteAllSubtasksByTaskIdUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  DeleteAllSubtasksByTaskIdUseCase(super.repository);

  /// Executes the use case through its injected contract and returns its asynchronous
  /// success/failure result.
  @override
  EResultFutureVoid call(String taskId) async =>
      repository.deleteAllByTaskId(taskId);
}
