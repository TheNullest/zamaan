// Repository-injected delete scheduled day time operation. Delegates storage/failures
// through contracts without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/repositories/schedule/scheduled_day_time_repository.dart';
import 'package:zamaan/shared/domain/use_cases/delete_use_case.dart';

/// Deletes a scheduled day-time pattern.
class DeleteScheduledDayTimeUseCase
    extends DeleteUseCase<ScheduledDayTimeRepository> {
  /// Creates DeleteScheduledDayTimeUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  DeleteScheduledDayTimeUseCase(super.repository);
}
