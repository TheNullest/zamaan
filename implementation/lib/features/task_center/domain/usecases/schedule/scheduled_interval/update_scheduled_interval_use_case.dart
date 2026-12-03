// Repository-injected update scheduled interval operation. Delegates storage/failures
// through contracts without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/entities/schedule/scheduled_interval.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule/scheduled_interval_repository.dart';
import 'package:zamaan/shared/domain/use_cases/update_use_case.dart';

/// Updates an existing scheduled interval definition.
class UpdateScheduledIntervalUseCase
    extends
        UpdateUseCase<ScheduledIntervalEntity, ScheduledIntervalRepository> {
  /// Creates UpdateScheduledIntervalUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  UpdateScheduledIntervalUseCase(super.repository);
}
