// Repository-injected create schedule constraints operation. Delegates storage/failures
// through contracts without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_constraints.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule/schedule_constraints_repository.dart';
import 'package:zamaan/shared/domain/use_cases/create_use_case.dart';

/// Creates a new schedule constraints definition.
class CreateScheduleConstraintsUseCase
    extends
        CreateUseCase<
          ScheduleConstraintsRepository,
          ScheduleConstraintsEntity
        > {
  /// Creates CreateScheduleConstraintsUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  CreateScheduleConstraintsUseCase(super.repository);
}
