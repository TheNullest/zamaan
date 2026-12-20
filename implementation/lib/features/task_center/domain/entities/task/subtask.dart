// One-level child with independent status/time tracking; organization context comes from its
// parent.
//
import 'package:zamaan/shared/domain/entities/base_owned_entity.dart';
import 'package:zamaan/shared/domain/enums/priority.dart';
import 'package:zamaan/shared/domain/enums/task_status.dart';

/// One-level task child with its own identity, creation time, explicit status and
/// independently recorded time. The owner must match the parent; project/category
/// context is inherited by joining the parent rather than copied here.
///
/// Production repositories hydrate recorded duration from effective time segments,
/// not the legacy TaskActivityEntity draft. Constructors alone do not validate
/// referential integrity; the repository/editor enforces it before commit.
class SubtaskEntity extends BaseOwnedEntity {
  /// Whether this title satisfies the editor and storage length constraint.
  bool get isTitleValid => title.trim().isNotEmpty && title.length <= 100;

  //========================
  // Constructors
  //========================

  /// Base constructor for fully initialized entity.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [createdAt]: Creation instant preserved across edits.
  /// [taskId]: Stable task/parent identity; one subtask has one parent.
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [status]: Explicit status interpreted by the owning workflow.
  /// [archived]: Whether the exact child was explicitly archived.
  /// [totalSpentTime]: Hydrated recorded time derived from effective saved segments in
  /// production.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [updatedAt]: Recorded modification instant, or null until updated.
  /// [order]: Optional user sort position; identity remains the relationship key.
  /// [isNew]: Whether this draft is unpersisted; hydration uses false to avoid duplicate
  /// inserts.
  SubtaskEntity({
    required super.id,
    required super.userId,
    required super.createdAt,
    required this.taskId,
    required this.priority,
    required this.title,
    required this.status,
    required this.totalSpentTime,
    super.description,
    super.updatedAt,
    super.order,
    super.isNew,
    this.archived = false,
  });

  /// Named constructor for creating a new subtask.
  ///
  /// Automatically generates `id` and `createdAt` in the domain layer.
  ///
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [taskId]: Stable task/parent identity; one subtask has one parent.
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [status]: Explicit status interpreted by the owning workflow.
  /// [totalSpentTime]: Hydrated recorded time derived from effective saved segments in
  /// production.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  SubtaskEntity.create({
    required super.userId,
    required this.taskId,
    required this.priority,
    required this.title,
    required this.status,
    required this.totalSpentTime,
    super.description,
    super.order,
  }) : archived = false,
       super.create();

  /// Named constructor for updating an existing subtask.
  ///
  /// Requires all fields explicitly, including `id` and `createdAt`.
  /// Does not include `updatedAt`.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [createdAt]: Creation instant preserved across edits.
  /// [taskId]: Stable task/parent identity; one subtask has one parent.
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [status]: Explicit status interpreted by the owning workflow.
  /// [totalSpentTime]: Hydrated recorded time derived from effective saved segments in
  /// production.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  /// [archived]: Preserves the existing archive membership in the draft.
  SubtaskEntity.update({
    required super.id,
    required super.userId,
    required super.createdAt,
    required this.taskId,
    required this.priority,
    required this.title,
    required this.status,
    required this.totalSpentTime,
    super.description,
    super.order,
    this.archived = false,
  }) : super.update();

  //========================
  // Factories
  //========================

  /// Factory to create a subtask entity from input data.
  ///
  /// Simplifies initialization for UI or service layers.
  ///
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [taskId]: Stable task/parent identity; one subtask has one parent.
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [status]: Explicit status interpreted by the owning workflow.
  /// [totalSpentTime]: Hydrated recorded time derived from effective saved segments in
  /// production.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  factory SubtaskEntity.createFromData({
    required String userId,
    required String taskId,
    required Priority priority,
    required String title,
    required TaskStatus status,
    required Duration totalSpentTime,
    String? description,
    int? order,
  }) => SubtaskEntity.create(
    userId: userId,
    taskId: taskId,
    priority: priority,
    title: title,
    status: status,
    totalSpentTime: totalSpentTime,
    description: description,
    order: order,
  );

  /// Factory to create an updated subtask entity from input data.
  ///
  /// Simplifies updating for UI or service layers.
  ///
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [status]: Explicit status interpreted by the owning workflow.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  factory SubtaskEntity.updateFromData({
    required SubtaskEntity old,
    required Priority priority,
    required String title,
    required TaskStatus status,
    String? description,
    int? order,
  }) => SubtaskEntity.update(
    id: old.id,
    userId: old.userId,
    createdAt: old.createdAt,
    taskId: old.taskId,
    totalSpentTime: old.totalSpentTime,
    archived: old.archived,
    priority: priority,
    title: title,
    status: status,
    description: description,
    order: order,
  );

  /// The ID of the parent task this subtask belongs to.
  ///
  /// This field acts as a foreign key linking to a [TaskEntity].
  final String taskId;

  /// The priority level of the subtask.
  ///
  /// Possible values:
  /// - [Priority.low] ("کم")
  /// - [Priority.medium] ("متوسط")
  /// - [Priority.high] ("زیاد")
  final Priority priority;

  /// A short, descriptive title for the subtask.
  ///
  /// Example: "Refactor authentication module"
  final String title;

  /// The current status of the subtask.
  ///
  /// Possible values include:
  /// - [TaskStatus.inProgress] ("در حال انجام")
  /// - [TaskStatus.done] ("انجام شده")
  /// - [TaskStatus.doneLate] ("تکمیل خارج از برنامه")
  final TaskStatus status;

  /// Whether this child's own execution has been archived.
  final bool archived;

  /// Saved duration hydrated from this subtask's effective time segments.
  ///
  /// - This value is **automatically calculated** and should not be set manually.
  /// - Will be `null` if no time has been logged yet.
  final Duration? totalSpentTime;

  /// Returns an edited copy, retaining omitted values. Nullable fields clear only through
  /// explicit clear flags where provided.
  SubtaskEntity copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Duration? totalSpentTime,
    String? userId,
    String? description,
    String? taskId,
    String? title,
    Priority? priority,
    TaskStatus? status,
    int? order,
  }) => SubtaskEntity(
    id: id ?? this.id,
    updatedAt: updatedAt ?? this.updatedAt,
    description: description ?? this.description,
    createdAt: createdAt ?? this.createdAt,
    userId: userId ?? this.userId,
    taskId: taskId ?? this.taskId,
    title: title ?? this.title,
    priority: priority ?? this.priority,
    status: status ?? this.status,
    totalSpentTime: totalSpentTime ?? this.totalSpentTime,
    order: order ?? this.order,
    isNew: isNew,
    archived: archived,
  );

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [
    ...super.props,
    taskId,
    title,
    priority,
    status,
    totalSpentTime,
    archived,
  ];
}
