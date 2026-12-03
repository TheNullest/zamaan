// Repository-injected get schedule constraints for task operation. Delegates
// storage/failures through contracts without resolving dependencies.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_constraints.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule/schedule_constraints_repository.dart';
import 'package:zamaan/shared/domain/use_cases/base_use_case.dart';

/// Retrieves schedule constraints for a specific task.
class GetScheduleConstraintsForTaskUseCase
    extends
        UseCaseWithParams<
          ScheduleConstraintsRepository,
          List<ScheduleConstraintsEntity>,
          String
        > {
  /// Creates GetScheduleConstraintsForTaskUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  GetScheduleConstraintsForTaskUseCase(super.repository);

  /// Executes the use case through its injected contract and returns its asynchronous
  /// success/failure result.
  @override
  EResultFuture<List<ScheduleConstraintsEntity>> call(String params) async =>
      repository.getByTaskId(params);
}
