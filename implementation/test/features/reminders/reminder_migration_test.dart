import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';
import 'package:zamaan/features/reminders/data/drift_reminder_repository.dart';
import 'package:zamaan/features/reminders/domain/reminder_intent.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_schedule_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/work_record_access.dart';
import 'package:zamaan/features/task_center/data/timezone/iana_schedule_timezones.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_temporal_resolver.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';

/// Builds a disposable v7 database from the protected checkpoint schema.
/// Historical placements, sessions and bindings have distinct exact IDs.
Future<void> _fixture(
  File file, {
  bool conflict = false,
  bool brokenLink = false,
}) async {
  final raw = sqlite.sqlite3.open(file.path);
  try {
    raw.execute(await File('test/fixtures/schema_v7.sql').readAsString());
    raw.execute('''
      PRAGMA foreign_keys=ON;
      INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES ('owner','Local',0),('foreign','Other',0);
      INSERT INTO local_profile_selection(singleton_id,profile_id) VALUES (1,'owner');
      INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms)
        VALUES ('task','owner','Task',0,1,'medium','pending',0);
      INSERT INTO schedules VALUES ('series','owner','task',NULL,1);
      INSERT INTO schedule_revisions(schedule_id,owner_id,revision,calendar_code,anchor_date,shape,weekdays_mask,created_at_ms)
        VALUES ('series','owner',1,'gregorian','2030-01-02','date',0,0);
      INSERT INTO schedule_segments(schedule_id,revision,owner_id,origin_revision,active) VALUES ('series',1,'owner',1,1);
      INSERT INTO scheduled_occurrences(id,owner_id,schedule_id,schedule_revision,nominal_key,
        origin_revision,original_slot,shape,civil_day,status,retained,restored_exception_version)
        VALUES ('slot','owner','series',1,'v1:1:gregorian:2030-01-02/date',1,
          '2030-01-02/date','date',21916,'completed',1,9);
      INSERT INTO time_sessions(id,owner_id,task_id,occurrence_id,state,source,created_at_ms)
        VALUES ('session','owner','task','slot','stopped','manual',0);
      INSERT INTO time_segments VALUES ('segment','owner','session',1,60001);
      INSERT INTO task_goals VALUES ('goal','owner','task',NULL,'duration','occurrence',2);
      INSERT INTO goal_revisions VALUES ('goal','owner',1,60,NULL,0),('goal','owner',2,120,NULL,1);
      INSERT INTO occurrence_goal_bindings VALUES ('owner','goal','slot',1,1,'firstActivity');
      PRAGMA user_version=7;
    ''');
    if (conflict) {
      raw.execute('CREATE TABLE device_reminder_requests(unexpected TEXT)');
    }
    if (brokenLink) {
      raw.execute('PRAGMA foreign_keys=OFF');
      raw.execute(
        "UPDATE time_sessions SET occurrence_id='missing' WHERE id='session'",
      );
    }
  } finally {
    raw.close();
  }
}

/// Reads exact historical relationship fields without resolving or updating them.
Future<Map<String, Object?>> _history(ZamaanDatabase db) async =>
    (await db.customSelect('''
  SELECT o.id,o.civil_day,o.retained,o.restored_exception_version,t.id AS session,
    b.goal_id,b.goal_revision,g.current_revision FROM scheduled_occurrences o
    JOIN time_sessions t ON t.occurrence_id=o.id AND t.owner_id=o.owner_id
    JOIN occurrence_goal_bindings b ON b.occurrence_id=o.id AND b.owner_id=o.owner_id
    JOIN task_goals g ON g.id=b.goal_id AND g.owner_id=b.owner_id
''').getSingle()).data;

