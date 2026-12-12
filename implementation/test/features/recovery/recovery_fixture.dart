import 'dart:typed_data';

import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/features/recovery/recovery_engine.dart';
import 'package:zamaan/features/reminders/application/reminder_contracts.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';

/// Synthetic operation date and password, shared by native and unit probes.
final recoveryTestClock = DateTime.utc(2030, 1, 1);

/// Exercises spaces, exact combining code points, non-Latin text and surrogate pairs.
const recoveryTestPassword = '  e\u0301 گذرواژه 🔐  ';

/// Adds a minimal selected (or unselected) synthetic owner to a healthy test store.
Future<void> seedRecoveryOwner(
  SqlStore sql,
  String id, {
  bool select = true,
}) async {
  await sql.write(
    'INSERT INTO local_profiles(id,display_name,avatar_path,created_at_ms) VALUES(?,?,?,?)',
    [id, 'Profile $id', 'private-avatar-synthetic', 17],
    {'local_profiles'},
  );
  if (select) {
    await sql.write(
      'INSERT INTO local_profile_selection VALUES (1,?)',
      [id],
      {'local_profile_selection'},
    );
  }
}

/// Seeds all 22 portable sections and a source-local reminder mapping. These
/// are disposable rows with independent, asserted IDs and legacy null evidence.
Future<void> seedRecoveryHistory(SqlStore sql) async {
  await seedRecoveryOwner(sql, 'owner');
  await seedRecoveryOwner(sql, 'other', select: false);
  final jalaliDay = CivilDate(1408, 10, 12).dayNumber(ScheduleCalendar.jalali);
  final timedStart = DateTime.utc(2030, 1, 2, 8).millisecondsSinceEpoch;
  final commands =
      '''
    INSERT INTO projects(id,owner_id,title,color_code,icon_code,created_at_ms) VALUES('project','owner','Project',25,1,1);
    INSERT INTO categories(id,owner_id,title,color_code,icon_code,created_at_ms) VALUES('category','owner','Category',26,2,2);
    INSERT INTO tags(id,owner_id,title,color_code,icon_code,created_at_ms) VALUES('tag','owner','Tag',27,3,3);
    INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,project_id,category_id,created_at_ms)
      VALUES('task','owner','Task',1,5,'medium','pending','project','category',4);
    INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms)
      VALUES('sub','owner','task','Subtask','high','in_progress',5);
    INSERT INTO task_tags VALUES ('task','tag','owner');
    INSERT INTO quantity_units VALUES ('unit','owner','Dose',2);
    INSERT INTO task_goals VALUES ('quantity','owner','task',NULL,'quantity','occurrence',2);
    INSERT INTO task_goals VALUES ('duration','owner','task',NULL,'duration','occurrence',1);
    INSERT INTO goal_revisions VALUES ('quantity','owner',1,150,'unit',3),('quantity','owner',2,275,'unit',7),('duration','owner',1,240,NULL,5);
    INSERT INTO schedules VALUES ('series','owner','task',NULL,2),('jalali','owner',NULL,'sub',2),('fixed','owner',NULL,'sub',1);
    INSERT INTO schedule_revisions(schedule_id,owner_id,revision,calendar_code,frequency_code,interval_count,
      anchor_date,shape,minute_of_day,weekdays_mask,timezone_mode,timezone_id,invalid_date_policy,created_at_ms)
      VALUES
      ('series','owner',1,'gregorian','daily',1,'2030-01-02','date',NULL,0,NULL,NULL,'skip',1),
      ('series','owner',2,'gregorian','daily',1,'2030-01-02','date',NULL,0,NULL,NULL,'skip',2),
      ('jalali','owner',1,'jalali','daily',1,'1408-10-12','point',690,0,'device',NULL,'skip',1),
      ('jalali','owner',2,'jalali','daily',1,'1408-10-12','point',690,0,'device',NULL,'skip',3),
      ('fixed','owner',1,'gregorian',NULL,NULL,'2030-01-02','point',480,0,'fixed','UTC',NULL,2);
    INSERT INTO schedule_segments VALUES
      ('series',1,'owner',1,NULL,NULL,'2030-01-03/date',1,0,NULL),
      ('series',2,'owner',1,1,'2030-01-03/date',NULL,1,0,NULL),
      ('jalali',1,'owner',1,NULL,NULL,'1408-10-13/0690',1,1,'Asia/Tehran'),
      ('jalali',2,'owner',1,1,'1408-10-13/0690',NULL,1,0,NULL),
      ('fixed',1,'owner',1,NULL,NULL,NULL,1,0,NULL);
    INSERT INTO scheduled_occurrences(id,owner_id,schedule_id,schedule_revision,nominal_key,origin_revision,
      original_slot,shape,civil_day,start_ms,resolved_timezone,status,retired,retained,restored_exception_version)
      VALUES
      ('moved','owner','series',1,'v1:1:gregorian:2030-01-02/date',1,'2030-01-02/date','date',21924,NULL,NULL,'completed',0,1,1),
      ('skip','owner','series',2,'v1:1:gregorian:2030-01-03/date',1,'2030-01-03/date','date',21917,NULL,NULL,'planned',0,0,0),
      ('restored','owner','series',2,'v1:1:gregorian:2030-01-04/date',1,'2030-01-04/date','date',21918,NULL,NULL,'planned',0,0,5),
      ('retired','owner','series',2,'v1:1:gregorian:2030-01-05/date',1,'2030-01-05/date','date',21919,NULL,NULL,'planned',1,0,0),
      ('frozen','owner','jalali',1,'v1:1:jalali:1408-10-12/0690',1,'1408-10-12/0690','point',$jalaliDay,$timedStart,'Asia/Tehran','completed',0,1,0),
      ('fixed-slot','owner','fixed',1,'v1:1:gregorian:2030-01-02/0480',1,'2030-01-02/0480','point',21916,$timedStart,'UTC','planned',0,0,0);
    INSERT INTO schedule_exceptions(schedule_id,nominal_key,owner_id,version,kind,replacement_date,replacement_calendar)
      VALUES ('series','v1:1:gregorian:2030-01-02/date','owner',2,'move','2030-01-10','gregorian'),
             ('series','v1:1:gregorian:2030-01-03/date','owner',1,'skip',NULL,NULL);
    INSERT INTO time_sessions VALUES
      ('paused','owner','task',NULL,'moved','paused','timer',10),
      ('manual','owner',NULL,NULL,NULL,'stopped','manual',25);
    INSERT INTO time_segments VALUES ('pause-1','owner','paused',10,20),('manual-1','owner','manual',15,30);
    INSERT INTO time_corrections VALUES ('manual-1',1,14,31,'Correction',50),('manual-1',2,13,35,'Later correction',55);
    INSERT INTO goal_progress VALUES
      ('z-original','owner','quantity',1,'moved',175,NULL,40),
      ('a-correction','owner','quantity',1,'moved',-35,'z-original',50),
      ('legacy-unbound','owner','quantity',2,'skip',10,NULL,51);
    INSERT INTO occurrence_goal_bindings VALUES
      ('owner','quantity','moved',1,44,'historicalAssignment'),
      ('owner','duration','moved',1,10,'firstActivity');
    INSERT INTO reminder_schedule_settings VALUES ('series','owner','[1,[["civilTime",600,"Asia/Tehran"]]]');
    INSERT INTO reminder_occurrence_settings VALUES ('skip','owner','disabled','[1,[]]');
    INSERT INTO reminder_occurrence_settings VALUES ('moved','owner','replace','[1,[["civilTime",610,"UTC"]]]');
    INSERT INTO device_reminder_requests VALUES (701,'owner','moved','source-only','fingerprint',1);
  ''';
  for (final statement in commands.split(';').map((line) => line.trim())) {
    if (statement.isNotEmpty) await sql.database.customStatement(statement);
  }
}

