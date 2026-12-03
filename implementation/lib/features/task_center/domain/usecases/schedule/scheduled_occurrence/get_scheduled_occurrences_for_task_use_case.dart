// Repository-injected get scheduled occurrences for task operation. Delegates
// storage/failures through contracts without resolving dependencies.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/scheduled_occurrence.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule/scheduled_occurrence_repository.dart';
import 'package:zamaan/shared/domain/use_cases/base_use_case.dart';

/// Retrieves scheduled occurrences for a specific task.
class GetScheduledOccurrencesForTaskUseCase
    extends
        UseCaseWithParams<
          ScheduledOccurrenceRepository,
          List<ScheduledOccurrenceEntity>,
          String
        > {
  /// Creates GetScheduledOccurrencesForTaskUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  GetScheduledOccurrencesForTaskUseCase(super.repository);

  /// Executes the use case through its injected contract and returns its asynchronous
  /// success/failure result.
  @override
  EResultFuture<List<ScheduledOccurrenceEntity>> call(String params) async =>
      repository.getByTaskId(params);
}
