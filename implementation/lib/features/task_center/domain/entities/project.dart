import 'package:zamaan/shared/domain/entities/base_owned_entity.dart';

/// Groups related tasks. TaskEntity.projectId is the sole membership source.
/// Child tasks are queried through TaskRepository; projects store no reverse list.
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

  @override
  List<Object?> get props => [
    ...super.props,
    title,
    colorCode,
    iconCode,
    archived,
  ];
}
