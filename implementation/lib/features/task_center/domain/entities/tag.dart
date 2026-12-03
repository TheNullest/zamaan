import 'package:zamaan/shared/domain/entities/base_owned_entity.dart';

/// A reusable label. Membership belongs to task-tag relationships, not the tag.
class TagEntity extends BaseOwnedEntity {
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
  TagEntity.create({
    required super.userId,
    required this.title,
    required this.colorCode,
    required this.iconCode,
    super.description,
    super.order,
  }) : super.create();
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
  final String title;
  final int colorCode, iconCode;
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
  @override
  List<Object?> get props => [...super.props, title, colorCode, iconCode];
}
