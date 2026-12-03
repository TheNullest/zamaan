// Shared immutable identity/metadata and value equality. Creation generates identity/time;
// base validation only checks description length.
//
// lib/domain/entities/base_entity.dart
import 'package:equatable/equatable.dart';
import 'package:zamaan/core/utils/uuid.dart';

/// Shared pure Dart record identity, timestamps and optional description/order.
///
/// Direct construction rehydrates supplied values without validation or new IDs.
/// The create constructor generates a UUID/time and marks the draft new; update
/// preserves supplied identity/creation time and stamps modification time.
/// [validate] only enforces description length. Repository/workflow validation
/// remains necessary before writes; constructing a base value is not proof of
/// owner integrity or full entity validity. Equality uses [props], not [isNew].
abstract class BaseEntity with EquatableMixin {
  /// Stable identity retained across edits and rehydration.
  final String id;

  /// Creation instant preserved across edits.
  final DateTime createdAt;

  /// Recorded modification instant, or null until updated.
  final DateTime? updatedAt;

  /// Descriptive text; shared entity validation limits it to 500 characters.
  final String? description;

  /// Optional user sort position; identity remains the relationship key.
  final int? order;

  /// Whether this draft is unpersisted; hydration uses false to avoid duplicate inserts.
  final bool isNew;

  /// Creates BaseEntity from its explicit dependencies and values.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [createdAt]: Creation instant preserved across edits.
  /// [updatedAt]: Recorded modification instant, or null until updated.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  /// [isNew]: Whether this draft is unpersisted; hydration uses false to avoid duplicate
  /// inserts.
  BaseEntity({
    required this.id,
    required this.createdAt,
    this.updatedAt,
    this.description,
    this.order,
    this.isNew = false,
  });

  /// Creates a new entity (id and createdAt are auto‑generated).
  ///
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  /// [isNew]: Whether this draft is unpersisted; hydration uses false to avoid duplicate
  /// inserts.
  BaseEntity.create({this.description, this.order, this.isNew = true})
    : id = uuidGenerator,
      createdAt = DateTime.now(),
      updatedAt = null;

  /// Creates an updated version of an existing entity (updatedAt set to now).
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [createdAt]: Creation instant preserved across edits.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  /// [isNew]: Whether this draft is unpersisted; hydration uses false to avoid duplicate
  /// inserts.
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

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [id, createdAt, updatedAt, description, order];
}
