// Pure contract for tag operations. Implementations own storage/integrity; legacy contracts
// may remain unregistered.
//
import 'package:zamaan/features/task_center/domain/entities/tag.dart';
import 'package:zamaan/shared/domain/repositories/base_repository.dart';

import 'organization_editor.dart';

/// Contract for tag storage/queries. Implementations enforce ownership without leaking
/// database rows.
abstract class TagRepository extends BaseRepository<TagEntity>
    implements OrganizationEditor<TagEntity> {
  /// Observes owner-scoped changes after commit; subscribers must cancel when no longer
  /// needed.
  Stream<List<TagEntity>> watch();
}
