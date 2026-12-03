// Shared base local mapper utilities limited to the explicit operations below; no remote or
// persistence workflow is implied.
//
import 'package:zamaan/shared/domain/entities/base_entity.dart';

/// Shared base local mapper utilities limited to the explicit operations below; no
/// remote or persistence workflow is implied.
abstract class BaseLocalMapper<TEntity extends BaseEntity, TLocalModel> {
  /// Returns the to local representation using the explicit conversion below without
  /// persisting/mutating input.
  TLocalModel toLocal(TEntity entity);

  /// Returns the to entity representation using the explicit conversion below without
  /// persisting/mutating input.
  TEntity toEntity(TLocalModel local);
}
