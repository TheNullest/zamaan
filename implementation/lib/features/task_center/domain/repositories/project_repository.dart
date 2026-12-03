import 'package:zamaan/features/task_center/domain/entities/project.dart';
import 'package:zamaan/shared/domain/repositories/base_repository.dart';

abstract class ProjectRepository extends BaseRepository<ProjectEntity> {
  Stream<List<ProjectEntity>> watch();
}
