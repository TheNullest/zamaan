// Local profile plus optional future account metadata; the current repository provides no
// remote registration.
//
import 'package:zamaan/shared/domain/entities/base_entity.dart';
import 'package:zamaan/shared/domain/enums/enums.dart';

/// Local profile plus optional future account metadata; the current repository provides
/// no remote registration.
class UserEntity extends BaseEntity {
  //========================
  // Fields
  //========================

  /// Local profile display name, not a unique login identifier.
  final String displayName;

  /// Optional avatar metadata; no upload is performed by this value.
  final String? avatarPath;

  /// Legacy account metadata; remote registration is not implemented.
  final RegistrationStatus registrationStatus;

  /// Optional future remote identity; local ownership uses the local ID.
  final String? remoteUserId; // renamed from remoteId for clarity

  // Optional: store email only if needed for UI (but don't rely on it as source of truth)
  /// Optional profile text, not proof of account registration.
  final String? email;

  //========================
  // Constructor
  //========================

  /// Creates UserEntity from its explicit dependencies and values.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [createdAt]: Creation instant preserved across edits.
  /// [updatedAt]: Recorded modification instant, or null until updated.
  /// [displayName]: Local profile display name, not a unique login identifier.
  /// [registrationStatus]: Legacy account metadata; remote registration is not implemented.
  /// [email]: Optional profile text, not proof of account registration.
  /// [avatarPath]: Optional avatar metadata; no upload is performed by this value.
  /// [remoteUserId]: Optional future remote identity; local ownership uses the local ID.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  UserEntity({
    required super.id,
    required super.createdAt,
    required super.updatedAt,
    required this.displayName,
    required this.registrationStatus,
    required this.email,
    this.avatarPath,
    this.remoteUserId,
    super.description,
    super.order,
  });

  /// Creates a UserEntity draft from supplied fields with local identity/creation time.
  /// Persistence still requires a successful repository command.
  ///
  /// [displayName]: Local profile display name, not a unique login identifier.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  /// [avatarPath]: Optional avatar metadata; no upload is performed by this value.
  /// [email]: Optional profile text, not proof of account registration.
  UserEntity.createLocal({
    required this.displayName,
    super.description,
    super.order,
    this.avatarPath,
    this.email,
  }) : remoteUserId = null,
       registrationStatus = RegistrationStatus.unregistered,
       super.create();

  //========================
  // Derived properties
  //========================

  /// Stable identifier for owned entities (tasks, goals, etc.)
  /// Never changes. Use this as foreign key.
  String get userId => id;

  /// Whether the has remote account predicate below holds. This check alone does not
  /// authorize persistence or verify remote state.
  bool get hasRemoteAccount => remoteUserId != null;

  /// Whether this value carries registered metadata. The current local repository
  /// rehydrates unregistered profiles and provides no remote registration flow.
  bool get isRegistered => registrationStatus == RegistrationStatus.registered;

  //========================
  // CopyWith
  //========================

  /// Returns an edited copy, retaining omitted values. Nullable fields clear only through
  /// explicit clear flags where provided.
  UserEntity copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? displayName,
    String? avatarPath,
    RegistrationStatus? registrationStatus,
    String? remoteUserId,
    String? email,
    bool clearEmail = false,
    String? description,
    int? order,
  }) {
    return UserEntity(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      displayName: displayName ?? this.displayName,
      avatarPath: avatarPath ?? this.avatarPath,
      registrationStatus: registrationStatus ?? this.registrationStatus,
      remoteUserId: remoteUserId ?? this.remoteUserId,
      email: clearEmail ? null : (email ?? this.email),
      description: description ?? this.description,
      order: order ?? this.order,
    );
  }

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [
    ...super.props,
    displayName,
    avatarPath,
    registrationStatus,
    remoteUserId,
    email,
  ];
}
