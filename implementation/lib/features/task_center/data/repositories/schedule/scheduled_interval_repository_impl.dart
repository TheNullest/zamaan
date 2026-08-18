import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/datasources/local/bases/schedule/scheduled_interval_local_data_source.dart';
import 'package:zamaan/features/task_center/data/models/local/schedule/scheduled_interval_hive_model.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/scheduled_interval.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule/scheduled_interval_repository.dart';
import 'package:zamaan/shared/data/repositories/base_owned_repository_impl.dart';
import 'package:zamaan/shared/domain/enums/entity_type.dart';

class ScheduledIntervalRepositoryImpl
    extends
        BaseOwnedRepositoryImpl<
          ScheduledIntervalEntity,
          ScheduledIntervalHiveModel,
          ScheduledIntervalLocalDataSource<ScheduledIntervalHiveModel>
        >
    implements ScheduledIntervalRepository {
  ScheduledIntervalRepositoryImpl({
    required super.localDataSource,
    required super.dataMapper,
    required super.currentUserProvider,
  }) : super(entityType: EntityType.schedule);

  @override
  EResultFuture<List<ScheduledIntervalEntity>> getByTaskId(String taskId) => queryEntities(
    (userId) => localDataSource.getByTaskId(taskId: taskId, userId: userId),
    errorMessage: 'Failed to get scheduled intervals by task ID',
  );
}
