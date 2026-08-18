import 'package:zamaan/shared/data/mappers/local_only_data_mapper.dart';
import 'package:zamaan/features/task_center/domain/entities/date_time_ranges/date_range.dart';
import 'package:zamaan/features/task_center/data/models/local/schedule/date_range_hive_model.dart';

class DateRangeMapper extends LocalOnlyDataMapper<DateRangeEntity, DateRangeHiveModel> {
  @override
  DateRangeHiveModel toLocalModel(DateRangeEntity entity) => DateRangeHiveModel(
    id: entity.id,
    createdAt: entity.createdAt,
    ownerId: entity.userId,
    parentId: entity.parentId,
    startDate: entity.startDate,
    endDate: entity.endDate,
    updatedAt: entity.updatedAt,
    description: entity.description,
    order: entity.order,
    sharedWithUserIds: const [],
  );

  @override
  DateRangeEntity toEntityFromLocal(DateRangeHiveModel model) => DateRangeEntity(
    id: model.id,
    userId: model.ownerId,
    createdAt: model.createdAt,
    parentId: model.parentId,
    startDate: model.startDate,
    endDate: model.endDate,
    description: model.description,
    updatedAt: model.updatedAt,
    order: model.order,
  );
}
