// Repository-injected create operation. Delegates storage/failures through contracts without
// resolving dependencies.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/shared/domain/repositories/base_repository.dart';
import 'package:zamaan/shared/domain/use_cases/base_use_case.dart';

/// Repository-injected create operation. Delegates storage/failures through contracts
/// without resolving dependencies.
abstract class CreateUseCase<Repo extends BaseRepository<Entity>, Entity>
    extends UseCaseWithParams<Repo, String, Entity> {
  /// Creates CreateUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  CreateUseCase(super.repository);

  /// Executes the use case through its injected contract and returns its asynchronous
  /// success/failure result.
  @override
  EResultFuture<String> call(Entity params) async => repository.create(params);
}
