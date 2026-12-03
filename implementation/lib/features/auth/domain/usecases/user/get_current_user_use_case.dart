// Repository-injected get current user operation. Delegates storage/failures through
// contracts without resolving dependencies.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/features/auth/domain/repositories/user_repository.dart';
import 'package:zamaan/shared/domain/use_cases/base_use_case.dart';

/// Returns the currently loaded user from the local identity provider.
class GetCurrentUserUseCase
    extends UseCaseWithoutParams<UserRepository, UserEntity?> {
  /// Creates GetCurrentUserUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  GetCurrentUserUseCase(super.repository);

  /// Executes the use case through its injected contract and returns its asynchronous
  /// success/failure result.
  @override
  EResultFuture<UserEntity?> call() async => repository.getCurrentUser();
}
