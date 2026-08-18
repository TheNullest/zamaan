import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/datasources/local/bases/schedule/scheduled_day_time_local_data_source.dart';
import 'package:zamaan/features/task_center/data/models/local/schedule/scheduled_day_time_hive_model.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/scheduled_day_time.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule/scheduled_day_time_repository.dart';
import 'package:zamaan/shared/data/repositories/base_owned_repository_impl.dart';
import 'package:zamaan/shared/domain/enums/entity_type.dart';

class ScheduledDayTimeRepositoryImpl
    extends
        BaseOwnedRepositoryImpl<
          ScheduledDayTimeEntity,
          ScheduledDayTimeHiveModel,
          ScheduledDayTimeLocalDataSource<ScheduledDayTimeHiveModel>
        >
    implements ScheduledDayTimeRepository {
  ScheduledDayTimeRepositoryImpl({
    required super.localDataSource,
    required super.dataMapper,
    required super.currentUserProvider,
  }) : super(entityType: EntityType.schedule);

  @override
  EResultFuture<List<ScheduledDayTimeEntity>> getByTaskId(String taskId) => queryEntities(
    (userId) => localDataSource.getByTaskId(taskId: taskId, userId: userId),
    errorMessage: 'Failed to get scheduled day times by task ID',
  );
}
