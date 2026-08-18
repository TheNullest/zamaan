import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/datasources/local/bases/task/task_local_data_source.dart';
import 'package:zamaan/features/task_center/data/models/local/task/task_hive_model.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_repository.dart';
import 'package:zamaan/shared/domain/enums/enums.dart';
import 'package:zamaan/shared/domain/enums/entity_type.dart';
import 'package:zamaan/shared/data/repositories/base_owned_repository_impl.dart';

class TaskRepositoryImpl
    extends BaseOwnedRepositoryImpl<TaskEntity, TaskHiveModel, TaskLocalDataSource<TaskHiveModel>>
    implements TaskRepository {
  TaskRepositoryImpl({
    required super.localDataSource,
    required super.dataMapper,
    required super.currentUserProvider,
  }) : super(entityType: EntityType.task);

  // ----------------------------------------------------------------------
  // Additional query methods
  // ----------------------------------------------------------------------

  @override
  EResultFuture<List<TaskEntity>> getByStatus(TaskStatus status) => queryEntities(
    (userId) => localDataSource.getByStatus(status: status, userId: userId),
    errorMessage: 'Failed to get tasks by status',
  );

  @override
  EResultFuture<List<TaskEntity>> getCompletedTasks() => getByStatus(TaskStatus.done);

  @override
  EResultFuture<List<TaskEntity>> getByPriority(Priority priority) => queryEntities(
    (userId) => localDataSource.getByPriority(priority: priority, userId: userId),
    errorMessage: 'Failed to get tasks by priority',
  );

  @override
  EResultFuture<List<TaskEntity>> getByCategory(String categoryId) => queryEntities(
    (userId) => localDataSource.getByCategory(categoryId: categoryId, userId: userId),
    errorMessage: 'Failed to get tasks by category',
  );

  @override
  EResultFuture<List<TaskEntity>> getByTag(String tagId) => queryEntities(
    (userId) => localDataSource.getByTag(tagId: tagId, userId: userId),
    errorMessage: 'Failed to get tasks by tag',
  );

  @override
  EResultFuture<List<TaskEntity>> getByProject(String projectId) => queryEntities(
    (userId) => localDataSource.getByProject(projectId: projectId, userId: userId),
    errorMessage: 'Failed to get tasks by project',
  );

  @override
  EResultFuture<List<TaskEntity>> getArchived() => queryEntities(
    (userId) => localDataSource.getArchived(userId: userId),
    errorMessage: 'Failed to get archived tasks',
  );

  @override
  EResultFuture<List<TaskEntity>> search(String query) => queryEntities(
    (userId) => localDataSource.search(query: query, userId: userId),
    errorMessage: 'Failed to search tasks',
  );

  @override
  EResultFuture<List<TaskEntity>> getOverdue() => queryEntities(
    (userId) => localDataSource.getOverdue(now: DateTime.now(), userId: userId),
    errorMessage: 'Failed to get overdue tasks',
  );
}
