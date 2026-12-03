// Repository-injected update scheduled occurrence operation. Delegates storage/failures
// through contracts without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/entities/schedule/scheduled_occurrence.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule/scheduled_occurrence_repository.dart';
import 'package:zamaan/shared/domain/use_cases/update_use_case.dart';

/// Updates an existing scheduled occurrence entry.
class UpdateScheduledOccurrenceUseCase
    extends
        UpdateUseCase<
          ScheduledOccurrenceEntity,
          ScheduledOccurrenceRepository
        > {
  /// Creates UpdateScheduledOccurrenceUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  UpdateScheduledOccurrenceUseCase(super.repository);
}
