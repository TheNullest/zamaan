// Task draft/status and explicit completion. Organization identities live on the task;
// recorded totals are hydrated from time history.
//
import 'package:zamaan/shared/domain/entities/base_owned_entity.dart';
import 'package:zamaan/shared/domain/enums/priority.dart';
import 'package:zamaan/shared/domain/enums/task_status.dart';

/// Represents a task with configurable properties and time tracking capabilities.
///
/// ## Example Usage
/// ```dart
/// final task = TaskEntity(
///   title: "Mobile App Redesign",
///   colorCode: 0xFF2196F3, // Material Blue
///   iconCode: 0xe3c9, // Material Icons "work" code
///   priority: Priority.high,
///   categoryId: 'work',
///   fixedTagIds: ['urgent'],
///   totalSpentTime: Duration(hours: 12),
///   archived: false,
///   taskStatus: TaskStatus.inProgress,
///   id: "task_123",
///   userId: "user_456",
///   createdAt: DateTime(2023, 10, 1),
///   description: "Complete VM/UX overhaul",
/// );
/// ```
class TaskEntity extends BaseOwnedEntity {
  //========================
  // Constructors
  //========================

  /// Base constructor for fully initialized entity.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [createdAt]: Creation instant preserved across edits.
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [colorCode]: Stored presentation color code, independent of business status.
  /// [iconCode]: Stored icon identifier; platform rendering remains outside domain.
  /// [categoryId]: Sole optional task category; no duplicate subtask assignment is stored.
  /// [fixedTagIds]: Draft tag identities persisted as authoritative relationship rows.
  /// [totalSpentTime]: Hydrated recorded time derived from effective saved segments in
  /// production.
  /// [archived]: Stored archive flag; this value does not execute archive/delete policy.
  /// [taskStatus]: Explicit completion/lifecycle state, independent of goal attainment.
  /// [projectId]: Optional task-owned membership; subtasks derive context through the parent.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [updatedAt]: Recorded modification instant, or null until updated.
  /// [order]: Optional user sort position; identity remains the relationship key.
  /// [isNew]: Whether this draft is unpersisted; hydration uses false to avoid duplicate
  /// inserts.
  TaskEntity({
    required super.id,
    required super.userId,
    required super.createdAt,
    required this.title,
    required this.colorCode,
    required this.iconCode,
    required this.priority,
    this.categoryId,
    required this.fixedTagIds,
    required this.totalSpentTime,
    required this.archived,
    required this.taskStatus,
    this.projectId,
    super.description,
    super.updatedAt,
    super.order,
    super.isNew,
  });

  /// Named constructor for creating a new entity.
  ///
  /// Automatically generates `id` and `createdAt` in the domain layer.
  ///
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [colorCode]: Stored presentation color code, independent of business status.
  /// [iconCode]: Stored icon identifier; platform rendering remains outside domain.
  /// [categoryId]: Sole optional task category; no duplicate subtask assignment is stored.
  /// [fixedTagIds]: Draft tag identities persisted as authoritative relationship rows.
  /// [archived]: Stored archive flag; this value does not execute archive/delete policy.
  /// [taskStatus]: Explicit completion/lifecycle state, independent of goal attainment.
  /// [projectId]: Optional task-owned membership; subtasks derive context through the parent.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [totalSpentTime]: Hydrated recorded time derived from effective saved segments in
  /// production.
  /// [order]: Optional user sort position; identity remains the relationship key.
  TaskEntity.create({
    required super.userId,
    required this.title,
    required this.colorCode,
    required this.iconCode,
    required this.priority,
    this.categoryId,
    required this.fixedTagIds,
    required this.archived,
    required this.taskStatus,
    this.projectId,
    super.description,
    this.totalSpentTime = Duration.zero,
    super.order,
  }) : super.create();

