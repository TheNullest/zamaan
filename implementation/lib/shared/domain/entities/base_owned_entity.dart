// Adds a stable local-profile owner to entity metadata; persistence enforces owner-scoped
// relationships.
//
import 'package:zamaan/shared/domain/entities/base_entity.dart';

/// A specialized base class for entities that belong to a specific user.
///
/// Use this for Tasks, Goals, Schedules, etc.
abstract class BaseOwnedEntity extends BaseEntity {
  /// Creates BaseOwnedEntity from its explicit dependencies and values.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [createdAt]: Creation instant preserved across edits.
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [updatedAt]: Recorded modification instant, or null until updated.
  /// [order]: Optional user sort position; identity remains the relationship key.
  /// [isNew]: Whether this draft is unpersisted; hydration uses false to avoid duplicate
  /// inserts.
  BaseOwnedEntity({
    required super.id,
    required super.createdAt,
    required this.userId,
    super.description,
    super.updatedAt,
    super.order,
    super.isNew,
  });

  /// Creates a BaseOwnedEntity draft from supplied fields with local identity/creation
  /// time. Persistence still requires a successful repository command.
  ///
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  /// [isNew]: Whether this draft is unpersisted; hydration uses false to avoid duplicate
  /// inserts.
  BaseOwnedEntity.create({
    required this.userId,
    super.description,
    super.order,
    super.isNew,
  }) : super.create();

  /// Creates an edited BaseOwnedEntity retaining supplied identity/creation time and
  /// recording modification time.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [createdAt]: Creation instant preserved across edits.
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  /// [isNew]: Whether this draft is unpersisted; hydration uses false to avoid duplicate
  /// inserts.
  BaseOwnedEntity.update({
    required super.id,
    required super.createdAt,
    required this.userId,
    super.description,
    super.order,
    super.isNew,
  }) : super.update();

  /// The ID of the owner of this entity.
  /// Used for filtering data and syncing with remote databases.
  final String userId;

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [...super.props, userId];
}
