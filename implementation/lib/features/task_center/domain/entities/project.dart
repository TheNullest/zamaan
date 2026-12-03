// Task grouping with presentation metadata. Tasks own membership; the value does not execute
// archival policy.
//
import 'package:zamaan/shared/domain/entities/base_owned_entity.dart';

/// Groups related tasks. TaskEntity.projectId is the sole membership source.
/// Child tasks are queried through TaskRepository; projects store no reverse list.
class ProjectEntity extends BaseOwnedEntity {
  // ------------------------------------------------------------
  // BASE CONSTRUCTOR (rehydration from persistence)
  // ------------------------------------------------------------
  /// Creates ProjectEntity from its explicit dependencies and values.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [createdAt]: Creation instant preserved across edits.
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [colorCode]: Stored presentation color code, independent of business status.
  /// [iconCode]: Stored icon identifier; platform rendering remains outside domain.
  /// [archived]: Stored archive flag; this value does not execute archive/delete policy.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [updatedAt]: Recorded modification instant, or null until updated.
  /// [order]: Optional user sort position; identity remains the relationship key.
  ProjectEntity({
    required super.id,
    required super.userId,
    required super.createdAt,
    required this.title,
    required this.colorCode,
    required this.iconCode,
    this.archived = false,
    super.description,
    super.updatedAt,
    super.order,
  });

  // ------------------------------------------------------------
  // CREATE CONSTRUCTOR (domain-controlled initialization)
  // ------------------------------------------------------------
  /// Creates a ProjectEntity draft from supplied fields with local identity/creation time.
  /// Persistence still requires a successful repository command.
  ///
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [colorCode]: Stored presentation color code, independent of business status.
  /// [iconCode]: Stored icon identifier; platform rendering remains outside domain.
  /// [archived]: Stored archive flag; this value does not execute archive/delete policy.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  ProjectEntity.create({
    required super.userId,
    required this.title,
    required this.colorCode,
    required this.iconCode,
    this.archived = false,
    super.description,
    super.order,
  }) : super.create();

  // ------------------------------------------------------------
  // UPDATE CONSTRUCTOR (preserves id + createdAt, injects updatedAt)
  // ------------------------------------------------------------
  /// Creates an edited ProjectEntity retaining supplied identity/creation time and
  /// recording modification time.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [createdAt]: Creation instant preserved across edits.
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [colorCode]: Stored presentation color code, independent of business status.
  /// [iconCode]: Stored icon identifier; platform rendering remains outside domain.
  /// [archived]: Stored archive flag; this value does not execute archive/delete policy.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  ProjectEntity.update({
    required super.id,
    required super.userId,
    required super.createdAt,
    required this.title,
    required this.colorCode,
    required this.iconCode,
    this.archived = false,
    super.description,
    super.order,
  }) : super.update();

  // ------------------------------------------------------------
  // FACTORIES — CREATION
  // ------------------------------------------------------------

  /// Creates a ProjectEntity draft from supplied fields with local identity/creation time.
  /// Persistence still requires a successful repository command.
  ///
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [colorCode]: Stored presentation color code, independent of business status.
  /// [iconCode]: Stored icon identifier; platform rendering remains outside domain.
  /// [archived]: Stored archive flag; this value does not execute archive/delete policy.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  factory ProjectEntity.createFromData({
    required String userId,
    required String title,
    required int colorCode,
    required int iconCode,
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

  /// Returns an edited copy, retaining omitted values. Nullable fields clear only through
  /// explicit clear flags where provided.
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
  );

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [
    ...super.props,
    title,
    colorCode,
    iconCode,
    archived,
  ];
}
