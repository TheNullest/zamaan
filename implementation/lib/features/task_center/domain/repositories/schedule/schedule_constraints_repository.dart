// Pure contract for schedule constraints operations. Implementations own storage/integrity;
// legacy contracts may remain unregistered.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_constraints.dart';
import 'package:zamaan/shared/domain/repositories/base_repository.dart';

/// Contract for schedule constraints storage/queries. Implementations enforce ownership
/// without leaking database rows.
abstract class ScheduleConstraintsRepository
    extends BaseRepository<ScheduleConstraintsEntity> {
  /// Returns owner-scoped by task id matches without mutating tasks or inferring
  /// scheduling policy.
  ///
  /// [taskId]: Stable task/parent identity; one subtask has one parent.
  EResultFuture<List<ScheduleConstraintsEntity>> getByTaskId(String taskId);
}
