// Repository-injected delete category operation. Delegates storage/failures through
// contracts without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/repositories/category_repository.dart';
import 'package:zamaan/shared/domain/use_cases/delete_use_case.dart';

/// Deletes a category by ID.
class DeleteCategoryUseCase extends DeleteUseCase<CategoryRepository> {
  /// Creates DeleteCategoryUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  DeleteCategoryUseCase(super.repository);
}
