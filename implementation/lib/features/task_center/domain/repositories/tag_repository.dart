import 'package:zamaan/features/task_center/domain/entities/tag.dart';
import 'package:zamaan/shared/domain/repositories/base_repository.dart';

abstract class TagRepository extends BaseRepository<TagEntity> {
  Stream<List<TagEntity>> watch();
}