/// In-memory encrypted file boundary. Stores and reads private copies so the
/// caller can vary truncation, read failures, and output acknowledgement.
final class RecoveryTestFile implements RecoveryInput, RecoveryOutput {
  /// Starts with the given encrypted fixture or empty storage.
  RecoveryTestFile([this.bytes]);

  /// Bytes captured at publication, or externally supplied synthetic fixture.
  Uint8List? bytes;

  /// Number of opens by the engine's read-once path.
  int reads = 0;

  /// Overrides output acknowledgement for fault injection.
  RecoveryStatus output = RecoveryStatus.exported;

  /// Throws a deliberately private provider error when enabled.
  bool failRead = false;

  /// Publishes an exact local copy unless the injected boundary fails.
  @override
  Future<RecoveryStatus> publish(
    Uint8List encrypted,
    RecoveryCancellation cancellation,
  ) async {
    if (output == RecoveryStatus.exported) {
      bytes = Uint8List.fromList(encrypted);
    }
    return output;
  }

  /// Opens one fixture read and yields the supplied byte stream.
  @override
  Stream<List<int>> openRead(RecoveryCancellation cancellation) async* {
    reads++;
    if (failRead) throw StateError('PRIVATE provider path');
    yield bytes!;
  }
}

/// Native reminder fake limited to app-owned pending effects. A failure can
/// represent missing cancellation acknowledgement after a real external call.
final class RecoveryTestGateway implements ReminderGateway {
  /// Chooses the capability observed by the current reconciliation pass.
  ReminderCapability current = ReminderCapability.exact;

  /// Effects visible in the fake platform's cache.
  final pendingEffects = <int, String>{};

  /// Exact order of all attempted outgoing cancellations.
  final cancellations = <int>[];

  /// Accepted future platform requests after normal post-commit reconciliation.
  final scheduled = <(int, DateTime)>[];

  /// Injected cancellation failure after observing the invocation.
  bool failCancel = false;

  /// Reports the current fake capability without requesting permissions.
  @override
  Future<ReminderCapability> capability() async => current;

  /// Returns a snapshot of all owned pending entries.
  @override
  Future<Map<int, String>> pending() async => Map.of(pendingEffects);

  /// Cancels a pinned ID, unless this test controls the acknowledgement.
  @override
  Future<void> cancel(int id) async {
    cancellations.add(id);
    if (failCancel) throw StateError('PRIVATE native exception');
    pendingEffects.remove(id);
  }

  /// Accepts one future reminder into the synthetic platform.
  @override
  Future<void> schedule(
    int id,
    DateTime instant,
    ReminderPrecision precision,
    String fingerprint,
  ) async {
    pendingEffects[id] = fingerprint;
    scheduled.add((id, instant));
  }

  /// A recovery operation may never request notifications.
  @override
  Future<void> requestNotifications() async =>
      throw StateError('Unexpected permission prompt.');

  /// A recovery operation may never request exact alarms.
  @override
  Future<void> requestExactAlarms() async =>
      throw StateError('Unexpected permission prompt.');
}
