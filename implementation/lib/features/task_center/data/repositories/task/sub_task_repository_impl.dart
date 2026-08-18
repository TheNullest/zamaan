import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/datasources/local/bases/task/sub_task_local_data_source.dart';
import 'package:zamaan/features/task_center/data/models/local/task/sub_task_hive_model.dart';
import 'package:zamaan/features/task_center/domain/entities/task/sub_task.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/sub_task_repository.dart';
import 'package:zamaan/shared/data/repositories/base_owned_repository_impl.dart';
import 'package:zamaan/shared/domain/enums/entity_type.dart';
import 'package:zamaan/shared/domain/enums/enums.dart';

class SubTaskRepositoryImpl
    extends
        BaseOwnedRepositoryImpl<
          SubTaskEntity,
          SubTaskHiveModel,
          SubTaskLocalDataSource<SubTaskHiveModel>
        >
    implements SubTaskRepository {
  SubTaskRepositoryImpl({
    required super.localDataSource,
    required super.dataMapper,
    required super.currentUserProvider,
  }) : super(entityType: EntityType.subTask);

  @override
  EResultFuture<List<SubTaskEntity>> getByTaskId(String taskId) => queryEntities(
    (userId) => localDataSource.getByTaskId(taskId: taskId, userId: userId),
    errorMessage: 'Failed to get subtasks by task ID',
  );

  @override
  EResultFuture<List<SubTaskEntity>> getByPriority(Priority priority) => queryEntities(
    (userId) => localDataSource.getByPriority(priority: priority, userId: userId),
    errorMessage: 'Failed to get subtasks by priority',
  );

  @override
  EResultFuture<List<SubTaskEntity>> getByStatus(TaskStatus status) => queryEntities(
    (userId) => localDataSource.getByStatus(status: status, userId: userId),
    errorMessage: 'Failed to get subtasks by status',
  );

  @override
  EResultFuture<List<SubTaskEntity>> getCompletedSubTasks() => getByStatus(TaskStatus.done);
}
