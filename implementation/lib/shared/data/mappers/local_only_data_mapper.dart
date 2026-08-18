import 'package:zamaan/shared/data/mappers/base_data_mapper.dart';

/// [BaseDataMapper] for entities that only exist locally.
///
/// Remote sync is not supported yet, so the remote model is `void`:
/// [toRemoteModel] produces nothing and [toEntityFromRemote] always throws.
/// Subclasses only implement [toLocalModel] and [toEntityFromLocal].
abstract class LocalOnlyDataMapper<Entity, LocalModel>
    extends BaseDataMapper<Entity, LocalModel, void> {
  @override
  void toRemoteModel(Entity entity) {}

  @override
  Entity toEntityFromRemote(void remote) =>
      throw UnimplementedError('No remote model exists for $runtimeType.');
}
