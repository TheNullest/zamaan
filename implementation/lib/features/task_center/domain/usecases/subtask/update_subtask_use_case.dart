// Repository-injected update subtask operation. Delegates storage/failures through contracts
// without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/subtask_repository.dart';
import 'package:zamaan/shared/domain/use_cases/update_use_case.dart';

/// Updates an existing subtask.
class UpdateSubtaskUseCase
    extends UpdateUseCase<SubtaskEntity, SubtaskRepository> {
  /// Creates UpdateSubtaskUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  UpdateSubtaskUseCase(super.repository);
}
