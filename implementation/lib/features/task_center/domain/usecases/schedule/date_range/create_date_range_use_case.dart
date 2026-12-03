// Repository-injected create date range operation. Delegates storage/failures through
// contracts without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/entities/date_time_ranges/date_range.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule/date_range_repository.dart';
import 'package:zamaan/shared/domain/use_cases/create_use_case.dart';

/// Creates a new date range definition.
class CreateDateRangeUseCase
    extends CreateUseCase<DateRangeRepository, DateRangeEntity> {
  /// Creates CreateDateRangeUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  CreateDateRangeUseCase(super.repository);
}
