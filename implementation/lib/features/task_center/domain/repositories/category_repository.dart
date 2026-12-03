import 'package:zamaan/features/task_center/domain/entities/category.dart';
import 'package:zamaan/shared/domain/repositories/base_repository.dart';

abstract class CategoryRepository extends BaseRepository<CategoryEntity> {
  Stream<List<CategoryEntity>> watch();
}
