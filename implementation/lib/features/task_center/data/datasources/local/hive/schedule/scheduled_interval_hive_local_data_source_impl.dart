import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/datasources/local/bases/schedule/scheduled_interval_local_data_source.dart';
import 'package:zamaan/features/task_center/data/models/local/schedule/scheduled_interval_hive_model.dart';
import 'package:zamaan/shared/data/datasources/local/base_hive_local_data_source_impl.dart';

class ScheduledIntervalHiveLocalDataSourceImpl
    extends BaseHiveLocalDataSourceImpl<ScheduledIntervalHiveModel>
    implements ScheduledIntervalLocalDataSource<ScheduledIntervalHiveModel> {
  ScheduledIntervalHiveLocalDataSourceImpl({required super.box});

  @override
  EResultFuture<List<ScheduledIntervalHiveModel>> getByTaskId({
    required String taskId,
    required String userId,
  }) => queryOwned(userId: userId, where: (model) => model.taskId == taskId);
}
