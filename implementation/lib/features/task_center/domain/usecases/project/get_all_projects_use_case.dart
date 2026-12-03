// Repository-injected get all projects operation. Delegates storage/failures through
// contracts without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/entities/project.dart';
import 'package:zamaan/features/task_center/domain/repositories/project_repository.dart';
import 'package:zamaan/shared/domain/use_cases/get_all_use_case.dart';

/// Returns all projects.
class GetAllprojectsUseCase
    extends GetAllUseCase<ProjectRepository, ProjectEntity> {
  /// Creates GetAllprojectsUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  GetAllprojectsUseCase(super.repository);
}
