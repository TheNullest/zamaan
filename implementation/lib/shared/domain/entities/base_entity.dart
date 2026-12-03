// lib/domain/entities/base_entity.dart
import 'package:equatable/equatable.dart';
import 'package:zamaan/core/utils/uuid.dart';

/// Abstract base class for all domain entities.
///
/// This class is part of the **domain layer** and must remain completely
/// independent of any external frameworks (no Hive, no JSON, no Flutter).
/// It contains only business‑relevant fields and validation logic.
///
/// ## Architecture
/// - **Layer**: Domain Layer (pure business logic)
/// - **Isolation**: No framework dependencies (Flutter-agnostic)
/// - **Equality**: Uses [EquatableMixin] for value-based comparison
///
/// ## Fields
/// - [id]: Unique identifier (UUID v4), auto-generated for new entities.
/// - [createdAt]: Timestamp when the entity was first created (immutable).
/// - [updatedAt]: Timestamp of the last update (null for newly created entities).
/// - [description]: Optional textual description with max 500 character limit.
/// - [order]: Optional integer for custom sorting or prioritization.
/// - [isNew]: Flag indicating if the entity is newly created (not yet persisted).
///
/// ## Constructors
/// - [BaseEntity]: Standard constructor with all parameters (for subclassing).
/// - [BaseEntity.create]: Factory for new entities with auto-generated [id] and [createdAt].
/// - [BaseEntity.update]: Factory for creating an updated copy, automatically sets [updatedAt].
///
/// ## Validation
/// - [validate()]: Validates entity state and throws [ArgumentError] if constraints are violated.
/// - Invoked automatically in subclass constructors or manually when needed.
///
/// ## Usage Example
/// ```dart
/// class Task extends BaseEntity {
///   final String title;
///   Task({required this.title, ...super.params}) : super(params: params);
///   Task.create({required this.title}) : super.create();
/// }
///
/// final task = Task.create(title: 'My Task');
/// task.validate();
/// ```
abstract class BaseEntity with EquatableMixin {
  final String id;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? description;
  final int? order;
  final bool isNew;

  BaseEntity({
    required this.id,
    required this.createdAt,
    this.updatedAt,
    this.description,
    this.order,
    this.isNew = false,
  });

  /// Creates a new entity (id and createdAt are auto‑generated).
  BaseEntity.create({this.description, this.order, this.isNew = true})
    : id = uuidGenerator,
      createdAt = DateTime.now(),
      updatedAt = null;

  /// Creates an updated version of an existing entity (updatedAt set to now).
  BaseEntity.update({
    required this.id,
    required this.createdAt,
    this.description,
    this.order,
    this.isNew = false,
  }) : updatedAt = DateTime.now();

  /// validates the entity's state.
  ///
  /// Throws an [ArgumentError] if any rule is violated.
  void validate() {
    final errors = <String>[];
    if (description != null && description!.length > 500) {
      errors.add('Description cannot exceed 500 characters.');
    }
    if (errors.isNotEmpty) {
      throw ArgumentError(errors.join('\n'));
    }
  }

  @override
  List<Object?> get props => [id, createdAt, updatedAt, description, order];
}
