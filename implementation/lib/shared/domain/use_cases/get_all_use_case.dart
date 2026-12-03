// Repository-injected get all operation. Delegates storage/failures through contracts
// without resolving dependencies.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/shared/domain/repositories/base_repository.dart';
import 'package:zamaan/shared/domain/use_cases/base_use_case.dart';

/// Repository-injected get all operation. Delegates storage/failures through contracts
/// without resolving dependencies.
abstract class GetAllUseCase<Repo extends BaseRepository<Entity>, Entity>
    extends UseCaseWithoutParams<Repo, List<Entity>> {
  /// Creates GetAllUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  GetAllUseCase(super.repository);

  /// Executes the use case through its injected contract and returns its asynchronous
  /// success/failure result.
  @override
  EResultFuture<List<Entity>> call() async => repository.get();
}
