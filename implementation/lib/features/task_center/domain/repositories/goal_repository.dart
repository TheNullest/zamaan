// Pure contract for goal operations. Implementations own storage/integrity; legacy contracts
// may remain unregistered.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/goal.dart';
import 'package:zamaan/shared/domain/enums/reference_type.dart';
import 'package:zamaan/shared/domain/repositories/base_repository.dart';

/// Contract for goal storage/queries. Implementations enforce ownership without leaking
/// database rows.
abstract class GoalRepository extends BaseRepository<GoalEntity> {
  /// Returns owner-scoped by reference matches without mutating tasks or inferring
  /// scheduling policy.
  EResultFuture<List<GoalEntity>> getByReference({
    required String refId,
    required ReferenceType refType,
  });
}
