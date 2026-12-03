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
        3,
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
          3,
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
}
