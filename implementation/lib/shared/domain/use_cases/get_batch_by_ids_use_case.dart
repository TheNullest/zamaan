// Repository-injected get batch by ids operation. Delegates storage/failures through
// contracts without resolving dependencies.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/shared/domain/repositories/base_repository.dart';
import 'package:zamaan/shared/domain/use_cases/base_use_case.dart';

/// Repository-injected get batch by ids operation. Delegates storage/failures through
/// contracts without resolving dependencies.
abstract class GetBatchByIdsUseCase<Repo extends BaseRepository<Entity>, Entity>
    extends UseCaseWithParams<Repo, List<Entity?>, List<String>> {
  /// Creates GetBatchByIdsUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  GetBatchByIdsUseCase(super.repository);

  /// Executes the use case through its injected contract and returns its asynchronous
  /// success/failure result.
  @override
  EResultFuture<List<Entity>> call(List<String> params) async =>
      repository.getByIds(params);
}
