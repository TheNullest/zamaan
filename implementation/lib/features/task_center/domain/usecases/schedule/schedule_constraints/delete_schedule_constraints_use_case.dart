// Repository-injected delete schedule constraints operation. Delegates storage/failures
// through contracts without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/repositories/schedule/schedule_constraints_repository.dart';
import 'package:zamaan/shared/domain/use_cases/delete_use_case.dart';

/// Deletes a schedule constraints definition.
class DeleteScheduleConstraintsUseCase
    extends DeleteUseCase<ScheduleConstraintsRepository> {
  /// Creates DeleteScheduleConstraintsUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  DeleteScheduleConstraintsUseCase(super.repository);
}