/// Exercises migration, stable operation IDs and restart across file handles.
void main() {
  test('v7 migration and native reopen preserve history, intent and pending request identity', () async {
    final folder = await Directory.systemTemp.createTemp(
      'zamaan-reminder-migration-',
    );
    final file = File('${folder.path}/v7.sqlite');
    try {
      await _fixture(file);
      Map<String, Object?>? before;
      int? id;
      // Separate native connections model a restart after storing an operation
      // reservation, before the corresponding platform call is acknowledged.
      for (var pass = 0; pass < 2; pass++) {
        final db = ZamaanDatabase(NativeDatabase(file));
        final sql = SqlStore(db);
        final identity = DriftLocalIdentity(sql);
        try {
          await db.initialize();
          await identity.load();
          expect(
            (await db.customSelect('PRAGMA user_version').getSingle())
                .data
                .values
                .single,
            12,
          );
          expect(
            await db.customSelect('PRAGMA foreign_key_check').get(),
            isEmpty,
          );
          final history = await _history(db);
          expect(history, {
            'id': 'slot',
            'civil_day': 21916,
            'retained': 1,
            'restored_exception_version': 9,
            'session': 'session',
            'goal_id': 'goal',
            'goal_revision': 1,
            'current_revision': 2,
          });
          final access = WorkRecordAccess(sql, identity);
          final schedules = DriftScheduleRepository(access);
          final reminders = DriftReminderRepository(
            access,
            schedules,
            const ScheduleTemporalResolver(
              timezones: IanaScheduleTimezones(),
              deviceTimezoneId: null,
            ),
          );
          final schedule = (await schedules.forTarget(WorkTarget.task('task')))
              .fold((failure) => throw failure, (value) => value.single);
          final trigger = ReminderDefinition(
            ReminderTrigger.civilTime,
            minutes: 580,
            zone: 'UTC',
          );
          final key = (
            owner: 'owner',
            occurrence: 'slot',
            trigger: trigger.key,
          );
          if (pass == 0) {
            before = history;
            expect(
              (await reminders.defaults(schedule)).getOrElse(() => [trigger]),
              isEmpty,
            );
            expect(await reminders.deviceRecords(), isEmpty);
            expect(
              await db
                  .customSelect('SELECT * FROM reminder_occurrence_settings')
                  .get(),
              isEmpty,
            );
            await expectLater(
              db.customStatement('''INSERT INTO reminder_schedule_settings
              VALUES ('series','foreign','[1,[]]')'''),
              throwsA(anything),
            );
            (await reminders.replaceDefaults(schedule, [
              trigger,
            ], expected: [])).fold((failure) => throw failure, (_) {});
            id = await reminders.reserve(key, '1900000000000/exact');
          } else {
            expect(history, before);
            expect((await reminders.defaults(schedule)).getOrElse(() => []), [
              trigger,
            ]);
            final record = (await reminders.deviceRecords()).single;
            expect(record.id, id);
            expect(record.acknowledged, isFalse);
            await reminders.clear(record.id);
            expect(
              await reminders.reserve(key, '1900000000000/approximate'),
              id,
            );
          }
        } finally {
          await identity.dispose();
          await db.close();
        }
      }
    } finally {
      await folder.delete(recursive: true);
    }
  });

  test(
    'unexpected v8 table is rejected without changing the v7 file',
    () async {
      final folder = await Directory.systemTemp.createTemp(
        'zamaan-reminder-rollback-',
      );
      final file = File('${folder.path}/conflict.sqlite');
      try {
        await _fixture(file, conflict: true);
        final db = ZamaanDatabase(NativeDatabase(file));
        try {
          await expectLater(db.initialize(), throwsA(anything));
        } finally {
          await db.close();
        }
        final raw = sqlite.sqlite3.open(file.path);
        try {
          expect(raw.select('PRAGMA user_version').single.values.single, 7);
          expect(
            raw.select(
              "SELECT name FROM sqlite_master WHERE name='reminder_schedule_settings'",
            ),
            isEmpty,
          );
          expect(
            raw
                .select('SELECT goal_revision FROM occurrence_goal_bindings')
                .single
                .values
                .single,
            1,
          );
        } finally {
          raw.close();
        }
      } finally {
        await folder.delete(recursive: true);
      }
    },
  );

  test(
    'failed v7 relationship audit rolls back newly created v8 schema',
    () async {
      final folder = await Directory.systemTemp.createTemp(
        'zamaan-reminder-link-',
      );
      final file = File('${folder.path}/broken.sqlite');
      try {
        // The version-7 relationship violation is detected only after creating
        // reminder tables, so this exercises rollback after v8 DDL.
        await _fixture(file, brokenLink: true);
        final db = ZamaanDatabase(NativeDatabase(file));
        try {
          await expectLater(db.initialize(), throwsA(anything));
        } finally {
          await db.close();
        }
        final raw = sqlite.sqlite3.open(file.path);
        try {
          expect(raw.select('PRAGMA user_version').single.values.single, 7);
          expect(
            raw.select(
              "SELECT name FROM sqlite_master WHERE name LIKE 'reminder_%' OR name LIKE 'device_reminder_%'",
            ),
            isEmpty,
          );
          expect(
            raw
                .select('SELECT occurrence_id FROM time_sessions')
                .single
                .values
                .single,
            'missing',
          );
        } finally {
          raw.close();
        }
      } finally {
        await folder.delete(recursive: true);
      }
    },
  );
}
