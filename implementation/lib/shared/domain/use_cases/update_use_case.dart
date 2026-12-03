// Repository-injected update operation. Delegates storage/failures through contracts without
// resolving dependencies.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/shared/domain/repositories/base_repository.dart';
import 'package:zamaan/shared/domain/use_cases/base_use_case.dart';

/// Repository-injected update operation. Delegates storage/failures through contracts
/// without resolving dependencies.
abstract class UpdateUseCase<Entity, Repo extends BaseRepository<Entity>>
    extends UseCaseWithParams<Repo, void, Entity> {
  /// Creates UpdateUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  UpdateUseCase(super.repository);

  /// Executes the use case through its injected contract and returns its asynchronous
  /// success/failure result.
  @override
  EResultFutureVoid call(Entity entity) async => repository.update(entity);
}
