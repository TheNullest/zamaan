import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/shared/domain/entities/base_owned_entity.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

/// Executes one checked organization command. The outer transaction includes
/// observation comparison, the existing mutation and final authority check.
/// Nested repository failures are rethrown, so no successful inner write can
/// survive a rejected outer transaction. The stored selection and cache must
/// agree, and the route guard can revoke even an away-and-back selection.
EResultFuture<T> checkedOrganizationWrite<T>(
  SqlStore sql,
  CurrentUserProvider identity,
  String owner,
  bool Function() current,
  Future<T> Function() action,
) => sql.attempt(
  () => sql.transaction(() async {
    /// Checks authority before work and again after the last mutation.
    Future<void> requireCurrent() async {
      if (owner.isEmpty || identity.userId != owner || !current()) {
        throw StateError('Profile changed. Close and reopen organization.');
      }
      final selected = await sql
          .select(
            'SELECT profile_id FROM local_profile_selection WHERE singleton_id=1',
          )
          .getSingleOrNull();
      if (selected?.read<String>('profile_id') != owner ||
          identity.userId != owner ||
          !current()) {
        throw StateError('Profile changed. Close and reopen organization.');
      }
    }

    await requireCurrent();
    final value = await action();
    await requireCurrent();
    return value;
  }),
);

/// Unwraps the existing repository result inside a transaction. Preserve its
/// sanitized failure and force rollback rather than committing a Left.
Future<T> organizationResult<T>(EResultFuture<T> result) async =>
    (await result).fold((failure) => throw failure, (value) => value);

/// Compares the complete hydrated record, including nullable metadata and
/// timestamps. This is snapshot comparison, not a unique revision counter;
/// identical-value ABA changes cannot always be distinguished.
Future<void> requireOrganizationObservation<T extends BaseOwnedEntity>(
  T expected,
  EResultFuture<T?> lookup,
) async {
  final stored = await organizationResult(lookup);
  if (stored == null || stored != expected) {
    throw StateError(
      'Record changed. Close and reopen it before trying again.',
    );
  }
}
