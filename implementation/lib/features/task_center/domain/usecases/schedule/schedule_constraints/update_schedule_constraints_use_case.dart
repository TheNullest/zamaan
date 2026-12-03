// Repository-injected update schedule constraints operation. Delegates storage/failures
// through contracts without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_constraints.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule/schedule_constraints_repository.dart';
import 'package:zamaan/shared/domain/use_cases/update_use_case.dart';

/// Updates an existing schedule constraints definition.
class UpdateScheduleConstraintsUseCase
    extends
        UpdateUseCase<
          ScheduleConstraintsEntity,
          ScheduleConstraintsRepository
        > {
  /// Creates UpdateScheduleConstraintsUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  UpdateScheduleConstraintsUseCase(super.repository);
}
