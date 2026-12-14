// Checked organization commands; the domain depends on neither Drift nor UI.
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/shared/domain/entities/base_owned_entity.dart';

/// Commands for a route that retains the exact record originally observed.
/// A failed observation or revoked authority must not change stored data.
abstract interface class OrganizationEditor<T extends BaseOwnedEntity> {
  /// Creates [entity] only while the captured route [current] is authorized.
  EResultFuture<String> createChecked(
    T entity, {
    required bool Function() current,
  });

  /// Updates [edited] only if [expected] still matches the owned stored row.
  /// The caller must pass the original observation, not a freshly read token.
  EResultFuture<void> updateChecked(
    T expected,
    T edited, {
    required bool Function() current,
  });

  /// Deletes the exact [expected] observation, retaining existing assignment
  /// and foreign-key restrictions. [current] must remain true until commit.
  EResultFuture<void> deleteChecked(
    T expected, {
    required bool Function() current,
  });
}
