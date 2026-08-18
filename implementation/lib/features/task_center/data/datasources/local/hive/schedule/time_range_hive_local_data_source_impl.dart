import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/datasources/local/bases/schedule/time_range_local_data_source.dart';
import 'package:zamaan/features/task_center/data/models/local/schedule/time_range_hive_model.dart';
import 'package:zamaan/shared/data/datasources/local/base_hive_local_data_source_impl.dart';

class TimeRangeHiveLocalDataSourceImpl extends BaseHiveLocalDataSourceImpl<TimeRangeHiveModel>
    implements TimeRangeLocalDataSource<TimeRangeHiveModel> {
  TimeRangeHiveLocalDataSourceImpl({required super.box});

  @override
  EResultFuture<List<TimeRangeHiveModel>> getByParentId({
    required String parentId,
    required String userId,
  }) => queryOwned(userId: userId, where: (model) => model.parentId == parentId);
}
