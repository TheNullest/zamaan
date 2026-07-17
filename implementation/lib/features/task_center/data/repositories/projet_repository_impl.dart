import 'package:zamaan/features/task_center/data/datasources/local/bases/project_local_data_source.dart';
import 'package:zamaan/features/task_center/data/models/local/project_hive_model.dart';
import 'package:zamaan/features/task_center/domain/entities/project.dart';
import 'package:zamaan/features/task_center/domain/repositories/project_repository.dart';
import 'package:zamaan/shared/data/repositories/base_owned_repository_impl.dart';
import 'package:zamaan/shared/domain/enums/entity_type.dart';

class ProjectRepositoryImpl
    extends
        BaseOwnedRepositoryImpl<
          ProjectEntity,
          ProjectHiveModel,
          ProjectLocalDataSource<ProjectHiveModel>
        >
    implements ProjectRepository {
  ProjectRepositoryImpl({
    required super.localDataSource,
    required super.dataMapper,
    required super.currentUserProvider,
  }) : super(entityType: EntityType.project);
}
