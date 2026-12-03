// Repository-injected delete batch operation. Delegates storage/failures through contracts
// without resolving dependencies.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/shared/domain/repositories/base_repository.dart';
import 'package:zamaan/shared/domain/use_cases/base_use_case.dart';

/// Repository-injected delete batch operation. Delegates storage/failures through
/// contracts without resolving dependencies.
abstract class DeleteBatchUseCase<Repo extends BaseRepository>
    extends UseCaseWithParams<Repo, void, List<String>> {
  /// Creates DeleteBatchUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  DeleteBatchUseCase(super.repository);

  /// Executes the use case through its injected contract and returns its asynchronous
  /// success/failure result.
  @override
  EResultFutureVoid call(List<String> params) async =>
      repository.deleteBatch(params);
}
