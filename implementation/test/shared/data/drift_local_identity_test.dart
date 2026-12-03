// Behavior verification for drift local identity. Synthetic fixtures isolate rollback,
// mapping, integrity and lifecycle assertions from production data.
//
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
  // Arrange only synthetic records/connections. Assertions below exercise the
  // named success/failure scenarios; teardown must never remove live user data.
  late ZamaanDatabase database;
  late DriftLocalIdentity identity;

  setUp(() async {
    database = ZamaanDatabase(NativeDatabase.memory());
    await database.initialize();
    identity = DriftLocalIdentity(SqlStore(database));
    await identity.load();
  });

  tearDown(() async {
    await identity.dispose();
    await database.close();
  });

  test(
    'profile edits retain identity, stamp updates and survive reload',
    () async {
      final user = UserEntity.createLocal(
        displayName: 'Local',
        email: 'local@example.test',
      );
      expect((await identity.createLocalUser(user)).isRight(), isTrue);
      final createdAt = identity.currentUser!.createdAt;
      final earliest = DateTime.now().millisecondsSinceEpoch;
      final notification = identity.userChanges.first;

      expect(
        (await identity.updateUserProfile(
          identity.currentUser!.copyWith(
            displayName: '  Renamed  ',
            clearEmail: true,
          ),
        )).isRight(),
        isTrue,
      );

      final saved = (await notification)!;
      expect(saved.id, user.id);
      expect(saved.displayName, 'Renamed');
      expect(saved.email, isNull);
      expect(saved.createdAt, createdAt);
      expect(saved.updatedAt!.isUtc, isTrue);
      expect(
        saved.updatedAt!.millisecondsSinceEpoch,
        inInclusiveRange(earliest, DateTime.now().millisecondsSinceEpoch),
      );
      final reloaded = DriftLocalIdentity(SqlStore(database));
      try {
        await reloaded.load();
        expect(reloaded.currentUser, saved);
      } finally {
        await reloaded.dispose();
      }
    },
  );

  test(
    'failed selection rolls back creation without publishing a profile',
    () async {
      final changes = <UserEntity?>[];
      final subscription = identity.userChanges.listen(changes.add);
      addTearDown(subscription.cancel);
      await database.customStatement('''
      CREATE TEMP TRIGGER fail_profile_selection
      BEFORE INSERT ON local_profile_selection
      BEGIN SELECT RAISE(ABORT, 'Injected selection failure'); END
    ''');
      final user = UserEntity.createLocal(displayName: 'Local');

      expect((await identity.createLocalUser(user)).isLeft(), isTrue);
      expect(identity.currentUser, isNull);
      expect(changes, isEmpty);
      expect(await database.select(database.localProfiles).get(), isEmpty);

      await database.customStatement('DROP TRIGGER fail_profile_selection');
      expect((await identity.createLocalUser(user)).isRight(), isTrue);
      expect(changes.single!.id, user.id);
      expect(
        (await database.select(database.localProfileSelection).get())
            .single
            .profileId,
        user.id,
      );
    },
  );

  test(
    'rejected edits preserve the selected profile and emit no changes',
    () async {
      final user = UserEntity.createLocal(displayName: 'Local');
      await identity.createLocalUser(user);
      final original = identity.currentUser;
      final changes = <UserEntity?>[];
      final subscription = identity.userChanges.listen(changes.add);
      addTearDown(subscription.cancel);

      expect(
        (await identity.updateUserProfile(user.copyWith(displayName: ' ')))
            .isLeft(),
        isTrue,
      );
      expect(
        (await identity.updateUserProfile(
          UserEntity.createLocal(displayName: 'Another profile'),
        )).isLeft(),
        isTrue,
      );
      expect(changes, isEmpty);
      await identity.load();
      expect(identity.currentUser, original);
      expect((await database.select(database.localProfiles).get()).length, 1);
    },
  );
}
