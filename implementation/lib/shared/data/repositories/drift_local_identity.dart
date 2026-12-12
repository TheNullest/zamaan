// Owns persisted profile selection, cached profile and post-commit notifications. Local
// identity is independent of remote accounts; switching profiles is not implemented.
//
import 'dart:async';

import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/auth/domain/repositories/user_repository.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/enums/registration_status.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

/// A local profile is not remote authentication. This owns the cache and its stream.
class DriftLocalIdentity implements CurrentUserProvider, UserRepository {
  /// Creates DriftLocalIdentity from its explicit dependencies and values.
  ///
  /// [store]: Injected SQL store used before publishing committed state.
  DriftLocalIdentity(this.store);

  /// Injected SQL store used before publishing committed state.
  final SqlStore store;

  /// Owned broadcast channel for post-commit profile changes; closed during disposal.
  final _changes = StreamController<UserEntity?>.broadcast(sync: true);

  /// Retained current component of this drift local identity value.
  UserEntity? _current;

  /// Loaded local-profile cache, or null before a profile is selected.
  @override
  UserEntity? get currentUser => _current;

  /// Selected local owner identity, or an empty string when no profile is selected.
  @override
  String get userId => _current?.id ?? '';

  /// Remote-registration indicator; the production local identity always returns false.
  @override
  bool get isRegistered => false;

  /// Broadcast profile changes after successful persistence.
  @override
  Stream<UserEntity?> get userChanges => _changes.stream;

  /// Rehydrates selected profile cache without creating a missing profile or publishing a
  /// change event.
  @override
  Future<void> load() => store.run(_load);

  /// Reads the authoritative selection inside the admitted identity workflow.
  Future<void> _load() async {
    final row = await store
        .select(
          'SELECT p.* FROM local_profiles p JOIN local_profile_selection s ON s.profile_id=p.id WHERE s.singleton_id=1',
        )
        .getSingleOrNull();
    _current = row == null
        ? null
        : UserEntity(
            id: row.read<String>('id'),
            displayName: row.read<String>('display_name'),
            email: row.readNullable<String>('email'),
            avatarPath: row.readNullable<String>('avatar_path'),
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              row.read<int>('created_at_ms'),
              isUtc: true,
            ),
            updatedAt: row.readNullable<int>('updated_at_ms') == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(
                    row.read<int>('updated_at_ms'),
                    isUtc: true,
                  ),
            registrationStatus: RegistrationStatus.unregistered,
          );
  }

  /// Persists profile selection/fields atomically before refreshing cache and
  /// broadcasting. Null clears selection only; profile data is retained.
  @override
  Future<void> setCurrentUser(UserEntity? user) => store.run(() async {
    if (user == null) {
      await store.write('DELETE FROM local_profile_selection', [], {
        'local_profile_selection',
      });
      _current = null;
      _changes.add(null);
      return;
    }
    if (user.displayName.trim().isEmpty) {
      throw ArgumentError('Display name is required.');
    }
    if (_current != null && _current!.id != user.id) {
      throw StateError('Switching local profiles is not available yet.');
    }
    await store.transaction(() async {
      final selected = await store
          .select(
            'SELECT profile_id FROM local_profile_selection WHERE singleton_id=1',
          )
          .getSingleOrNull();
      if (selected != null && selected.read<String>('profile_id') != user.id) {
        throw StateError('A different local profile is already selected.');
      }
      await store.write(
        '''INSERT INTO local_profiles(id,display_name,email,avatar_path,created_at_ms,updated_at_ms)
        VALUES (?,?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET display_name=excluded.display_name,email=excluded.email,avatar_path=excluded.avatar_path,updated_at_ms=excluded.updated_at_ms''',
        [
          user.id,
          user.displayName.trim(),
          user.email,
          user.avatarPath,
          user.createdAt.millisecondsSinceEpoch,
          user.updatedAt?.millisecondsSinceEpoch,
        ],
        {'local_profiles'},
      );
      await store.write(
        'INSERT INTO local_profile_selection(singleton_id,profile_id) VALUES (1,?) ON CONFLICT(singleton_id) DO UPDATE SET profile_id=excluded.profile_id',
        [user.id],
        {'local_profile_selection'},
      );
    });
    // Persistence committed before cache refresh/notification. Observers must
    // never navigate on a profile selection that could still roll back.
    await _load();
    _changes.add(_current);
  });

  /// Creates/selects a local profile offline; rejects a second active profile instead of
  /// switching silently.
  @override
  EResultFuture<void> createLocalUser(UserEntity user) => store.attempt(
    () async {
      if (_current != null) throw StateError('A local profile already exists.');
      await setCurrentUser(user);
    },
  );

  /// Returns the loaded local profile cache through the result contract.
  @override
  EResultFuture<UserEntity?> getCurrentUser() =>
      store.attempt(() async => _current);

  /// Updates the selected profile, stamps modification time and notifies after
  /// persistence; foreign edits fail.
  @override
  EResultFuture<void> updateUserProfile(UserEntity user) =>
      store.attempt(() async {
        if (user.id != userId) {
          throw StateError('Profile does not belong to this session.');
        }
        await setCurrentUser(user.copyWith(updatedAt: DateTime.now().toUtc()));
      });

  /// Returns unsupported-operation failure; remote registration is not implemented.
  @override
  EResultFuture<void> markUserAsRegistered(UserEntity user) =>
      store.attempt(() async {
        throw StateError('Remote accounts are not part of this release.');
      });

  /// Releases owned controllers/subscriptions before discarding this presentation owner.
  Future<void> dispose() => _changes.close();
}
