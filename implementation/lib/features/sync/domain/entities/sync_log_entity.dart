// Pure sync log entity value with the validation/equality implemented here. Legacy
// scheduling/activity values remain drafts, not an implemented recurrence engine.
//
import 'package:zamaan/shared/domain/entities/base_owned_entity.dart';

/// Represents a synchronization log entry for tracking device sync operations.
class SyncLogEntity extends BaseOwnedEntity {
  /// Creates SyncLogEntity from its explicit dependencies and values.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [createdAt]: Creation instant preserved across edits.
  SyncLogEntity({
    required super.id,
    required super.userId,
    required super.createdAt, // When the sync was initiated
    required this.deviceId,
    required this.logEntityId, // Changed from syncLogId to clarify it points to LogEntity
    this.isSynced = false,
    this.syncedAt,
  });

  /// Identifier for the device associated with the synchronization operation.
  final String deviceId;

  /// Identifier linking this sync status to a specific LogEntity (Event).
  final String logEntityId;

  /// Indicates whether the synchronization has been completed.
  final bool isSynced;

  /// Timestamp indicating when the synchronization was successfully completed.
  final DateTime? syncedAt;

  /// Returns an edited copy, retaining omitted values. Nullable fields clear only through
  /// explicit clear flags where provided.
  SyncLogEntity copyWith({
    String? id,
    String? userId,
    DateTime? createdAt,
    String? deviceId,
    String? logEntityId,
    bool? isSynced,
    DateTime? syncedAt,
  }) {
    return SyncLogEntity(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      deviceId: deviceId ?? this.deviceId,
      logEntityId: logEntityId ?? this.logEntityId,
      isSynced: isSynced ?? this.isSynced,
      syncedAt: syncedAt ?? this.syncedAt,
    );
  }

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [
    ...super.props,
    deviceId,
    logEntityId,
    isSynced,
    syncedAt,
  ];
}
