import 'package:zamaan/features/task_center/domain/entities/project.dart';
import 'package:zamaan/features/task_center/domain/repositories/project_repository.dart';
import 'package:zamaan/shared/domain/use_cases/update_use_case.dart';

/// Updates an existing project.
class UpdateprojectUseCase extends UpdateUseCase<ProjectEntity, ProjectRepository> {
  UpdateprojectUseCase(super.repository);
}
