// Repository-injected delete tag operation. Delegates storage/failures through contracts
// without resolving dependencies.
//
import 'package:zamaan/features/task_center/domain/repositories/tag_repository.dart';
import 'package:zamaan/shared/domain/use_cases/delete_use_case.dart';

/// Deletes a tag by ID.
class DeleteTagUseCase extends DeleteUseCase<TagRepository> {
  /// Creates DeleteTagUseCase from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  DeleteTagUseCase(super.repository);
}
