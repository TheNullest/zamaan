// Repository-injected delete task operation. Delegates storage/failures through contracts
// without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/repositories/task/task_repository.dart';
import 'package:zamaan/shared/domain/use_cases/delete_use_case.dart';

/// Deletes a task by ID.
class DeleteTaskUseCase extends DeleteUseCase<TaskRepository> {
  /// Creates DeleteTaskUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  DeleteTaskUseCase(super.repository);
}
