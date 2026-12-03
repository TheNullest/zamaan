// Reusable owner-scoped label; membership belongs to authoritative task-tag relationships.
//
import 'package:zamaan/shared/domain/entities/base_owned_entity.dart';

/// A reusable label. Membership belongs to task-tag relationships, not the tag.
class TagEntity extends BaseOwnedEntity {
  /// Creates TagEntity from its explicit dependencies and values.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [createdAt]: Creation instant preserved across edits.
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [colorCode]: Stored presentation color code, independent of business status.
  /// [iconCode]: Stored icon identifier; platform rendering remains outside domain.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [updatedAt]: Recorded modification instant, or null until updated.
  /// [order]: Optional user sort position; identity remains the relationship key.
  TagEntity({
    required super.id,
    required super.userId,
    required super.createdAt,
    required this.title,
    required this.colorCode,
    required this.iconCode,
    super.description,
    super.updatedAt,
    super.order,
  });

  /// Creates a TagEntity draft from supplied fields with local identity/creation time.
  /// Persistence still requires a successful repository command.
  ///
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [colorCode]: Stored presentation color code, independent of business status.
  /// [iconCode]: Stored icon identifier; platform rendering remains outside domain.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  TagEntity.create({
    required super.userId,
    required this.title,
    required this.colorCode,
    required this.iconCode,
    super.description,
    super.order,
  }) : super.create();

  /// Creates an edited TagEntity retaining supplied identity/creation time and recording
  /// modification time.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [createdAt]: Creation instant preserved across edits.
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [colorCode]: Stored presentation color code, independent of business status.
  /// [iconCode]: Stored icon identifier; platform rendering remains outside domain.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  TagEntity.update({
    required super.id,
    required super.userId,
    required super.createdAt,
    required this.title,
    required this.colorCode,
    required this.iconCode,
    super.description,
    super.order,
  }) : super.update();

  /// Human-readable name validated by the owning workflow/repository.
  final String title;

  /// [colorCode]: Stored presentation color code, independent of business status.
  /// [iconCode]: Stored icon identifier; platform rendering remains outside domain.
  final int colorCode, iconCode;

  /// Returns an edited copy, retaining omitted values. Nullable fields clear only through
  /// explicit clear flags where provided.
  TagEntity copyWith({
    String? id,
    String? userId,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? title,
    String? description,
    int? colorCode,
    int? iconCode,
    int? order,
  }) => TagEntity(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    title: title ?? this.title,
    description: description ?? this.description,
    colorCode: colorCode ?? this.colorCode,
    iconCode: iconCode ?? this.iconCode,
    order: order ?? this.order,
  );

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [...super.props, title, colorCode, iconCode];
}
