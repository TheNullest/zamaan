import 'package:dartz/dartz.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/datasources/local/bases/task/task_local_data_source.dart';
import 'package:zamaan/features/task_center/data/models/local/task/task_hive_model.dart';
import 'package:zamaan/shared/data/datasources/local/base_hive_local_data_source_impl.dart';
import 'package:zamaan/shared/domain/enums/enums.dart';

/// Hive implementation of [TaskLocalDataSource].
///
/// Inherits all base CRUD methods from [BaseHiveLocalDataSourceImpl].
/// Only task‑specific query methods are implemented here.
class TaskHiveLocalDataSourceImpl extends BaseHiveLocalDataSourceImpl<TaskHiveModel>
    implements TaskLocalDataSource<TaskHiveModel> {
  TaskHiveLocalDataSourceImpl({required super.box});

  @override
  EResultFuture<List<TaskHiveModel>> getByStatus({
    required TaskStatus status,
    required String userId,
  }) => queryOwned(userId: userId, where: (model) => model.taskStatus == status);

  @override
  EResultFuture<List<TaskHiveModel>> getByPriority({
    required Priority priority,
    required String userId,
  }) => queryOwned(userId: userId, where: (model) => model.priority == priority);

  @override
  EResultFuture<List<TaskHiveModel>> getByCategory({
    required String categoryId,
    required String userId,
  }) => queryOwned(userId: userId, where: (model) => model.categoryIds.contains(categoryId));

  @override
  EResultFuture<List<TaskHiveModel>> getByTag({required String tagId, required String userId}) =>
      queryOwned(userId: userId, where: (model) => model.fixedTagIds.contains(tagId));

  @override
  EResultFuture<List<TaskHiveModel>> getByProject({
    required String projectId,
    required String userId,
  }) async {
    // Note: TaskHiveModel does not have a projectId field in the current schema.
    // If added, filter here. For now, return empty list.
    return Right([]);
  }

  @override
  EResultFuture<List<TaskHiveModel>> getArchived({required String userId}) =>
      queryOwned(userId: userId, where: (model) => model.archived);

  @override
  EResultFuture<List<TaskHiveModel>> search({required String query, required String userId}) {
    final lowerQuery = query.toLowerCase();
    return queryOwned(
      userId: userId,
      where: (model) =>
          model.title.toLowerCase().contains(lowerQuery) ||
          (model.description?.toLowerCase().contains(lowerQuery) ?? false),
    );
  }

  @override
  EResultFuture<List<TaskHiveModel>> getOverdue({
    required DateTime now,
    required String userId,
  }) async {
    // Note: TaskHiveModel does not have a dueDate field. Add logic when available.
    return Right([]);
  }
}
