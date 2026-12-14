// Pure contract for project operations. Implementations own storage/integrity; legacy
// contracts may remain unregistered.
//
import 'package:zamaan/features/task_center/domain/entities/project.dart';
import 'package:zamaan/shared/domain/repositories/base_repository.dart';

import 'organization_editor.dart';

/// Contract for project storage/queries. Implementations enforce ownership without
/// leaking database rows.
abstract class ProjectRepository extends BaseRepository<ProjectEntity>
    implements OrganizationEditor<ProjectEntity> {
  /// Observes owner-scoped changes after commit; subscribers must cancel when no longer
  /// needed.
  Stream<List<ProjectEntity>> watch();
}
