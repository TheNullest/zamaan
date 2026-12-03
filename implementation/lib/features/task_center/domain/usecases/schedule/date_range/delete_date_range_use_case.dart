// Repository-injected delete date range operation. Delegates storage/failures through
// contracts without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/repositories/schedule/date_range_repository.dart';
import 'package:zamaan/shared/domain/use_cases/delete_use_case.dart';

/// Deletes a date range definition.
class DeleteDateRangeUseCase extends DeleteUseCase<DateRangeRepository> {
  /// Creates DeleteDateRangeUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  DeleteDateRangeUseCase(super.repository);
}
