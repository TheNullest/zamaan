import 'package:zamaan/features/task_center/domain/entities/project.dart';
import 'package:zamaan/features/task_center/domain/repositories/project_repository.dart';
import 'package:zamaan/shared/domain/use_cases/create_use_case.dart';

/// Creates a new project and returns its generated ID.
class CreateProjectUseCase extends CreateUseCase<ProjectRepository, ProjectEntity> {
  CreateProjectUseCase(super.repository);
}
