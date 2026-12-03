// Owns schema v3 and startup-only transactional migration from frozen v1/v2 layouts. Unknown
// versions fail without resetting data; relationship checks precede commit.
//
import 'package:drift/drift.dart';

part 'zamaan_database.g.dart';

/// Owns the local SQLite schema. Feature repositories own business operations.
///
/// Accepting an executor keeps platform access and test storage explicit. The
/// composition root owns this instance and must await [close] when disposing it.
@DriftDatabase(include: {'schema.drift'})
class ZamaanDatabase extends _$ZamaanDatabase {
  /// Creates ZamaanDatabase from its explicit dependencies and values.
  ZamaanDatabase(super.executor);

  /// Current schema revision; upgrades require explicit fixture-tested migration paths.
  @override
  int get schemaVersion => 3;

  /// Creates fresh storage or transactionally upgrades supported versions. Unknown
  /// versions fail without resetting data.
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    // Future upgrades must have an explicit, fixture-tested migration. Never
    // rebuild an unknown schema by deleting a user's local database.
    onUpgrade: (migrator, from, to) async {
      if ((from != 1 && from != 2) || to != 3) {
        throw StateError('No migration from schema $from to $to.');
      }
      const versionOne = {
        'local_profiles',
        'local_profile_selection',
        'projects',
        'categories',
        'tags',
        'tasks',
        'subtasks',
        'task_tags',
        'tasks_owner_project',
        'tasks_owner_category',
        'tasks_owner_status',
        'subtasks_owner_parent',
        'task_tags_owner_tag',
      };
      // Rebuilding time_sessions must not invoke foreign-key delete actions on
      // its dependent historical segments. Disable enforcement outside the
      // transaction, validate all references before commit, and restore it even
      // when migration fails. No application services exist during this window.
      await customStatement('PRAGMA foreign_keys = OFF');
      try {
        await transaction(() async {
          if (from == 1) {
            for (final entity in allSchemaEntities) {
              if (!versionOne.contains(entity.entityName)) {
                await migrator.create(entity);
              }
            }
          } else {
            await migrator.alterTable(TableMigration(timeSessions));
          }
          if ((await customSelect(
            'PRAGMA foreign_key_check',
          ).get()).isNotEmpty) {
            throw StateError(
              'Existing data violates relationship integrity; no migration was committed.',
            );
          }
        });
      } finally {
        await customStatement('PRAGMA foreign_keys = ON');
      }
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      final enabled = await customSelect('PRAGMA foreign_keys').getSingle();
      if (enabled.read<int>('foreign_keys') != 1) {
        throw StateError('This database connection must enforce foreign keys.');
      }
    },
  );

  /// Opens and validates the connection before application services are exposed.
  Future<void> initialize() async {
    await customSelect('SELECT 1').getSingle();
  }
}
