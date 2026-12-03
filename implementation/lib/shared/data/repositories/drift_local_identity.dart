import 'dart:async';

import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/auth/domain/repositories/user_repository.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/enums/registration_status.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

/// A local profile is not remote authentication. This owns the cache and its stream.
class DriftLocalIdentity implements CurrentUserProvider, UserRepository {
  DriftLocalIdentity(this.store);
  final SqlStore store;
  final _changes = StreamController<UserEntity?>.broadcast(sync: true);
  UserEntity? _current;

  @override
  UserEntity? get currentUser => _current;
  @override
  String get userId => _current?.id ?? '';
  @override
  bool get isRegistered => false;
  @override
  Stream<UserEntity?> get userChanges => _changes.stream;

  @override
  Future<void> load() async {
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

  @override
  Future<void> setCurrentUser(UserEntity? user) async {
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
    await load();
    _changes.add(_current);
  }

  @override
  EResultFuture<void> createLocalUser(UserEntity user) => store.attempt(
    () async {
      if (_current != null) throw StateError('A local profile already exists.');
      await setCurrentUser(user);
    },
  );
  @override
  EResultFuture<UserEntity?> getCurrentUser() =>
      store.attempt(() async => _current);
  @override
  EResultFuture<void> updateUserProfile(UserEntity user) =>
      store.attempt(() async {
        if (user.id != userId) {
          throw StateError('Profile does not belong to this session.');
        }
        await setCurrentUser(user.copyWith(updatedAt: DateTime.now().toUtc()));
      });
  @override
  EResultFuture<void> markUserAsRegistered(UserEntity user) =>
      store.attempt(() async {
        throw StateError('Remote accounts are not part of this release.');
      });
  Future<void> dispose() => _changes.close();
}
