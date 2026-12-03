// Repository-injected delete scheduled interval operation. Delegates storage/failures
// through contracts without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/repositories/schedule/scheduled_interval_repository.dart';
import 'package:zamaan/shared/domain/use_cases/delete_use_case.dart';

/// Deletes a scheduled interval definition.
class DeleteScheduledIntervalUseCase
    extends DeleteUseCase<ScheduledIntervalRepository> {
  /// Creates DeleteScheduledIntervalUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  DeleteScheduledIntervalUseCase(super.repository);
}
