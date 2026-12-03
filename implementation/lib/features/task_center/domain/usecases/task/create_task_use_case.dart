// Repository-injected create task operation. Delegates storage/failures through contracts
// without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_repository.dart';
import 'package:zamaan/shared/domain/use_cases/create_use_case.dart';

/// Creates a new task and returns its generated ID.
class CreateTaskUseCase extends CreateUseCase<TaskRepository, TaskEntity> {
  /// Creates CreateTaskUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  CreateTaskUseCase(super.repository);
}
