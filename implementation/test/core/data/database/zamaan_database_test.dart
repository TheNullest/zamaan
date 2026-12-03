// Behavior verification for zamaan database. Synthetic fixtures isolate rollback, mapping,
// integrity and lifecycle assertions from production data.
//
import 'dart:io';

import 'package:drift/native.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/data/database/open_database_native.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';

/// Creates synthetic profile data in the supplied test database for
/// relationship/constraint assertions.
Future<void> seedProfile(ZamaanDatabase db, String id) async {
  await db
      .into(db.localProfiles)
      .insert(
        LocalProfilesCompanion.insert(
          id: id,
          displayName: 'Local',
          createdAtMs: 1000,
        ),
      );
}

/// The throws constraint value used by zamaan_database_test. Its declared type
/// distinguishes metadata from workflow actions.
final throwsConstraint = throwsA(
  isA<SqliteException>().having(
    (error) => error.resultCode,
    'constraint code',
    19,
  ),
);

/// Creates synthetic task data in the supplied test database for relationship/constraint
/// assertions.
Future<void> seedTask(
  ZamaanDatabase db,
  String id, {
  String owner = 'owner',
}) async {
  await db.customStatement(
    '''INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms)
       VALUES (?,?,'Task',0,0,'medium','pending',1000)''',
    [id, owner],
  );
}

/// Counts a suite-controlled table to assert rollback/constraint outcomes.
Future<int> count(ZamaanDatabase db, String table) async =>
    (await db.customSelect('SELECT count(*) AS total FROM $table').getSingle())
        .read<int>('total');

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
  // Arrange only synthetic records/connections. Assertions below exercise the
  // named success/failure scenarios; teardown must never remove live user data.
  // This suite deliberately opens independent in-memory and file executors.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late ZamaanDatabase db;

  setUp(() async {
    db = ZamaanDatabase(NativeDatabase.memory());
    await db.initialize();
    await seedProfile(db, 'owner');
    await seedProfile(db, 'other');
  });

  tearDown(() => db.close());

  test(
    'new storage initializes a versioned schema with enforced foreign keys',
    () async {
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.data.values.single, db.schemaVersion);
      expect(await count(db, 'local_profiles'), 2);
      expect(
        (await db.customSelect('PRAGMA foreign_key_check').get()),
        isEmpty,
      );
    },
  );

  test('profile selection is atomic with profile creation', () async {
    await expectLater(
      db.transaction(() async {
        await seedProfile(db, 'new-profile');
        await db.customStatement(
          'INSERT INTO local_profile_selection(profile_id) VALUES (?)',
          ['new-profile'],
        );
        throw StateError('Injected failure before commit');
      }),
      throwsStateError,
    );
    expect(await count(db, 'local_profiles'), 2);
    expect(await count(db, 'local_profile_selection'), 0);
  });

  test('related task and subtask writes roll back together', () async {
    await expectLater(
      db.transaction(() async {
        await seedTask(db, 'task');
        await db.customStatement(
          '''INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms)
             VALUES ('child','owner','task','Child','medium','pending',1000)''',
        );
        throw StateError('Injected failure after child insert');
      }),
      throwsStateError,
    );
    expect(await count(db, 'tasks'), 0);
    expect(await count(db, 'subtasks'), 0);
  });

  test(
    'cross-profile parent relationships and dangling references are rejected',
    () async {
      await seedTask(db, 'task');
      for (final parent in ['task', 'missing']) {
        await expectLater(
          db.customStatement(
            '''INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms)
             VALUES ('child','other',?,'Child','medium','pending',1000)''',
            [parent],
          ),
          throwsConstraint,
        );
      }
      expect(await count(db, 'subtasks'), 0);
    },
  );

  test('subtasks inherit context and block implicit destructive deletion', () async {
    await db.customStatement(
      "INSERT INTO projects(id,owner_id,title,color_code,icon_code,created_at_ms) VALUES ('project','owner','Project',0,0,1000)",
    );
    await seedTask(db, 'task');
    await db.customStatement(
      "UPDATE tasks SET project_id='project' WHERE id='task'",
    );
    await db.customStatement(
      "INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms) VALUES ('child','owner','task','Child','medium','pending',1000)",
    );
    final context = await db
        .customSelect(
          'SELECT t.project_id FROM subtasks s JOIN tasks t ON t.id=s.task_id',
        )
        .getSingle();
    expect(context.read<String>('project_id'), 'project');
    await expectLater(
      db.customStatement("DELETE FROM tasks WHERE id='task'"),
      throwsConstraint,
    );
    expect(await count(db, 'tasks'), 1);
    expect(await count(db, 'subtasks'), 1);
  });

  test(
    'native file reopening preserves local data without using Hive paths',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'zamaan-drift-test-',
      );
      final file = File(
        '${directory.path}${Platform.pathSeparator}test.sqlite',
      );
      var fileDb = ZamaanDatabase(openNativeDatabase(file));
      try {
        await fileDb.initialize();
        await seedProfile(fileDb, 'persisted');
        await fileDb.close();
        fileDb = ZamaanDatabase(openNativeDatabase(file));
        await fileDb.initialize();
        final rows = await fileDb.select(fileDb.localProfiles).get();
        expect(rows.single.id, 'persisted');
      } finally {
        await fileDb.close();
        // Only this test's newly created, explicit temporary directory is removed.
        await directory.delete(recursive: true);
      }
    },
  );
}
