// Repository-injected get scheduled intervals for task operation. Delegates storage/failures
// through contracts without resolving dependencies.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/scheduled_interval.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule/scheduled_interval_repository.dart';
import 'package:zamaan/shared/domain/use_cases/base_use_case.dart';

/// Retrieves scheduled intervals for a specific task.
class GetScheduledIntervalsForTaskUseCase
    extends
        UseCaseWithParams<
          ScheduledIntervalRepository,
          List<ScheduledIntervalEntity>,
          String
        > {
  /// Creates GetScheduledIntervalsForTaskUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  GetScheduledIntervalsForTaskUseCase(super.repository);

  /// Executes the use case through its injected contract and returns its asynchronous
  /// success/failure result.
  @override
  EResultFuture<List<ScheduledIntervalEntity>> call(String params) async =>
      repository.getByTaskId(params);
}
