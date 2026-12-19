// Behavior verification for migration. Synthetic fixtures isolate rollback, mapping,
// integrity and lifecycle assertions from production data.
//
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:zamaan/core/data/database/zamaan_database.dart';

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
  // Legacy stores have current estimates without dated revisions. v12 can
  // additionally retain a child archive marker. Use disposable derived stores.
  for (final version in [11, 12]) {
    test(
      'v$version upgrade preserves legacy estimates and child archive evidence',
      () async {
        final folder = await Directory.systemTemp.createTemp(
          'zamaan-v11-to-v12-',
        );
        final file = File('${folder.path}/v11.sqlite');
        try {
          final current = ZamaanDatabase(NativeDatabase(file));
          await current.initialize();
          await current.close();
          final raw = sqlite.sqlite3.open(file.path);
          try {
            raw.execute('''
          DROP TABLE work_effort_revisions;
${version == 11 ? 'DROP TABLE subtask_archives;' : ''}
          INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES('owner','Local',0);
          INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms)
            VALUES('task','owner','Original',0,1,'medium','done',0);
          INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms)
            VALUES('child','owner','task','Chapter','medium','done',0);
          INSERT INTO work_effort_estimates VALUES('subtask:child','owner',NULL,'child',25);
${version == 12 ? "INSERT INTO subtask_archives VALUES('child','owner');" : ''}
          PRAGMA user_version=$version;
        ''');
          } finally {
            raw.close();
          }
          final reopened = ZamaanDatabase(NativeDatabase(file));
          try {
            await reopened.initialize();
            expect(
              (await reopened.customSelect('PRAGMA user_version').getSingle())
                  .data
                  .values
                  .single,
              13,
            );
            expect(
              (await reopened
                      .customSelect('SELECT status_code FROM subtasks')
                      .getSingle())
                  .read<String>('status_code'),
              'done',
            );
            expect(
              (await reopened
                      .customSelect('SELECT minutes FROM work_effort_estimates')
                      .getSingle())
                  .read<int>('minutes'),
              25,
            );
            expect(
              await reopened
                  .customSelect('SELECT * FROM subtask_archives')
                  .get(),
              hasLength(version == 12 ? 1 : 0),
            );
            expect(
              await reopened
                  .customSelect('SELECT * FROM work_effort_revisions')
                  .get(),
              isEmpty,
            );
            expect(
              await reopened.customSelect('PRAGMA foreign_key_check').get(),
              isEmpty,
            );
          } finally {
            await reopened.close();
          }
        } finally {
          await folder.delete(recursive: true);
        }
      },
    );
  }

  // A v13 collision occurs after the v12 additive step. The entire upgrade
  // must roll back, preserving the old version and existing data verbatim.
  test(
    'v11 upgrade rejects a conflicting effort revision log atomically',
    () async {
      final folder = await Directory.systemTemp.createTemp(
        'zamaan-v13-conflict-',
      );
      final file = File('${folder.path}/v11.sqlite');
      try {
        final current = ZamaanDatabase(NativeDatabase(file));
        await current.initialize();
        await current.close();
        final raw = sqlite.sqlite3.open(file.path);
        try {
          raw.execute('''
          DROP TABLE work_effort_revisions;
          DROP TABLE subtask_archives;
          CREATE TABLE work_effort_revisions(unexpected TEXT);
          INSERT INTO work_effort_revisions VALUES('keep');
          INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES('owner','Local',0);
          INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms)
            VALUES('task','owner','Original',0,1,'medium','done',0);
          INSERT INTO work_effort_estimates VALUES('task:task','owner','task',NULL,25);
          PRAGMA user_version=11;
        ''');
        } finally {
          raw.close();
        }
        final upgrade = ZamaanDatabase(NativeDatabase(file));
        try {
          await expectLater(upgrade.initialize(), throwsA(isA<StateError>()));
        } finally {
          await upgrade.close();
        }
        final reopened = sqlite.sqlite3.open(file.path);
        try {
          expect(
            reopened.select('PRAGMA user_version').single.values.single,
            11,
          );
          expect(
            reopened.select(
              "SELECT name FROM sqlite_master WHERE name='subtask_archives'",
            ),
            isEmpty,
          );
          expect(
            reopened
                .select('SELECT unexpected FROM work_effort_revisions')
                .single['unexpected'],
            'keep',
          );
          expect(
            reopened
                .select('SELECT minutes FROM work_effort_estimates')
                .single['minutes'],
            25,
          );
          expect(
            reopened
                .select('SELECT status_code FROM tasks')
                .single['status_code'],
            'done',
          );
          expect(reopened.select('PRAGMA foreign_key_check'), isEmpty);
        } finally {
          reopened.close();
        }
      } finally {
        await folder.delete(recursive: true);
      }
    },
  );

  test('v10 upgrade retains legacy time and leaves organization and effort unknown', () async {
    final folder = await Directory.systemTemp.createTemp('zamaan-v10-to-v11-');
    final file = File('${folder.path}/v10.sqlite');
    try {
      final current = ZamaanDatabase(NativeDatabase(file));
      await current.initialize();
      await current.close();
      final raw = sqlite.sqlite3.open(file.path);
      try {
        // Removing the additive v11 and v12 tables reconstructs v10 without
        // rewriting frozen historical fixtures.
        raw.execute('''
          DROP TABLE work_effort_revisions;
          DROP TABLE subtask_archives;
          DROP TABLE time_organization_attributions;
          DROP TABLE work_effort_estimates;
          DROP TABLE schedule_lifecycle_cutoffs;
          INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES('owner','Local',0);
          INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms)
            VALUES('task','owner','Original',0,1,'medium','done',0);
          INSERT INTO time_sessions VALUES('session','owner','task',NULL,NULL,'stopped','timer',1000);
          INSERT INTO time_segments VALUES('segment','owner','session',1000,2000);
          PRAGMA user_version=10;
        ''');
      } finally {
        raw.close();
      }
      final reopened = ZamaanDatabase(NativeDatabase(file));
      try {
        await reopened.initialize();
        expect(
          (await reopened.customSelect('PRAGMA user_version').getSingle())
              .data
              .values
              .single,
          13,
        );
        expect(
          (await reopened
                  .customSelect('SELECT ended_at_ms FROM time_segments')
                  .getSingle())
              .read<int>('ended_at_ms'),
          2000,
        );
        expect(
          (await reopened
                  .customSelect('SELECT status_code FROM tasks')
                  .getSingle())
              .read<String>('status_code'),
          'done',
        );
        for (final table in const [
          'time_organization_attributions',
          'work_effort_estimates',
          'schedule_lifecycle_cutoffs',
        ]) {
          expect(
            await reopened.customSelect('SELECT * FROM $table').get(),
            isEmpty,
          );
        }
        expect(
          await reopened.customSelect('PRAGMA foreign_key_check').get(),
          isEmpty,
        );
      } finally {
        await reopened.close();
      }
    } finally {
      await folder.delete(recursive: true);
    }
  });

  // Reconstruct the exact published v9 shape from the immutable v8 fixture
  // and its additive deadline DDL. Keep all old fixtures unchanged.
  for (final conflict in [false, true]) {
    test(
      'v9 clock migration ${conflict ? "rolls back a collision" : "preserves original history"}',
      () async {
        final folder = await Directory.systemTemp.createTemp(
          'zamaan-clock-v10-',
        );
        final file = File('${folder.path}/v9.sqlite');
        try {
          final raw = sqlite.sqlite3.open(file.path);
          try {
            raw.execute(
              await File('test/fixtures/schema_v8.sql').readAsString(),
            );
            raw.execute('''
CREATE TABLE work_deadlines (
  id TEXT NOT NULL PRIMARY KEY,
  owner_id TEXT NOT NULL REFERENCES local_profiles(id) ON DELETE RESTRICT,
  task_id TEXT,
  subtask_id TEXT,
  civil_day INTEGER NOT NULL CHECK(civil_day BETWEEN -719162 AND 2932896),
  minute_of_day INTEGER,
  timezone_id TEXT,
  due_ms INTEGER,
  CHECK((task_id IS NOT NULL AND subtask_id IS NULL AND id='task:'||task_id)
    OR (subtask_id IS NOT NULL AND task_id IS NULL AND id='subtask:'||subtask_id)),
  CHECK((minute_of_day IS NULL AND timezone_id IS NULL AND due_ms IS NULL)
    OR (minute_of_day IS NOT NULL AND minute_of_day BETWEEN 0 AND 1439
      AND timezone_id IS NOT NULL AND length(timezone_id)>0 AND due_ms IS NOT NULL
      AND abs(due_ms - (civil_day*86400000 + minute_of_day*60000))<=93600000)),
  FOREIGN KEY(task_id,owner_id) REFERENCES tasks(id,owner_id) ON DELETE CASCADE,
  FOREIGN KEY(subtask_id,owner_id) REFERENCES subtasks(id,owner_id) ON DELETE CASCADE
);
          INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES('owner','Local',0);
          INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES('task','owner','Existing',0,1,'medium','pending',0);
          INSERT INTO time_sessions VALUES('timer','owner','task',NULL,NULL,'running','timer',1000);
          INSERT INTO time_segments VALUES('open','owner','timer',1000,NULL);
          INSERT INTO work_deadlines VALUES('task:task','owner','task',NULL,21916,NULL,NULL,NULL);
          PRAGMA user_version=9;
          ''');
            if (conflict) {
              raw.execute(
                'CREATE TABLE timer_clock_events(unexpected INTEGER)',
              );
            }
          } finally {
            raw.close();
          }
          final db = ZamaanDatabase(NativeDatabase(file));
          try {
            if (conflict) {
              await expectLater(db.initialize(), throwsA(isA<StateError>()));
            } else {
              await db.initialize();
              expect(
                await db.customSelect('SELECT * FROM timer_clock_events').get(),
                isEmpty,
              );
              expect(
                await db.customSelect('PRAGMA foreign_key_check').get(),
                isEmpty,
              );
            }
          } finally {
            await db.close();
          }
          final reopened = sqlite.sqlite3.open(file.path);
          try {
            expect(
              reopened.select('PRAGMA user_version').single.values.single,
              conflict ? 9 : 13,
            );
            expect(
              reopened
                  .select(
                    'SELECT id,started_at_ms,ended_at_ms FROM time_segments',
                  )
                  .single,
              {'id': 'open', 'started_at_ms': 1000, 'ended_at_ms': null},
            );
            expect(
              reopened.select('SELECT id FROM work_deadlines').single['id'],
              'task:task',
            );
            if (conflict) {
              expect(
                reopened
                    .select('PRAGMA table_info(timer_clock_events)')
                    .single['name'],
                'unexpected',
              );
            }
          } finally {
            reopened.close();
          }
        } finally {
          await folder.delete(recursive: true);
        }
      },
    );
  }
  // Frozen v8 bytes are copied from the exact published schema object; only
  // the new table may appear on upgrade. Conflicts preserve the old version.
  for (final conflict in [false, true]) {
    test(
      'v8 deadline migration ${conflict ? "rolls back a collision" : "preserves existing work"}',
      () async {
        final folder = await Directory.systemTemp.createTemp('zamaan-v9-');
        final file = File('${folder.path}/v8.sqlite');
        try {
          final raw = sqlite.sqlite3.open(file.path);
          try {
            raw.execute(
              await File('test/fixtures/schema_v8.sql').readAsString(),
            );
            raw.execute(
              "INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES('owner','Local',0)",
            );
            raw.execute(
              "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES('task','owner','Existing',0,1,'medium','done',0)",
            );
            raw.execute('PRAGMA user_version=8');
            if (conflict) {
              raw.execute('CREATE TABLE work_deadlines(unexpected INTEGER)');
            }
          } finally {
            raw.close();
          }
          final db = ZamaanDatabase(NativeDatabase(file));
          try {
            if (conflict) {
              await expectLater(db.initialize(), throwsA(isA<StateError>()));
            } else {
              await db.initialize();
              expect(
                await db.customSelect('SELECT * FROM work_deadlines').get(),
                isEmpty,
              );
              expect(
                (await db.customSelect('PRAGMA user_version').getSingle())
                    .data
                    .values
                    .single,
                13,
              );
              expect(
                await db.customSelect('PRAGMA foreign_key_check').get(),
                isEmpty,
              );
              expect(
                (await db
                        .customSelect('SELECT status_code FROM tasks')
                        .getSingle())
                    .data
                    .values
                    .single,
                'done',
              );
            }
          } finally {
            await db.close();
          }
          final reopened = sqlite.sqlite3.open(file.path);
          try {
            expect(
              reopened.select('PRAGMA user_version').single.values.single,
              conflict ? 8 : 13,
            );
            expect(
              reopened.select('SELECT title FROM tasks').single.values.single,
              'Existing',
            );
            if (conflict) {
              expect(
                reopened
                    .select('PRAGMA table_info(work_deadlines)')
                    .single['name'],
                'unexpected',
              );
            }
          } finally {
            reopened.close();
          }
        } finally {
          await folder.delete(recursive: true);
        }
      },
    );
  }

  test(
    'v4 upgrades without changing active overrides or original identities',
    () async {
      // The fixture is the frozen published v4 schema, with a synthetic
      // version-seven skip and its original structured identity.
      final folder = await Directory.systemTemp.createTemp('zamaan-v4-');
      final file = File('${folder.path}/v4.sqlite');
      try {
        final raw = sqlite.sqlite3.open(file.path);
        try {
          raw.execute(await File('test/fixtures/schema_v4.sql').readAsString());
          raw.execute('''
          PRAGMA foreign_keys=ON;
          INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES ('owner','Local',0);
          INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms)
            VALUES ('task','owner','Task',0,1,'medium','pending',0);
          INSERT INTO schedules VALUES ('series','owner','task',NULL,1);
          INSERT INTO schedule_revisions(schedule_id,owner_id,revision,calendar_code,anchor_date,shape,weekdays_mask,created_at_ms)
            VALUES ('series','owner',1,'gregorian','2030-01-02','date',0,0);
          INSERT INTO schedule_segments VALUES ('series',1,'owner',1,NULL,NULL,NULL,1);
          INSERT INTO scheduled_occurrences(id,owner_id,schedule_id,schedule_revision,nominal_key,
            origin_revision,original_slot,shape,civil_day,status)
            VALUES ('slot','owner','series',1,'v1:1:gregorian:2030-01-02/date',1,
              '2030-01-02/date','date',21916,'planned');
          INSERT INTO schedule_exceptions(schedule_id,nominal_key,owner_id,version,kind)
            VALUES ('series','v1:1:gregorian:2030-01-02/date','owner',7,'skip');
          PRAGMA user_version=4;
        ''');
        } finally {
          raw.close();
        }
        final database = ZamaanDatabase(NativeDatabase(file));
        try {
          await database.initialize();
          final row = await database.customSelect('''
          SELECT o.id,o.nominal_key,o.restored_exception_version,e.version,e.kind
          FROM scheduled_occurrences o JOIN schedule_exceptions e USING(schedule_id,nominal_key,owner_id)
        ''').getSingle();
          expect(row.data, {
            'id': 'slot',
            'nominal_key': 'v1:1:gregorian:2030-01-02/date',
            'restored_exception_version': 0,
            'version': 7,
            'kind': 'skip',
          });
          expect(
            (await database.customSelect('PRAGMA user_version').getSingle())
                .data
                .values
                .single,
            13,
          );
          expect(
            await database.customSelect('PRAGMA foreign_key_check').get(),
            isEmpty,
          );
        } finally {
          await database.close();
        }
      } finally {
        await folder.delete(recursive: true);
      }
    },
  );

  test('v5 upgrades without inventing a historical cutoff or resetting a restore token', () async {
    // Reconstruct the reviewed v5 schema exactly from the frozen v4 fixture
    // and its only additive column. Use a disposable file and reopen it.
    final folder = await Directory.systemTemp.createTemp('zamaan-v5-');
    final file = File('${folder.path}/v5.sqlite');
    try {
      final raw = sqlite.sqlite3.open(file.path);
      try {
        raw.execute(await File('test/fixtures/schema_v4.sql').readAsString());
        raw.execute('''
          PRAGMA foreign_keys=ON;
          ALTER TABLE scheduled_occurrences ADD COLUMN restored_exception_version INTEGER NOT NULL
            DEFAULT 0 CHECK(restored_exception_version>=0);
          INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES ('owner','Local',0);
          INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms)
            VALUES ('task','owner','Task',0,1,'medium','pending',0);
          INSERT INTO schedules VALUES ('series','owner','task',NULL,1);
          INSERT INTO schedule_revisions(schedule_id,owner_id,revision,calendar_code,anchor_date,shape,weekdays_mask,created_at_ms)
            VALUES ('series','owner',1,'gregorian','2030-01-02','date',0,0);
          INSERT INTO schedule_segments VALUES ('series',1,'owner',1,NULL,NULL,NULL,1);
          INSERT INTO scheduled_occurrences(id,owner_id,schedule_id,schedule_revision,nominal_key,
            origin_revision,original_slot,shape,civil_day,status,restored_exception_version)
            VALUES ('slot','owner','series',1,'v1:1:gregorian:2030-01-02/date',1,
              '2030-01-02/date','date',21916,'planned',8);
          PRAGMA user_version=5;
        ''');
      } finally {
        raw.close();
      }
      final database = ZamaanDatabase(NativeDatabase(file));
      try {
        await database.initialize();
        final row = await database.customSelect('''
          SELECT o.id,o.restored_exception_version,g.historical,g.historical_device_zone
          FROM scheduled_occurrences o JOIN schedule_segments g
            ON o.schedule_id=g.schedule_id AND o.schedule_revision=g.revision
        ''').getSingle();
        expect(row.data, {
          'id': 'slot',
          'restored_exception_version': 8,
          'historical': 0,
          'historical_device_zone': null,
        });
        expect(
          (await database.customSelect('PRAGMA user_version').getSingle())
              .data
              .values
              .single,
          13,
        );
        expect(
          await database.customSelect('PRAGMA foreign_key_check').get(),
          isEmpty,
        );
      } finally {
        await database.close();
      }
    } finally {
      await folder.delete(recursive: true);
    }
  });

  // Arrange only synthetic records/connections. Assertions below exercise the
  // named success/failure scenarios; teardown must never remove live user data.
  test('v2 upgrade retains timers, manual records, corrections and foreign keys', () async {
    final folder = await Directory.systemTemp.createTemp('zamaan-v2-upgrade-');
    final file = File('${folder.path}/v2.sqlite');
    final raw = sqlite.sqlite3.open(file.path);
    raw.execute(await File('test/fixtures/schema_v2.sql').readAsString());
    raw.execute(
      "INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES ('owner','Local',0)",
    );
    raw.execute(
      "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task','owner','Task',0,1,'medium','pending',0)",
    );
    raw.execute(
      "INSERT INTO time_sessions VALUES ('timer','owner','task',NULL,NULL,'running','timer',0)",
    );
    raw.execute(
      "INSERT INTO time_segments VALUES ('active','owner','timer',1000,NULL)",
    );
    raw.execute(
      "INSERT INTO time_sessions VALUES ('manual','owner','task',NULL,NULL,'stopped','manual',0)",
    );
    raw.execute(
      "INSERT INTO time_segments VALUES ('segment','owner','manual',100,200)",
    );
    raw.execute(
      "INSERT INTO time_corrections VALUES ('segment',1,110,220,'Reason',300)",
    );
    raw.execute('PRAGMA user_version=2');
    raw.close();
    var db = ZamaanDatabase(
      NativeDatabase(
        file,
        setup: (connection) => connection.execute('PRAGMA foreign_keys=ON'),
      ),
    );
    try {
      await db.initialize();
      expect(
        (await db.customSelect('PRAGMA user_version').getSingle())
            .data
            .values
            .single,
        13,
      );
      expect(
        (await db.customSelect('SELECT * FROM time_sessions').get()).length,
        2,
      );
      expect(
        (await db
                .customSelect(
                  "SELECT state FROM time_sessions WHERE id='timer'",
                )
                .getSingle())
            .read<String>('state'),
        'running',
      );
      expect(
        (await db
                .customSelect(
                  "SELECT ended_at_ms FROM time_segments WHERE id='active'",
                )
                .getSingle())
            .readNullable<int>('ended_at_ms'),
        isNull,
      );
      expect(
        (await db
                .customSelect('SELECT reason FROM time_corrections')
                .getSingle())
            .read<String>('reason'),
        'Reason',
      );
      expect(
        (await db
                .customSelect(
                  "SELECT ended_at_ms FROM effective_time_segments WHERE id='segment'",
                )
                .getSingle())
            .read<int>('ended_at_ms'),
        220,
      );
      await db.customStatement(
        "INSERT INTO time_sessions VALUES ('standalone','owner',NULL,NULL,NULL,'stopped','manual',0)",
      );
      await expectLater(
        db.customStatement(
          "INSERT INTO time_sessions VALUES ('unassigned-timer','owner',NULL,NULL,NULL,'running','timer',0)",
        ),
        throwsA(isA<sqlite.SqliteException>()),
      );
      await expectLater(
        db.customStatement(
          "INSERT INTO time_sessions VALUES ('second-timer','owner','task',NULL,NULL,'running','timer',0)",
        ),
        throwsA(isA<sqlite.SqliteException>()),
      );
      await expectLater(
        db.customStatement(
          "INSERT INTO time_segments VALUES ('dangling','owner','missing',0,1)",
        ),
        throwsA(isA<sqlite.SqliteException>()),
      );
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
      await db.close();
      db = ZamaanDatabase(
        NativeDatabase(
          file,
          setup: (connection) => connection.execute('PRAGMA foreign_keys=ON'),
        ),
      );
      await db.initialize();
      expect(
        (await db.customSelect('SELECT * FROM time_sessions').get()).length,
        3,
      );
    } finally {
      await db.close();
      await folder.delete(recursive: true);
    }
  });

  test('failed v2 migration rolls back table rebuild and retains version and records', () async {
    final folder = await Directory.systemTemp.createTemp('zamaan-v2-failed-');
    final file = File('${folder.path}/v2.sqlite');
    var raw = sqlite.sqlite3.open(file.path);
    raw.execute(await File('test/fixtures/schema_v2.sql').readAsString());
    raw.execute(
      "INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES ('owner','Local',0)",
    );
    // Deliberately malformed fixture; migration must detect it before committing.
    raw.execute(
      "INSERT INTO time_segments VALUES ('orphan','owner','missing',0,1)",
    );
    final originalSchema = raw
        .select("SELECT sql FROM sqlite_master WHERE name='time_sessions'")
        .single['sql'];
    raw.execute('PRAGMA user_version=2');
    raw.close();
    final db = ZamaanDatabase(NativeDatabase(file));
    try {
      await expectLater(db.initialize(), throwsA(isA<StateError>()));
    } finally {
      await db.close();
    }
    raw = sqlite.sqlite3.open(file.path);
    try {
      expect(raw.select('PRAGMA user_version').single.values.single, 2);
      expect(
        raw
            .select("SELECT sql FROM sqlite_master WHERE name='time_sessions'")
            .single['sql'],
        originalSchema,
      );
      expect(raw.select('SELECT id FROM time_segments').single['id'], 'orphan');
      expect(
        raw.select(
          "SELECT name FROM sqlite_master WHERE name='tmp_for_copy_time_sessions'",
        ),
        isEmpty,
      );
    } finally {
      raw.close();
      await folder.delete(recursive: true);
    }
  });
  test(
    'failed migration rolls back newly created tables and preserves v1 data',
    () async {
      final folder = await Directory.systemTemp.createTemp(
        'zamaan-failed-upgrade-',
      );
      final file = File('${folder.path}/v1.sqlite');
      var raw = sqlite.sqlite3.open(file.path);
      raw.execute(await File('test/fixtures/schema_v1.sql').readAsString());
      raw.execute(
        "INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES ('profile','Local',123)",
      );
      // A conflicting late table injects a DDL failure after earlier v2 tables.
      raw.execute('CREATE TABLE time_sessions (unexpected INTEGER)');
      raw.execute('PRAGMA user_version=1');
      raw.close();
      final db = ZamaanDatabase(NativeDatabase(file));
      try {
        await expectLater(
          db.initialize(),
          throwsA(isA<sqlite.SqliteException>()),
        );
      } finally {
        await db.close();
      }
      raw = sqlite.sqlite3.open(file.path);
      try {
        expect(raw.select('PRAGMA user_version').single.values.single, 1);
        expect(
          raw.select('SELECT id FROM local_profiles').single['id'],
          'profile',
        );
        expect(
          raw.select(
            "SELECT name FROM sqlite_master WHERE name='quantity_units'",
          ),
          isEmpty,
        );
      } finally {
        raw.close();
        await folder.delete(recursive: true);
      }
    },
  );
  test(
    'newer database versions are rejected without resetting their records',
    () async {
      final folder = await Directory.systemTemp.createTemp(
        'zamaan-newer-schema-',
      );
      final file = File('${folder.path}/future.sqlite');
      var raw = sqlite.sqlite3.open(file.path);
      raw.execute(await File('test/fixtures/schema_v1.sql').readAsString());
      raw.execute(
        "INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES ('profile','Local',123)",
      );
      raw.execute('PRAGMA user_version=99');
      raw.close();
      final db = ZamaanDatabase(NativeDatabase(file));
      try {
        await expectLater(db.initialize(), throwsA(isA<StateError>()));
      } finally {
        await db.close();
      }
      raw = sqlite.sqlite3.open(file.path);
      try {
        expect(raw.select('PRAGMA user_version').single.values.single, 99);
        expect(
          raw.select('SELECT id FROM local_profiles').single['id'],
          'profile',
        );
      } finally {
        raw.close();
        await folder.delete(recursive: true);
      }
    },
  );
  test(
    'production v1 fixture upgrades without altering identity or task records',
    () async {
      final folder = await Directory.systemTemp.createTemp('zamaan-migration-');
      final file = File('${folder.path}/v1.sqlite');
      final raw = sqlite.sqlite3.open(file.path);
      raw.execute(await File('test/fixtures/schema_v1.sql').readAsString());
      raw.execute(
        "INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES ('profile','Local',123)",
      );
      raw.execute(
        "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task','profile','Existing task',0,1,'medium','pending',123)",
      );
      raw.execute('PRAGMA user_version=1');
      raw.close();
      final db = ZamaanDatabase(NativeDatabase(file));
      try {
        await db.initialize();
        expect(
          (await db.customSelect('PRAGMA user_version').getSingle())
              .data
              .values
              .single,
          13,
        );
        expect((await db.select(db.tasks).get()).single.title, 'Existing task');
        expect(
          (await db.customSelect('PRAGMA foreign_key_check').get()),
          isEmpty,
        );
        expect(
          (await db.customSelect('PRAGMA integrity_check').getSingle())
              .data
              .values
              .single,
          'ok',
        );
        final expected = db.allSchemaEntities.map((e) => e.entityName).toSet();
        final actual =
            (await db
                    .customSelect(
                      "SELECT name FROM sqlite_master WHERE name NOT LIKE 'sqlite_%'",
                    )
                    .get())
                .map((r) => r.read<String>('name'))
                .toSet();
        expect(actual, containsAll(expected));
      } finally {
        await db.close();
        await folder.delete(recursive: true);
      }
    },
  );
  for (final version in [2, 3]) {
    test(
      'v$version retains opaque schedule identity, legacy placement and activity',
      () async {
        final folder = await Directory.systemTemp.createTemp(
          'zamaan-schedule-migration-',
        );
        final file = File('${folder.path}/legacy.sqlite');
        final raw = sqlite.sqlite3.open(file.path);
        try {
          raw.execute(
            await File('test/fixtures/schema_v$version.sql').readAsString(),
          );
          raw.execute('''
          PRAGMA foreign_keys=ON;
          INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES ('owner','Local',0);
          INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms)
            VALUES ('task','owner','Task',0,1,'medium','pending',0);
          INSERT INTO schedules VALUES ('series','owner','task',NULL,2);
          INSERT INTO schedule_revisions VALUES ('series','owner',1,'jalali','monthly',2,NULL,'1404-12-30',
            540,7,'device',NULL,'clamp',5,0);
          INSERT INTO schedule_revisions VALUES ('series','owner',2,'gregorian','weekly',1,NULL,'2026-01-01',
            600,0,'fixed','UTC','skip',NULL,1);
          INSERT INTO scheduled_occurrences VALUES ('opaque','owner','series',1,CAST(X'D8B1002F3230' AS TEXT),
            100,200,'Asia/Tehran','cancelled');
          INSERT INTO quantity_units VALUES ('pages','owner','Pages',0);
          INSERT INTO task_goals VALUES ('goal','owner','task',NULL,'quantity','occurrence',1);
          INSERT INTO goal_revisions VALUES ('goal','owner',1,10,'pages',0);
          INSERT INTO goal_progress VALUES ('progress','owner','goal',1,'opaque',3,NULL,300);
          INSERT INTO time_sessions VALUES ('time','owner','task',NULL,'opaque','stopped','manual',0);
          INSERT INTO time_segments VALUES ('segment','owner','time',110,180);
          INSERT INTO time_corrections VALUES ('segment',1,115,185,'Correction',300);
          PRAGMA user_version=$version;
        ''');
        } finally {
          raw.close();
        }

        // Reopen the same test-owned SQLite file; legacy records must remain
        // authoritative, including peculiar selectors and arbitrary key bytes.
        try {
          for (var open = 0; open < 2; open++) {
            final db = ZamaanDatabase(NativeDatabase(file));
            try {
              await db.initialize();
              final occurrence = await db.customSelect('''
              SELECT id,schedule_id,schedule_revision,hex(nominal_key) AS key_bytes,status,
                start_ms,end_ms,resolved_timezone,shape,original_slot,origin_revision,civil_day
              FROM scheduled_occurrences
            ''').getSingle();
              expect(occurrence.data, {
                'id': 'opaque',
                'schedule_id': 'series',
                'schedule_revision': 1,
                'key_bytes': 'D8B1002F3230',
                'status': 'cancelled',
                'start_ms': 100,
                'end_ms': 200,
                'resolved_timezone': 'Asia/Tehran',
                'shape': 'legacy',
                'original_slot': null,
                'origin_revision': null,
                'civil_day': null,
              });
              final revisions = await db.customSelect('''
              SELECT revision,anchor_date,weekdays_mask,occurrence_limit,shape
              FROM schedule_revisions ORDER BY revision
            ''').get();
              expect(revisions.map((r) => r.read<int>('weekdays_mask')), [
                7,
                0,
              ]);
              expect(revisions.first.read<int>('occurrence_limit'), 5);
              expect(revisions.first.read<String>('anchor_date'), '1404-12-30');
              expect(
                await db.customSelect('SELECT * FROM schedule_segments').get(),
                isEmpty,
              );
              final links = await db.customSelect('''
              SELECT s.occurrence_id,p.occurrence_id AS goal_occurrence,g.current_revision,
                p.delta_value,e.ended_at_ms
              FROM time_sessions s JOIN effective_time_segments e ON e.session_id=s.id
              JOIN goal_progress p ON p.occurrence_id=s.occurrence_id JOIN task_goals g ON g.id=p.goal_id
            ''').getSingle();
              expect(links.data, {
                'occurrence_id': 'opaque',
                'goal_occurrence': 'opaque',
                'current_revision': 1,
                'delta_value': 3,
                'ended_at_ms': 185,
              });
              expect(
                await db.customSelect('PRAGMA foreign_key_check').get(),
                isEmpty,
              );
            } finally {
              await db.close();
            }
          }
        } finally {
          await folder.delete(recursive: true);
        }
      },
    );
  }

  test('late v3 scheduling DDL failure rolls back both rebuilt tables', () async {
    final folder = await Directory.systemTemp.createTemp('zamaan-v3-rollback-');
    final file = File('${folder.path}/legacy.sqlite');
    final raw = sqlite.sqlite3.open(file.path);
    try {
      raw.execute(await File('test/fixtures/schema_v3.sql').readAsString());
      // A late name collision forces failure after revision/occurrence rebuild.
      raw.execute('CREATE TABLE schedule_exceptions (original INTEGER)');
      raw.execute('INSERT INTO schedule_exceptions VALUES (17)');
      raw.execute('PRAGMA user_version=3');
    } finally {
      raw.close();
    }
    try {
      final db = ZamaanDatabase(NativeDatabase(file));
      try {
        await expectLater(db.initialize(), throwsA(isA<StateError>()));
      } finally {
        await db.close();
      }
      final reopened = sqlite.sqlite3.open(file.path);
      try {
        expect(reopened.select('PRAGMA user_version').single.values.single, 3);
        expect(
          reopened
              .select('PRAGMA table_info(schedule_revisions)')
              .map((c) => c['name']),
          isNot(contains('shape')),
        );
        expect(
          reopened
              .select('PRAGMA table_info(scheduled_occurrences)')
              .map((c) => c['name']),
          isNot(contains('civil_day')),
        );
        expect(
          reopened
              .select('SELECT original FROM schedule_exceptions')
              .single['original'],
          17,
        );
        expect(
          reopened.select(
            "SELECT name FROM sqlite_master WHERE name='schedule_segments'",
          ),
          isEmpty,
        );
      } finally {
        reopened.close();
      }
    } finally {
      await folder.delete(recursive: true);
    }
  });
}
