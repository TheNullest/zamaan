// Repository-injected get task by id operation. Delegates storage/failures through contracts
// without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_repository.dart';
import 'package:zamaan/shared/domain/use_cases/get_by_id_use_case.dart';

/// Returns a single task by its ID.
class GetTaskByIdUseCase extends GetByIdUseCase<TaskRepository, TaskEntity> {
  /// Creates GetTaskByIdUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  GetTaskByIdUseCase(super.repository);
}
