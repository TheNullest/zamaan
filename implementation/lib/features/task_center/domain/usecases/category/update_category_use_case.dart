// Repository-injected update category operation. Delegates storage/failures through
// contracts without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/entities/category.dart';
import 'package:zamaan/features/task_center/domain/repositories/category_repository.dart';
import 'package:zamaan/shared/domain/use_cases/update_use_case.dart';

/// Updates an existing category.
class UpdateCategoryUseCase
    extends UpdateUseCase<CategoryEntity, CategoryRepository> {
  /// Creates UpdateCategoryUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  UpdateCategoryUseCase(super.repository);
}
