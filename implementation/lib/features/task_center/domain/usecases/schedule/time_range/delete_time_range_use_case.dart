// Repository-injected delete time range operation. Delegates storage/failures through
// contracts without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/repositories/schedule/time_range_repository.dart';
import 'package:zamaan/shared/domain/use_cases/delete_use_case.dart';

/// Deletes a time range definition.
class DeleteTimeRangeUseCase extends DeleteUseCase<TimeRangeRepository> {
  /// Creates DeleteTimeRangeUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  DeleteTimeRangeUseCase(super.repository);
}
