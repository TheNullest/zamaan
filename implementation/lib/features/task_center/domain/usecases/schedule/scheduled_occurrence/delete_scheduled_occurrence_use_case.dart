// Repository-injected delete scheduled occurrence operation. Delegates storage/failures
// through contracts without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/repositories/schedule/scheduled_occurrence_repository.dart';
import 'package:zamaan/shared/domain/use_cases/delete_use_case.dart';

/// Deletes a scheduled occurrence entry.
class DeleteScheduledOccurrenceUseCase
    extends DeleteUseCase<ScheduledOccurrenceRepository> {
  /// Creates DeleteScheduledOccurrenceUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  DeleteScheduledOccurrenceUseCase(super.repository);
}
