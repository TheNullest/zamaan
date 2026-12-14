// Pure contract for category operations. Implementations own storage/integrity; legacy
// contracts may remain unregistered.
//
import 'package:zamaan/features/task_center/domain/entities/category.dart';
import 'package:zamaan/shared/domain/repositories/base_repository.dart';

import 'organization_editor.dart';

/// Contract for category storage/queries. Implementations enforce ownership without
/// leaking database rows.
abstract class CategoryRepository extends BaseRepository<CategoryEntity>
    implements OrganizationEditor<CategoryEntity> {
  /// Observes owner-scoped changes after commit; subscribers must cancel when no longer
  /// needed.
  Stream<List<CategoryEntity>> watch();
}
