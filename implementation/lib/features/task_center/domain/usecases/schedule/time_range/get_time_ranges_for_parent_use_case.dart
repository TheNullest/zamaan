// Repository-injected get time ranges for parent operation. Delegates storage/failures
// through contracts without resolving dependencies.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/date_time_ranges/time_range.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule/time_range_repository.dart';
import 'package:zamaan/shared/domain/use_cases/base_use_case.dart';

/// Retrieves time ranges for a specific parent entity.
class GetTimeRangesForParentUseCase
    extends
        UseCaseWithParams<TimeRangeRepository, List<TimeRangeEntity>, String> {
  /// Creates GetTimeRangesForParentUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  GetTimeRangesForParentUseCase(super.repository);

  /// Executes the use case through its injected contract and returns its asynchronous
  /// success/failure result.
  @override
  EResultFuture<List<TimeRangeEntity>> call(String params) async =>
      repository.getByParentId(params);
}
