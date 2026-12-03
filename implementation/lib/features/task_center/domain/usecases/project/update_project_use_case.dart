// Repository-injected update project operation. Delegates storage/failures through contracts
// without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/entities/project.dart';
import 'package:zamaan/features/task_center/domain/repositories/project_repository.dart';
import 'package:zamaan/shared/domain/use_cases/update_use_case.dart';

/// Updates an existing project.
class UpdateprojectUseCase
    extends UpdateUseCase<ProjectEntity, ProjectRepository> {
  /// Creates UpdateprojectUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  UpdateprojectUseCase(super.repository);
}
