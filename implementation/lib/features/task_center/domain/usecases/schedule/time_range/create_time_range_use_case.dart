// Repository-injected create time range operation. Delegates storage/failures through
// contracts without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/entities/date_time_ranges/time_range.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule/time_range_repository.dart';
import 'package:zamaan/shared/domain/use_cases/create_use_case.dart';

/// Creates a new time range definition.
class CreateTimeRangeUseCase
    extends CreateUseCase<TimeRangeRepository, TimeRangeEntity> {
  /// Creates CreateTimeRangeUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  CreateTimeRangeUseCase(super.repository);
}
