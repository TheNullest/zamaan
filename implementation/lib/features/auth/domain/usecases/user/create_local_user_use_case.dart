import 'package:zamaan/core/utils/to_failure_either.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/features/auth/domain/repositories/user_repository.dart';
import 'package:zamaan/shared/domain/use_cases/base_use_case.dart';

/// Creates or replaces the local current user without requiring remote registration.
class CreateLocalUserUseCase extends UseCaseWithParams<UserRepository, void, UserEntity> {
  CreateLocalUserUseCase(super.repository);

  @override
  EResultFuture<void> call(UserEntity params) async {
    try {
      return await repository.createLocalUser(params);
    } catch (e, st) {
      return toFailureEither<void>(
        e: e,
        stackTrace: st,
        customMessage: 'Failed to create local user',
      );
    }
  }
}
