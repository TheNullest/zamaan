// Repository-injected delete subtask operation. Delegates storage/failures through contracts
// without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/repositories/task/subtask_repository.dart';
import 'package:zamaan/shared/domain/use_cases/delete_use_case.dart';

/// Deletes a subtask by ID.
class DeleteSubtaskUseCase extends DeleteUseCase<SubtaskRepository> {
  /// Creates DeleteSubtaskUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  DeleteSubtaskUseCase(super.repository);
}
