import 'package:zamaan/features/task_center/data/models/local/project_hive_model.dart';
import 'package:zamaan/features/task_center/domain/entities/project.dart';
import 'package:zamaan/shared/data/mappers/base_data_mapper.dart';

class ProjectMapper extends BaseDataMapper<ProjectEntity, ProjectHiveModel, void> {
  @override
  ProjectHiveModel toLocalModel(ProjectEntity entity) => ProjectHiveModel(
    id: entity.id,
    createdAt: entity.createdAt,
    ownerId: entity.userId,
    taskIds: entity.taskIds,
    title: entity.title,
    colorCode: entity.colorCode,
    iconCode: entity.iconCode,
    archived: entity.archived,
    updatedAt: entity.updatedAt,
    description: entity.description,
    order: entity.order,
    sharedWithUserIds: const [],
  );

  @override
  void toRemoteModel(ProjectEntity entity) {}

  @override
  ProjectEntity toEntityFromLocal(ProjectHiveModel model) => ProjectEntity(
    id: model.id,
    userId: model.ownerId,
    createdAt: model.createdAt,
    title: model.title,
    colorCode: model.colorCode,
    iconCode: model.iconCode,
    archived: model.archived,
    description: model.description,
    updatedAt: model.updatedAt,
    order: model.order,
    taskIds: model.taskIds,
  );

  @override
  ProjectEntity toEntityFromRemote(void remote) => throw UnimplementedError();
}
