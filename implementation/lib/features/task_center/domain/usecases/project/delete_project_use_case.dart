// Repository-injected delete project operation. Delegates storage/failures through contracts
// without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/repositories/project_repository.dart';
import 'package:zamaan/shared/domain/use_cases/delete_use_case.dart';

/// Deletes a project by ID.
class DeleteprojectUseCase extends DeleteUseCase<ProjectRepository> {
  /// Creates DeleteprojectUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  DeleteprojectUseCase(super.repository);
}
