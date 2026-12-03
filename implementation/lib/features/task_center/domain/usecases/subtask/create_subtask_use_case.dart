// Repository-injected create subtask operation. Delegates storage/failures through contracts
// without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/subtask_repository.dart';
import 'package:zamaan/shared/domain/use_cases/create_use_case.dart';

/// Creates a new subtask and returns its generated ID.
class CreateSubtaskUseCase
    extends CreateUseCase<SubtaskRepository, SubtaskEntity> {
  /// Creates CreateSubtaskUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  CreateSubtaskUseCase(super.repository);
}
