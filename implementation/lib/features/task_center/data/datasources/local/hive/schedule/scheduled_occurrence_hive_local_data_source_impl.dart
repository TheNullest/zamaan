import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/datasources/local/bases/schedule/scheduled_occurrence_local_data_source.dart';
import 'package:zamaan/features/task_center/data/models/local/schedule/scheduled_occurrence_hive_model.dart';
import 'package:zamaan/shared/data/datasources/local/base_hive_local_data_source_impl.dart';

class ScheduledOccurrenceHiveLocalDataSourceImpl
    extends BaseHiveLocalDataSourceImpl<ScheduledOccurrenceHiveModel>
    implements ScheduledOccurrenceLocalDataSource<ScheduledOccurrenceHiveModel> {
  ScheduledOccurrenceHiveLocalDataSourceImpl({required super.box});

  @override
  EResultFuture<List<ScheduledOccurrenceHiveModel>> getByTaskId({
    required String taskId,
    required String userId,
  }) => queryOwned(userId: userId, where: (model) => model.taskId == taskId);

  @override
  EResultFuture<List<ScheduledOccurrenceHiveModel>> getByDateRange({
    required DateTime startDate,
    required DateTime endDate,
    required String userId,
  }) => queryOwned(
    userId: userId,
    // Occurrence overlaps the range if its startDateTime is before endDate
    // and its endDateTime is after startDate.
    where: (model) => model.startDateTime.isBefore(endDate) && model.endDateTime.isAfter(startDate),
  );
}
