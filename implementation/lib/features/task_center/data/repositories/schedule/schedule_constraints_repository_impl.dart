import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/datasources/local/bases/schedule/schedule_constraints_local_data_source.dart';
import 'package:zamaan/features/task_center/data/models/local/schedule/schedule_constraints_hive_model.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_constraints.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule/schedule_constraints_repository.dart';
import 'package:zamaan/shared/data/repositories/base_owned_repository_impl.dart';
import 'package:zamaan/shared/domain/enums/entity_type.dart';

class ScheduleConstraintsRepositoryImpl
    extends
        BaseOwnedRepositoryImpl<
          ScheduleConstraintsEntity,
          ScheduleConstraintsHiveModel,
          ScheduleConstraintsLocalDataSource<ScheduleConstraintsHiveModel>
        >
    implements ScheduleConstraintsRepository {
  ScheduleConstraintsRepositoryImpl({
    required super.localDataSource,
    required super.dataMapper,
    required super.currentUserProvider,
  }) : super(entityType: EntityType.schedule);

  @override
  EResultFuture<List<ScheduleConstraintsEntity>> getByTaskId(String taskId) => queryEntities(
    (userId) => localDataSource.getByTaskId(taskId: taskId, userId: userId),
    errorMessage: 'Failed to get schedule constraints by task ID',
  );
}
