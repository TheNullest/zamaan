// Repository-injected get scheduled day times for task operation. Delegates storage/failures
// through contracts without resolving dependencies.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/scheduled_day_time.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule/scheduled_day_time_repository.dart';
import 'package:zamaan/shared/domain/use_cases/base_use_case.dart';

/// Retrieves scheduled day-time patterns for a specific task.
class GetScheduledDayTimesForTaskUseCase
    extends
        UseCaseWithParams<
          ScheduledDayTimeRepository,
          List<ScheduledDayTimeEntity>,
          String
        > {
  /// Creates GetScheduledDayTimesForTaskUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  GetScheduledDayTimesForTaskUseCase(super.repository);

  /// Executes the use case through its injected contract and returns its asynchronous
  /// success/failure result.
  @override
  EResultFuture<List<ScheduledDayTimeEntity>> call(String params) async =>
      repository.getByTaskId(params);
}