  /// Named constructor for updating an existing entity.
  ///
  /// Requires all fields explicitly, including `id` and `createdAt`.
  /// Does not include `updatedAt`.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [createdAt]: Creation instant preserved across edits.
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [colorCode]: Stored presentation color code, independent of business status.
  /// [iconCode]: Stored icon identifier; platform rendering remains outside domain.
  /// [categoryId]: Sole optional task category; no duplicate subtask assignment is stored.
  /// [fixedTagIds]: Draft tag identities persisted as authoritative relationship rows.
  /// [totalSpentTime]: Hydrated recorded time derived from effective saved segments in
  /// production.
  /// [archived]: Stored archive flag; this value does not execute archive/delete policy.
  /// [taskStatus]: Explicit completion/lifecycle state, independent of goal attainment.
  /// [projectId]: Optional task-owned membership; subtasks derive context through the parent.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  TaskEntity.update({
    required super.id,
    required super.userId,
    required super.createdAt,
    required this.title,
    required this.colorCode,
    required this.iconCode,
    required this.priority,
    this.categoryId,
    required this.fixedTagIds,
    required this.totalSpentTime,
    required this.archived,
    required this.taskStatus,
    this.projectId,
    super.description,
    super.order,
  }) : super.update();

  //========================
  // Factories
  //========================
  /// Creates an edited TaskEntity retaining supplied identity/creation time and recording
  /// modification time.
  ///
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [colorCode]: Stored presentation color code, independent of business status.
  /// [iconCode]: Stored icon identifier; platform rendering remains outside domain.
  /// [categoryId]: Sole optional task category; no duplicate subtask assignment is stored.
  /// [fixedTagIds]: Draft tag identities persisted as authoritative relationship rows.
  /// [totalSpentTime]: Hydrated recorded time derived from effective saved segments in
  /// production.
  /// [archived]: Stored archive flag; this value does not execute archive/delete policy.
  /// [taskStatus]: Explicit completion/lifecycle state, independent of goal attainment.
  /// [projectId]: Optional task-owned membership; subtasks derive context through the parent.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  factory TaskEntity.updateFromData({
    required TaskEntity old,
    String? title,
    int? colorCode,
    int? iconCode,
    Priority? priority,
    String? categoryId,
    List<String>? fixedTagIds,
    Duration? totalSpentTime,
    bool? archived,
    TaskStatus? taskStatus,
    String? projectId,
    String? description,
    int? order,
  }) {
    return TaskEntity.update(
      id: old.id,
      userId: old.userId,
      createdAt: old.createdAt,
      title: title ?? old.title,
      colorCode: colorCode ?? old.colorCode,
      iconCode: iconCode ?? old.iconCode,
      priority: priority ?? old.priority,
      categoryId: categoryId ?? old.categoryId,
      fixedTagIds: fixedTagIds ?? old.fixedTagIds,
      totalSpentTime: totalSpentTime ?? old.totalSpentTime,
      archived: archived ?? old.archived,
      taskStatus: taskStatus ?? old.taskStatus,
      projectId: projectId ?? old.projectId,
      description: description ?? old.description,
      order: order ?? old.order,
    );
  }

  /// Short descriptive title (max 100 chars)
  final String title;

  /// ARGB color value (0xAARRGGBB format)
  final int colorCode;

  /// Material Design icon code point
  final int iconCode;

  /// Importance level for task prioritization
  final Priority priority;

  /// The single optional category. Subtasks inherit it through this task.
  final String? categoryId;

  /// Permanent tags that cannot be auto-removed
  final List<String> fixedTagIds;

  /// Cumulative time spent across all activities
  final Duration totalSpentTime;

  /// Whether the task is hidden from main views
  final bool archived;

  /// Current lifecycle state
  final TaskStatus taskStatus;

  /// Optional reference to the parent [ProjectEntity] this task belongs to.
  ///
  /// `null` when this task doesn't belong to any project. Stored as a
  /// foreign key on this (child) side — see [ProjectEntity] for the full
  /// rationale on why no reverse `taskIds` list is kept on the project.
  final String? projectId;

  // ========================
  // Validation Methods
  // ========================

  /// Validates task title format
  bool get isTitleValid => title.trim().isNotEmpty && title.length <= 100;

  /// Validates color code format
  bool get isColorValid => colorCode >= 0x00000000 && colorCode <= 0xFFFFFFFF;

  /// Validates icon code format
  bool get isIconValid =>
      iconCode >= 0 && iconCode <= 0xFFFF; // Unicode BMP range

  /// Validates all task properties
  bool get isValid => isTitleValid && isColorValid && isIconValid;

  // ========================
  // Derived Properties
  // ========================

  /// Formatted time spent (e.g., "12h 30m")
  String get formattedSpentTime {
    final hours = totalSpentTime.inHours;
    final minutes = totalSpentTime.inMinutes % 60;
    return '${hours}h ${minutes}m';
  }

  // ========================
  // Status Checks
  // ========================

  /// Whether the is active predicate below holds. This check alone does not authorize
  /// persistence or verify remote state.
  bool get isActive =>
      !archived &&
      taskStatus != TaskStatus.done &&
      taskStatus != TaskStatus.doneLate &&
      taskStatus != TaskStatus.failed &&
      taskStatus != TaskStatus.cancelled;

  /// Whether the is overdue predicate below holds. This check alone does not authorize
  /// persistence or verify remote state.
  bool get isOverdue => taskStatus == TaskStatus.overdue;

  /// True only for an active task that is overdue or exactly high priority. This legacy
  /// predicate does not include critical priority.
  bool get requiresAttention =>
      isActive && (isOverdue || priority == Priority.high);

  /// Returns an edited copy, retaining omitted values. Nullable fields clear only through
  /// explicit clear flags where provided.
  TaskEntity copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? userId,
    String? description,
    String? title,
    int? colorCode,
    int? iconCode,
    String? categoryId,
    Priority? priority,
    bool? archived,
    List<String>? fixedTagIds,
    Duration? totalSpentTime,
    TaskStatus? taskStatus,
    String? projectId,
    bool clearProjectId = false,
    bool clearCategoryId = false,
    int? order,
  }) => TaskEntity(
    id: id ?? this.id,
    updatedAt: updatedAt ?? this.updatedAt,
    description: description ?? this.description,
    createdAt: createdAt ?? this.createdAt,
    userId: userId ?? this.userId,
    title: title ?? this.title,
    colorCode: colorCode ?? this.colorCode,
    iconCode: iconCode ?? this.iconCode,
    categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
    priority: priority ?? this.priority,
    archived: archived ?? this.archived,
    fixedTagIds: fixedTagIds ?? List.from(this.fixedTagIds),
    totalSpentTime: totalSpentTime ?? this.totalSpentTime,
    taskStatus: taskStatus ?? this.taskStatus,
    projectId: clearProjectId ? null : (projectId ?? this.projectId),
    order: order ?? this.order,
    isNew: isNew,
  );

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [
    ...super.props,
    title,
    categoryId,
    createdAt,
    colorCode,
    iconCode,
    priority,
    archived,
    fixedTagIds,
    totalSpentTime,
    taskStatus,
    projectId,
  ];
}
