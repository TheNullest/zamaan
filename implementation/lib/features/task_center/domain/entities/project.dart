import 'package:zamaan/shared/domain/entities/base_owned_entity.dart';

/// Represents a "Project" — a container that groups several related [TaskEntity]
/// records together (e.g., a workout project, a study course, a habit-building plan).
///
/// A [ProjectEntity] does **not** store a list of its child task IDs. Instead,
/// each [TaskEntity] stores its own `projectId` pointing up to its parent
/// project — mirroring the same foreign-key-on-the-child pattern already used
/// throughout this codebase (e.g., [SubTaskEntity.taskId], [TagEntity.taskId]).
///
/// This avoids two-way list-sync bugs (dangling IDs, partial writes) at the cost
/// of a linear scan when fetching a project's tasks — a negligible cost for a
/// local, per-user Hive box.
///
/// ## Example Usage
/// ```dart
/// ProjectEntity.createFromData(
///   userId: "user_456",
///   title: "30-Day Fitness Challenge",
///   colorCode: 0xFF4CAF50,
///   iconCode: 0xe52f, // Material Icons "fitness_center" code point
///   description: "Daily workouts for 30 days",
///   taskIds: [taskId1, taskId4, taskId15]
/// );
/// ```
class ProjectEntity extends BaseOwnedEntity {
  // ------------------------------------------------------------
  // BASE CONSTRUCTOR (rehydration from persistence)
  // ------------------------------------------------------------
  ProjectEntity({
    required super.id,
    required super.userId,
    required super.createdAt,
    required this.title,
    required this.colorCode,
    required this.iconCode,
    required this.taskIds,
    this.archived = false,
    super.description,
    super.updatedAt,
    super.order,
  });

  // ------------------------------------------------------------
  // CREATE CONSTRUCTOR (domain-controlled initialization)
  // ------------------------------------------------------------
  ProjectEntity.create({
    required super.userId,
    required this.title,
    required this.colorCode,
    required this.iconCode,
    required this.taskIds,
    this.archived = false,
    super.description,
    super.order,
  }) : super.create();

  // ------------------------------------------------------------
  // UPDATE CONSTRUCTOR (preserves id + createdAt, injects updatedAt)
  // ------------------------------------------------------------
  ProjectEntity.update({
    required super.id,
    required super.userId,
    required super.createdAt,
    required this.title,
    required this.colorCode,
    required this.iconCode,
    required this.taskIds,
    this.archived = false,
    super.description,
    super.order,
  }) : super.update();

  // ------------------------------------------------------------
  // FACTORIES — CREATION
  // ------------------------------------------------------------

  factory ProjectEntity.createFromData({
    required String userId,
    required String title,
    required int colorCode,
    required int iconCode,
    required List<String> taskIds,
    bool archived = false,
    String? description,
    int? order,
  }) => ProjectEntity.create(
    userId: userId,
    title: title,
    colorCode: colorCode,
    iconCode: iconCode,
    archived: archived,
    description: description,
    order: order,
    taskIds: taskIds,
  );

  /// The display name of the project.
  ///
  /// Example: "30-Day Fitness Challenge"
  final String title;

  /// ARGB color value for visual identification (0xAARRGGBB format).
  final int colorCode;

  /// Icon identifier using Material Design code points.
  final int iconCode;

  /// Whether this project is hidden from main/active views.
  ///
  /// Mirrors [TaskEntity.archived] — a project can be archived once its
  /// tasks are all completed, without deleting its history.
  final bool archived;

  final List<String> taskIds;

  ProjectEntity copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? userId,
    String? description,
    String? title,
    int? colorCode,
    int? iconCode,
    bool? archived,
    int? order,
    List<String>? taskIds,
  }) => ProjectEntity(
    id: id ?? this.id,
    description: description ?? this.description,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    userId: userId ?? this.userId,
    title: title ?? this.title,
    colorCode: colorCode ?? this.colorCode,
    iconCode: iconCode ?? this.iconCode,
    archived: archived ?? this.archived,
    order: order ?? this.order,
    taskIds: taskIds ?? this.taskIds,
  );

  @override
  List<Object?> get props => [...super.props, title, colorCode, iconCode, archived, taskIds];
}
