// lib/features/task_center/data/models/local/program_hive_model.dart

import 'package:hive_ce/hive.dart';
import 'package:zamaan/core/constants/hive_type_ids.dart';
import 'package:zamaan/shared/data/models/local/bases/hive/base_hive_owned_model.dart';

part 'project_hive_model.g.dart';

/// Hive model for projects.
///
/// Stores a container grouping (title, colour, icon) that [TaskHiveModel]
/// records point to via their own `projectId` field (foreign-key-on-child
/// pattern — see [ProjectEntity] doc comment for the full rationale).
@HiveType(typeId: ClassHiveTypeIds.project) // 26
class ProjectHiveModel extends BaseHiveOwnedModel {
  @HiveField(10)
  final String title;

  @HiveField(11)
  final int colorCode;

  @HiveField(12)
  final int iconCode;

  @HiveField(13)
  final bool archived;

  @HiveField(14)
  final List<String> taskIds;

  ProjectHiveModel({
    required super.id,
    required super.createdAt,
    required super.ownerId,
    required this.title,
    required this.colorCode,
    required this.iconCode,
    required this.taskIds,
    this.archived = false,
    super.updatedAt,
    super.description,
    super.order,
    super.sharedWithUserIds,
  });
}
