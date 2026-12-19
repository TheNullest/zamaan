import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:zamaan/features/task_center/domain/entities/time_accounting.dart';

import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:zamaan/core/data/database/installation_lock.dart';
import 'package:zamaan/core/data/database/open_database_native.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/workspace_generation.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/core/di/init_dependencies.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/auth/domain/repositories/user_repository.dart';
import 'package:zamaan/features/recovery/recovery_engine.dart';
import 'package:zamaan/features/recovery/recovery_files_windows.dart';
import 'package:zamaan/features/reminders/application/reminder_contracts.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_schedule_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_goal_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_time_tracking_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/work_record_access.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_work_insights_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_work_lifecycle_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/work_lifecycle_repository.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/entities/deadline.dart';
import 'package:zamaan/features/task_center/domain/repositories/deadline_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/materialization_window.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_timezone.dart';
import 'package:zamaan/features/task_center/presentation/history/history_filters.dart';
import 'package:zamaan/features/task_center/presentation/reports/report_summary.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';

import 'recovery_fixture.dart';
import 'recovery_golden.dart';

/// Exercises the production engine only against disposable SQLite stores,
/// scoped synthetic documents, and controlled native-effect substitutes.
void main() {
  test(
    'workspace fence drains admitted work and rejects detached continuations',
    () async {
      final generation = WorkspaceGeneration();
      final release = Completer<void>();
      final admitted = Completer<void>();
      final detached = Completer<void>();
      final rejected = Completer<bool>();
      final operation = generation.run(() async {
        admitted.complete();
        unawaited(
          detached.future.then((_) async {
            try {
              await generation.run(() async {});
              rejected.complete(false);
            } on StateError {
              rejected.complete(true);
            }
          }),
        );
        await release.future;
        // This nested command already belongs to the admitted transaction.
        await generation.run(() async {});
      });
      await admitted.future;
      var drained = false;
      final drain = generation.suspend().then((_) => drained = true);
      await expectLater(generation.run(() async {}), throwsStateError);
      expect(drained, isFalse);
      release.complete();
      await operation;
      await drain;
      generation.revoke();
      detached.complete();
      expect(await rejected.future, isTrue);
      expect(generation.resume, throwsStateError);
    },
  );

  test('an unselected source profile requires an explicit validated landing choice', () async {
    final workspace = await _Workspace.create();
    try {
      final payload = recoveryGoldenPayload.replaceFirst(
        '"golden",[[',
        'null,[[',
      );
      final input = await _authenticatedFixture(utf8.encode(payload));
      final engine = workspace.engine();
      final result = await engine.prepare(
        input,
        recoveryTestPassword,
        RecoveryCancellation(),
      );
      expect(result.value!.sourceProfile, isNull);
      expect(
        (await engine.review(result.value!)).status,
        RecoveryStatus.invalidBackup,
      );
      expect(
        (await engine.review(result.value!, landingProfile: 'unknown')).status,
        RecoveryStatus.invalidBackup,
      );
      final valid = await engine.review(
        result.value!,
        landingProfile: 'golden',
      );
      expect(valid.value!.landingProfile, 'golden');
    } finally {
      await workspace.close();
    }
  });

  test('classifies every persisted v10 table and column', () async {
    final fixture = await _Workspace.create();
    try {
      await verifyRecoverySchema(fixture.storage);
      await fixture.database.customStatement(
        'ALTER TABLE local_profiles ADD COLUMN unclassified TEXT',
      );
      await expectLater(
        verifyRecoverySchema(fixture.storage),
        throwsA(isA<Exception>()),
      );
    } finally {
      await fixture.close();
    }
  });

  test(
    'pins the evaluation KDF and decrypts an independent Unicode envelope',
    () async {
      final key =
          await const DartArgon2id(
            memory: 65536,
            iterations: 3,
            parallelism: 4,
            hashLength: 32,
            maxIsolates: 1,
          ).deriveKey(
            secretKey: SecretKey(utf8.encode(recoveryTestPassword)),
            nonce: List.generate(16, (i) => i),
          );
      try {
        expect(await key.extractBytes(), _hex(recoveryGoldenKeyHex));
      } finally {
        key.destroy();
      }
      final fixture = await _Workspace.create();
      try {
        final input = _golden();
        final prepared = await fixture.engine().prepare(
          input,
          recoveryTestPassword,
          RecoveryCancellation(),
        );
        expect(prepared.status, RecoveryStatus.ready);
        expect(prepared.value!.profiles, [
          (id: 'golden', displayName: 'Archive profile'),
        ]);
        expect(prepared.value!.capturedAt, recoveryTestClock);
        expect(input.reads, 1);
      } finally {
        await fixture.close();
      }
    },
  );

  test(
    'AES-256-GCM matches the zero-key full-tag known-answer vector',
    () async {
      final key = SecretKeyData(Uint8List(32), overwriteWhenDestroyed: true);
      try {
        final sealed = await DartAesGcm.with256bits().encrypt(
          Uint8List(16),
          secretKey: key,
          nonce: Uint8List(12),
        );
        expect(sealed.cipherText, _hex('cea7403d4d606b6e074ec5d3baf39d18'));
        expect(sealed.mac.bytes, _hex('d0d1c8a799996bf0265b98b5d48ab919'));
      } finally {
        key.destroy();
      }
    },
  );

  test(
    'wrong password, Unicode normalization and tampering share auth failure',
    () async {
      final fixture = await _Workspace.create();
      try {
        final engine = fixture.engine();
        for (final password in [
          'wrong',
          recoveryTestPassword.trim(),
          recoveryTestPassword.replaceAll('e\u0301', 'é'),
        ]) {
          final result = await engine.prepare(
            _golden(),
            password,
            RecoveryCancellation(),
          );
          expect(result.status, RecoveryStatus.authenticationFailed);
        }
        final bytes = _golden().bytes!;
        for (final offset in [6, 24, 38, bytes.length - 1]) {
          final changed = Uint8List.fromList(bytes)..[offset] ^= 1;
          final result = await engine.prepare(
            RecoveryTestFile(changed),
            recoveryTestPassword,
            RecoveryCancellation(),
          );
          expect(result.status, RecoveryStatus.authenticationFailed);
          expect(result.value, isNull);
        }
      } finally {
        await fixture.close();
      }
    },
  );

  test('rejects unsupported framing, oversized lengths, truncation and trailing bytes before unlock', () async {
    final fixture = await _Workspace.create();
    try {
      final engine = fixture.engine();
      final original = _golden().bytes!;
      final unsupported = Uint8List.fromList(original)..[5] = 9;
      final huge = Uint8List.fromList(original)..[34] = 0xff;
      final malformed = [
        (unsupported, RecoveryStatus.incompatibleBackup),
        (huge, RecoveryStatus.limitExceeded),
        (
          Uint8List.sublistView(original, 0, original.length - 1),
          RecoveryStatus.invalidBackup,
        ),
        (Uint8List.fromList([...original, 0]), RecoveryStatus.invalidBackup),
      ];
      for (final (bytes, expected) in malformed) {
        expect(
          (await engine.prepare(
            RecoveryTestFile(bytes),
            'unused',
            RecoveryCancellation(),
          )).status,
          expected,
        );
      }
    } finally {
      await fixture.close();
    }
  });

  // Legacy canonical v1 payloads are already covered by frozen golden tests.
  // A v2 payload is never accepted with an absent or malformed new section.
  test(
    'deadline archive section is required in v2 and validates retained intent',
    () async {
      final fixture = await _Workspace.create();
      try {
        final root = jsonDecode(recoveryGoldenPayload) as List<Object?>;
        root[0] = 2;
        final sections = root[3] as List<Object?>;
        Future<RecoveryStatus> prepare() async =>
            (await fixture.engine().prepare(
              await _authenticatedFixture(utf8.encode(jsonEncode(root))),
              recoveryTestPassword,
              RecoveryCancellation(),
            )).status;
        expect(await prepare(), RecoveryStatus.invalidBackup);
        final tasks = sections.cast<List<Object?>>().singleWhere(
          (s) => s[0] == 'tasks',
        );
        tasks[1] = 1;
        tasks[2] = [
          [
            'task',
            'golden',
            'A',
            null,
            0,
            1,
            'low',
            'pending',
            null,
            null,
            0,
            null,
            0,
            null,
          ],
        ];
        final row = <Object?>[
          'task:task',
          'golden',
          'task',
          null,
          21916,
          480,
          '+03:30',
          DateTime.utc(2030, 1, 2, 8).millisecondsSinceEpoch,
        ];
        sections.add([
          'work_deadlines',
          1,
          [row],
        ]);
        expect(await prepare(), RecoveryStatus.invalidBackup);
        row[6] = 'UTC';
        row[7] = 0;
        expect(await prepare(), RecoveryStatus.invalidBackup);
        row[7] = DateTime.utc(2030, 1, 2, 8).millisecondsSinceEpoch;
        expect(await prepare(), RecoveryStatus.ready);
        root[0] = 3;
        expect(await prepare(), RecoveryStatus.invalidBackup);
        sections.add(['timer_clock_events', 0, <Object?>[]]);
        expect(await prepare(), RecoveryStatus.ready);
        expect(fixture.gateway.cancellations, isEmpty);
      } finally {
        await fixture.close();
      }
    },
  );

  test('authenticating a malformed or malicious payload does not authorize restore', () async {
    final fixture = await _Workspace.create();
    try {
      final cases = [
        ('{ "a":1,"a":2 }', RecoveryStatus.invalidBackup),
        (
          recoveryGoldenPayload.replaceFirst('"projects"', '"local_profiles"'),
          RecoveryStatus.invalidBackup,
        ),
        (
          recoveryGoldenPayload.replaceFirst('"projects",0', '"projects",1'),
          RecoveryStatus.invalidBackup,
        ),
        (
          recoveryGoldenPayload.replaceFirst('null,17', 'null,17.0'),
          RecoveryStatus.invalidBackup,
        ),
        (
          recoveryGoldenPayload.replaceFirst('null,17', 'null,1.7e1'),
          RecoveryStatus.invalidBackup,
        ),
        (
          recoveryGoldenPayload.replaceFirst('"golden",[[', '"alien",[['),
          RecoveryStatus.invalidBackup,
        ),
        (
          recoveryGoldenPayload.replaceFirst('[1,', '[4,'),
          RecoveryStatus.invalidBackup,
        ),
        (
          recoveryGoldenPayload.replaceFirst('[1,', '[5,'),
          RecoveryStatus.invalidBackup,
        ),
        (
          recoveryGoldenPayload.replaceFirst('[1,', '[7,'),
          RecoveryStatus.incompatibleBackup,
        ),
        (
          recoveryGoldenPayload.replaceFirst('Archive profile', 'x' * 65537),
          RecoveryStatus.limitExceeded,
        ),
        (
          recoveryGoldenPayload.replaceFirst(
            '"tasks",0,[]',
            '"tasks",1,[["id","golden","A",null,0,0,"low","pending","missing",null,0,null,0,null]]',
          ),
          RecoveryStatus.invalidBackup,
        ),
      ];
      for (final (body, expected) in cases) {
        final input = await _authenticatedFixture(utf8.encode(body));
        final result = await fixture.engine().prepare(
          input,
          recoveryTestPassword,
          RecoveryCancellation(),
        );
        expect(result.status, expected, reason: expected.name);
        expect(result.value, isNull);
      }
      final malformedUtf8 = await _authenticatedFixture([0xc3, 0x28]);
      expect(
        (await fixture.engine().prepare(
          malformedUtf8,
          recoveryTestPassword,
          RecoveryCancellation(),
        )).status,
        RecoveryStatus.invalidBackup,
      );
      expect(fixture.gateway.cancellations, isEmpty);
    } finally {
      await fixture.close();
    }
  });

  test('round-trips all v10 sections including clock evidence and preserves device-local journal and sequence', () async {
    final source = await _Workspace.create();
    final destination = await _Workspace.create();
    try {
      await seedRecoveryHistory(source.storage);
      // Resolved original-segment evidence is portable; the existing all-table
      // assertions must retain it exactly, independently of correction history.
      await source.storage.database.customStatement(
        "INSERT INTO timer_clock_events VALUES('clock-reconstructed','pause-1','reconstructed',15,NULL,NULL,NULL,NULL,NULL)",
      );
      await source.storage.database.customStatement(
        "UPDATE time_sessions SET state='stopped' WHERE id='paused'",
      );
      await source.storage.database.customStatement(
        "INSERT INTO timer_clock_events VALUES('clock-reviewed','pause-1','anomaly',5000,20,'confirmed',5100,20,'Confirmed synthetic interval')",
      );
      // The exact civil-only task and timed child deadlines participate in
      // authenticated replacement and the all-table readback assertions below.
      await source.storage.database.customStatement(
        "INSERT INTO work_deadlines VALUES('task:task','owner','task',NULL,21916,NULL,NULL,NULL)",
      );
      await source.storage.database.customStatement(
        "INSERT INTO work_deadlines VALUES('subtask:sub','owner',NULL,'sub',21916,480,'UTC',?)",
        [DateTime.utc(2030, 1, 2, 8).millisecondsSinceEpoch],
      );
      // Whole-series editing can freeze through a nominal slot by appending
      // a lexical successor marker. Preserve both sides of that exact cut.
      await source.storage.write(
        '''
        UPDATE schedule_segments SET upper_slot=CASE WHEN revision=1 THEN ? ELSE upper_slot END,
          lower_slot=CASE WHEN revision=2 THEN ? ELSE lower_slot END WHERE schedule_id='jalali'
      ''',
        ['1408-10-12/0690~', '1408-10-12/0690~'],
        {'schedule_segments'},
      );
      await seedRecoveryOwner(destination.storage, 'different');
      await destination.storage.database.customStatement(
        "INSERT INTO device_reminder_requests VALUES(93,'different','old','key','old-fingerprint',1)",
      );
      destination.gateway.pendingEffects[93] = 'old-fingerprint';
      final saved = RecoveryTestFile();
      expect(
        (await source.engine().export(
          saved,
          recoveryTestPassword,
          RecoveryCancellation(),
        )).status,
        RecoveryStatus.exported,
      );
      final engine = destination.engine();
      final candidate = await engine.prepare(
        saved,
        recoveryTestPassword,
        RecoveryCancellation(),
      );
      expect(candidate.status, RecoveryStatus.ready);
      expect(candidate.value!.profiles.map((p) => p.id), ['other', 'owner']);
      final review = await engine.review(
        candidate.value!,
        landingProfile: 'other',
      );
      expect(review.value!.destinationProfiles, 1);
      expect(
        (await engine.restore(review.value!, RecoveryCancellation())).status,
        RecoveryStatus.restored,
      );
      expect(destination.gateway.cancellations, [93]);
      expect(destination.reconciled, 1);
      final sql = destination.storage;
      expect(
        (await sql
                .select('SELECT profile_id FROM local_profile_selection')
                .getSingle())
            .data
            .values
            .single,
        'other',
      );
      expect(
        (await sql.select('SELECT avatar_path FROM local_profiles').get())
            .every((r) => r.data.values.single == null),
        isTrue,
      );
      expect(
        (await sql
                .select('SELECT id,fingerprint FROM device_reminder_requests')
                .getSingle())
            .data,
        {'id': 93, 'fingerprint': null},
      );
      expect(
        (await sql
                .select(
                  "SELECT seq FROM sqlite_sequence WHERE name='device_reminder_requests'",
                )
                .getSingle())
            .data
            .values
            .single,
        93,
      );
      final tables = await source.storage
          .select(
            "SELECT name FROM sqlite_schema WHERE type='table' AND name NOT IN ('sqlite_sequence','device_reminder_requests','local_profile_selection','local_profiles')",
          )
          .get();
      for (final table in tables) {
        final name = table.read<String>('name');
        final expected =
            (await source.storage.select('SELECT * FROM $name').get()).map(
              (r) => r.data,
            );
        final actual = (await sql.select('SELECT * FROM $name').get()).map(
          (r) => r.data,
        );
        expect(actual, unorderedEquals(expected), reason: name);
      }
      expect(
        (await engine.restore(review.value!, RecoveryCancellation())).status,
        RecoveryStatus.destinationChanged,
      );
    } finally {
      await source.close();
      await destination.close();
    }
  });

  test('authenticated v10 graph rejects cross-owner, cyclic and conflicting historical relationships', () async {
    final fixture = await _Workspace.create();
    try {
      await seedRecoveryHistory(fixture.storage);
      await fixture.storage.database.customStatement(
        "INSERT INTO timer_clock_events VALUES('clock-review','pause-1','anomaly',5000,20,'revalidated',5100,NULL,NULL)",
      );
      final output = RecoveryTestFile();
      final engine = fixture.engine();
      expect(
        (await engine.export(
          output,
          recoveryTestPassword,
          RecoveryCancellation(),
        )).status,
        RecoveryStatus.exported,
      );
      final payload = await _syntheticPayload(output.bytes!);
      final corruptions = [
        (
          table: 'timer_clock_events',
          row: 'clock-review',
          column: 1,
          value: 'manual-1',
          expected: RecoveryStatus.invalidBackup,
        ),
        (
          table: 'timer_clock_events',
          row: 'clock-review',
          column: 5,
          value: null,
          expected: RecoveryStatus.invalidBackup,
        ),
        (
          table: 'timer_clock_events',
          row: 'clock-review',
          column: 7,
          value: 999,
          expected: RecoveryStatus.invalidBackup,
        ),
        (
          table: 'tasks',
          row: 'task',
          column: 1,
          value: 'other',
          expected: RecoveryStatus.invalidBackup,
        ),
        (
          table: 'schedules',
          row: 'series',
          column: 4,
          value: 10,
          expected: RecoveryStatus.invalidBackup,
        ),
        (
          table: 'schedule_revisions',
          row: 'series',
          column: 7,
          value: '2030-01-03',
          expected: RecoveryStatus.invalidBackup,
        ),
        (
          table: 'schedule_segments',
          row: 'fixed',
          column: 4,
          value: 1,
          expected: RecoveryStatus.invalidBackup,
        ),
        (
          table: 'scheduled_occurrences',
          row: 'fixed-slot',
          column: 4,
          value: 'invented-key',
          expected: RecoveryStatus.invalidBackup,
        ),
        (
          table: 'scheduled_occurrences',
          row: 'fixed-slot',
          column: 9,
          value: 0,
          expected: RecoveryStatus.invalidBackup,
        ),
        (
          table: 'scheduled_occurrences',
          row: 'fixed-slot',
          column: 8,
          value: 23916,
          expected: RecoveryStatus.invalidBackup,
        ),
        (
          table: 'goal_progress',
          row: 'a-correction',
          column: 6,
          value: 'a-correction',
          expected: RecoveryStatus.invalidBackup,
        ),
        (
          table: 'goal_revisions',
          row: 'duration',
          column: 3,
          value: 0x7fffffffffffffff,
          expected: RecoveryStatus.invalidBackup,
        ),
        (
          table: 'quantity_units',
          row: 'unit',
          column: 2,
          value: '\t',
          expected: RecoveryStatus.invalidBackup,
        ),
        (
          table: 'occurrence_goal_bindings',
          row: 'owner',
          column: 2,
          value: 'fixed-slot',
          expected: RecoveryStatus.invalidBackup,
        ),
        (
          table: 'reminder_schedule_settings',
          row: 'series',
          column: 2,
          value: '[1,[["atEnd",0,null]]]',
          expected: RecoveryStatus.invalidBackup,
        ),
        (
          table: 'time_sessions',
          row: 'paused',
          column: 5,
          value: 'running',
          expected: RecoveryStatus.runningTimer,
        ),
      ];
      for (final change in corruptions) {
        final root = jsonDecode(payload) as List<Object?>;
        final sections = (root[3] as List<Object?>).cast<List<Object?>>();
        final section = sections.singleWhere((s) => s[0] == change.table);
        final rows = (section[2] as List<Object?>).cast<List<Object?>>();
        rows.firstWhere((row) => row[0] == change.row)[change.column] =
            change.value;
        final archive = await _authenticatedFixture(
          utf8.encode(jsonEncode(root)),
        );
        final result = await engine.prepare(
          archive,
          recoveryTestPassword,
          RecoveryCancellation(),
        );
        expect(
          result.status,
          change.expected,
          reason: '${change.table} ${change.row} column ${change.column}',
        );
        expect(result.value, isNull);
      }
      expect(fixture.gateway.cancellations, isEmpty);
      expect(await fixture.owner(), 'owner');
    } finally {
      await fixture.close();
    }
  });

  // One committed workflow crosses scheduling, timer and goal repositories,
  // the authenticated archive engine and the actual report projection. Source
  // and destination are independent disposable stores, opened sequentially.
  test('saved activity and lifecycle evidence survive archive replacement and reporting', () async {
    final base = recoveryTestClock.subtract(const Duration(hours: 2));
    var now = base;
    final target = WorkTarget.task('ia-task');
    const slot = 'ia-slot';
    const durationId = 'ia-duration';
    const quantityId = 'ia-quantity';
    final saved = RecoveryTestFile();

    /// Rejects repository failures at the operation boundary instead of
    /// substituting empty histories or default progress for failed reads.
    T accepted<T>(EResult<T> result) =>
        result.fold((failure) => throw failure, (value) => value);

    /// Reconstructs all projections from one store, never from cached values
    /// belonging to the source graph. The same assertions apply after restore.
    Future<List<TimeHistoryEntry>> verify(
      SqlStore store,
      DriftLocalIdentity identity,
    ) async {
      expect(identity.userId, 'owner');
      final access = WorkRecordAccess(store, identity, clock: () => now);
      final time = DriftTimeTrackingRepository(access);
      final goals = DriftTaskGoalRepository(access);
      final rows = await time.watchHistory().first;
      expect(rows, hasLength(2));
      final timer = rows.singleWhere((r) => r.original.sessionId == 'ia-timer');
      final manual = rows.singleWhere(
        (r) => r.original.sessionId == 'ia-manual',
      );
      expect(timer.target, target);
      expect(timer.occurrenceId, slot);
      expect(timer.original.startsAt, base);
      expect(timer.original.endsAt, base.add(const Duration(minutes: 20)));
      expect(timer.corrections, hasLength(1));
      expect(timer.corrections.single.revision, 1);
      expect(timer.corrections.single.reason, 'Verified interval');
      expect(timer.duration, const Duration(minutes: 15));
      expect(timer.organizationHistory.map((item) => item.project?.title), [
        null,
        'Restored organization',
      ]);
      expect(timer.organization?.reason, 'Explicit project reassociation');
      expect(
        await DriftWorkInsightsRepository(access)
            .watchEffort(target, identity.userId)
            .first,
        (minutes: 25, revision: 1, actual: const Duration(minutes: 15)),
      );
      final effort = DriftWorkInsightsRepository(access);
      final day = CivilDate(
        base.year,
        base.month,
        base.day,
      ).dayNumber(ScheduleCalendar.gregorian);
      expect(await effort.watchPeriodPlan(target, 'owner', day, day).first, (
        minutes: 40,
        allocatedDays: 1,
      ));
      expect(
        await effort.watchEffort(target, 'owner', occurrenceId: slot).first,
        (minutes: 35, revision: 1, actual: const Duration(minutes: 15)),
      );
      expect(
        (await effort.estimateHistory(target, 'owner')).single.minutes,
        25,
      );
      final lifecycle = accepted(
        await DriftWorkLifecycleRepository(access).review(target),
      );
      expect(lifecycle.archived, true);
      expect(lifecycle.schedules, 0);
      expect(
        accepted(await DriftScheduleRepository(access).forTarget(target))
            .single
            .lifecycleRetired,
        true,
      );
      expect(manual.target, isNull);
      expect(manual.occurrenceId, isNull);
      expect(manual.duration, const Duration(minutes: 30));
      expect(await time.watchHistory(target: target).first, [timer]);

      // Restore parity includes the actual aggregate path used by Reports.
      final report = ReportSummary.fromTotals(
        await time
            .watchTimeReport(
              const HistoryFilter().scope(now),
              organization: true,
            )
            .first,
      );
      expect(
        report
            .organizations(const TimeAccountingWindow())
            .map((group) => group.organization?.project?.title),
        [null, 'Restored organization'],
      );
      expect(report.closedCount, 2);
      expect(report.openCount, 0);
      expect(report.duration, '00:45:00');
      expect(report.uniqueDuration, '00:40:00');
      expect(report.duplicatedDuration, '00:05:00');
      expect(report.timerDuration, '00:15:00');
      expect(report.manualDuration, '00:30:00');
      expect(report.groups, hasLength(2));
      expect(
        report.groups.singleWhere((g) => g.target == target).duration,
        '00:15:00',
      );
      expect(
        report.groups.singleWhere((g) => g.target == null).duration,
        '00:30:00',
      );
      final jalali = ReportSummary.fromHistory(
        rows,
        const HistoryFilter(jalali: true),
        now,
      );
      expect(jalali.duration, report.duration);
      expect(jalali.uniqueDuration, report.uniqueDuration);
      expect(jalali.duplicatedDuration, report.duplicatedDuration);

      final d = accepted(await goals.occurrenceProgress(durationId, slot));
      final q = accepted(await goals.occurrenceProgress(quantityId, slot));
      expect(d.binding?.revision, 1);
      expect(q.binding?.revision, 1);
      expect(d.target?.value, DurationGoalTarget(const Duration(minutes: 20)));
      expect(
        q.target?.value,
        QuantityGoalTarget(minorUnits: 100, unitId: 'ia-unit'),
      );
      expect(
        (d.progress as DurationProgress).value,
        const Duration(minutes: 15),
      );
      expect((q.progress as QuantityProgress).minorUnits, 75);
      expect(d.attained, isFalse);
      expect(q.attained, isFalse);
      expect(
        accepted(await goals.revisions(durationId)).map((r) => r.revision),
        [1, 2],
      );
      expect(
        accepted(await goals.revisions(quantityId)).map((r) => r.revision),
        [1, 2],
      );
      final quantityRows = accepted(await goals.history(quantityId));
      expect(quantityRows, hasLength(2));
      expect(quantityRows.map((r) => r.id), ['ia-credit', 'ia-correction']);
      expect(quantityRows.map((r) => r.delta), [150, -75]);
      expect(
        quantityRows.every(
          (r) => r.goalRevision == 1 && r.occurrenceId == slot,
        ),
        isTrue,
      );
      expect(quantityRows.last.correctionOf, 'ia-credit');
      // Keyset paging retains both an original and its correction without
      // allowing another slot to reuse the cursor.
      final latest = accepted(
        await goals.occurrenceHistoryPage(quantityId, slot, limit: 1),
      );
      expect(latest.hasOlder, isTrue);
      final older = accepted(
        await goals.occurrenceHistoryPage(
          quantityId,
          slot,
          before: latest.rows.single,
          limit: 1,
        ),
      );
      expect(older.hasOlder, isFalse);
      expect([
        latest.rows.single.id,
        older.rows.single.id,
      ], unorderedEquals(quantityRows.map((row) => row.id)));
      expect(
        (await goals.occurrenceHistoryPage(
          quantityId,
          'different-slot',
          before: latest.rows.single,
          limit: 1,
        )).isLeft(),
        isTrue,
      );
      expect(
        (await store.select(
          'SELECT status FROM scheduled_occurrences WHERE id=?',
          [slot],
        ).getSingle()).read<String>('status'),
        'completed',
      );
      expect(
        (await store.select('SELECT status_code FROM tasks WHERE id=?', [
          target.id,
        ]).getSingle()).read<String>('status_code'),
        'pending',
      );
      expect(await store.select('PRAGMA foreign_key_check').get(), isEmpty);
      return rows;
    }

    // Create a minimal owner and target, then use repository commands for
    // scheduling, first-activity attribution, edits and explicit completion.
    final source = await _Workspace.create();
    final sourceIdentity = DriftLocalIdentity(source.storage);
    late List<TimeHistoryEntry> before;
    try {
      await seedRecoveryOwner(source.storage, 'owner');
      await source.storage.write(
        "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES(?,?,'Integrated acceptance',1,5,'medium','pending',0)",
        [target.id, 'owner'],
        {'tasks'},
      );
      await sourceIdentity.load();
      final access = WorkRecordAccess(
        source.storage,
        sourceIdentity,
        clock: () => now,
      );
      final schedules = DriftScheduleRepository(access);
      final time = DriftTimeTrackingRepository(access);
      final goals = DriftTaskGoalRepository(access);
      final date = CivilDate(2029, 12, 31);
      final schedule = accepted(
        await schedules.create(
          id: 'ia-schedule',
          target: target,
          rule: RecurrenceRule.once(
            calendar: ScheduleCalendar.gregorian,
            anchor: date,
            time: const ScheduleTime.date(),
          ),
        ),
      );
      final occurrence = accepted(
        await schedules.saveOccurrence(
          ScheduleOccurrence(
            id: slot,
            scheduleId: schedule.id,
            scheduleRevision: schedule.revision,
            original: OriginalScheduleSlot(
              originRevision: 1,
              calendar: ScheduleCalendar.gregorian,
              date: date,
            ),
            placement: SchedulePlacement.date(
              date.dayNumber(ScheduleCalendar.gregorian),
            ),
          ),
        ),
      );
      expect(occurrence.id, slot);
      final duration = accepted(
        await goals.create(
          id: durationId,
          target: target,
          scope: TaskGoalScope.occurrence,
          value: DurationGoalTarget(const Duration(minutes: 20)),
        ),
      );
      accepted(
        await goals.createUnit(
          QuantityUnit(id: 'ia-unit', label: 'Pages', decimalPlaces: 2),
        ),
      );
      final quantity = accepted(
        await goals.create(
          id: quantityId,
          target: target,
          scope: TaskGoalScope.occurrence,
          value: QuantityGoalTarget(minorUnits: 100, unitId: 'ia-unit'),
        ),
      );
      accepted(
        await time.start(
          sessionId: 'ia-timer',
          target: target,
          occurrenceId: slot,
        ),
      );
      now = base.add(const Duration(minutes: 20));
      accepted(await time.stop('ia-timer'));
      final original = (await time.watchHistory(target: target).first).single;
      accepted(
        await goals.record(
          GoalProgressRecord(
            id: 'ia-credit',
            goalId: quantityId,
            goalRevision: 1,
            occurrenceId: slot,
            delta: 150,
            recordedAt: now,
          ),
        ),
      );
      expect(
        accepted(await goals.occurrenceProgress(durationId, slot)).attained,
        isTrue,
      );
      expect(
        accepted(await goals.occurrenceProgress(quantityId, slot)).attained,
        isTrue,
      );
      expect(
        (await source.storage.select(
          'SELECT status FROM scheduled_occurrences WHERE id=?',
          [slot],
        ).getSingle()).read<String>('status'),
        'planned',
      );
      accepted(
        await goals.revise(
          duration,
          DurationGoalTarget(const Duration(minutes: 30)),
        ),
      );
      accepted(
        await goals.revise(
          quantity,
          QuantityGoalTarget(minorUnits: 200, unitId: 'ia-unit'),
        ),
      );

      now = base.add(const Duration(minutes: 40));
      final overlap = accepted(
        await time.recordManual(
          sessionId: 'ia-manual',
          from: base.add(const Duration(minutes: 10)),
          until: now,
        ),
      );
      expect(overlap.overlappingSegmentIds, [original.original.id]);
      accepted(
        await time.correct(
          segmentId: original.original.id,
          from: base,
          until: base.add(const Duration(minutes: 15)),
          reason: 'Verified interval',
          expectedRevision: 0,
        ),
      );
      accepted(
        await goals.record(
          GoalProgressRecord(
            id: 'ia-correction',
            goalId: quantityId,
            goalRevision: 1,
            occurrenceId: slot,
            delta: -75,
            recordedAt: now,
            correctionOf: 'ia-credit',
          ),
        ),
      );
      // Attainment never drives completion. Explicit completion remains legal
      // after a correction reduces historical progress below the bound target.
      accepted(await schedules.completeOccurrence(slot));
      // Export includes v11 relationships and append-only attribution in the
      // same workflow. The replacement is read via normal repositories.
      await source.storage.write(
        "INSERT INTO projects(id,owner_id,title,color_code,icon_code,created_at_ms) VALUES('org','owner','Restored organization',0,1,0)",
        [],
        {'projects'},
      );
      await source.storage.write(
        "UPDATE tasks SET project_id='org' WHERE id=?",
        [target.id],
        {'tasks'},
      );
      final insights = DriftWorkInsightsRepository(access);
      accepted(
        await insights.setEstimate(
          target,
          owner: 'owner',
          expected: null,
          minutes: 25,
          current: () => true,
        ),
      );
      final day = CivilDate(
        base.year,
        base.month,
        base.day,
      ).dayNumber(ScheduleCalendar.gregorian);
      accepted(
        await insights.setEstimate(
          target,
          owner: 'owner',
          expected: null,
          minutes: 40,
          civilDay: day,
          current: () => true,
        ),
      );
      accepted(
        await insights.setEstimate(
          target,
          owner: 'owner',
          expected: null,
          minutes: 35,
          occurrenceId: slot,
          current: () => true,
        ),
      );
      accepted(
        await insights.reassociateTime(
          original.original.id,
          owner: 'owner',
          expectedRevision: 0,
          reason: 'Explicit project reassociation',
          current: () => true,
        ),
      );
      final lifecycle = DriftWorkLifecycleRepository(access);
      accepted(
        await lifecycle.change(
          target,
          WorkLifecycleAction.archive,
          accepted(await lifecycle.review(target)),
          current: () => true,
        ),
      );
      before = await verify(source.storage, sourceIdentity);
      expect(
        (await source.engine().export(
          saved,
          recoveryTestPassword,
          RecoveryCancellation(),
        )).status,
        RecoveryStatus.exported,
      );
    } finally {
      await sourceIdentity.dispose();
      await source.close();
    }

    // The destination is opened only after source disposal. Use authenticated
    // review and replacement, and then construct fresh readers from that store.
    final destination = await _Workspace.create();
    try {
      await seedRecoveryOwner(destination.storage, 'replaced-owner');
      final engine = destination.engine();
      final prepared = await engine.prepare(
        saved,
        recoveryTestPassword,
        RecoveryCancellation(),
      );
      expect(prepared.status, RecoveryStatus.ready);
      final review = await engine.review(prepared.value!);
      expect(review.status, RecoveryStatus.ready);
      expect(
        (await engine.restore(review.value!, RecoveryCancellation())).status,
        RecoveryStatus.restored,
      );
      final identity = DriftLocalIdentity(destination.storage);
      try {
        await identity.load();
        expect(await verify(destination.storage, identity), before);
        expect(
          (await destination.storage
                  .select('SELECT id FROM local_profiles')
                  .get())
              .map((r) => r.read<String>('id')),
          ['owner'],
        );
      } finally {
        await identity.dispose();
      }
    } finally {
      await destination.close();
    }
  });

  // A v5 payload carries one archived child while retaining the unchanged
  // parent and completed status through the ordinary export/review/restore.
  test('portable recovery preserves independent archived subtasks', () async {
    final saved = RecoveryTestFile();
    final source = await _Workspace.create();
    try {
      await seedRecoveryOwner(source.storage, 'owner');
      await source.storage.write(
        "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES('parent','owner','Parent',0,1,'medium','pending',0)",
        [],
        {'tasks'},
      );
      await source.storage.write(
        "INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms) VALUES('child','owner','parent','Child','medium','done',0)",
        [],
        {'subtasks'},
      );
      await source.storage.write(
        "INSERT INTO subtask_archives VALUES('child','owner')",
        [],
        {'subtask_archives'},
      );
      expect(
        (await source.engine().export(
          saved,
          recoveryTestPassword,
          RecoveryCancellation(),
        )).status,
        RecoveryStatus.exported,
      );
    } finally {
      await source.close();
    }
    final destination = await _Workspace.create();
    try {
      final engine = destination.engine();
      final candidate = await engine.prepare(
        saved,
        recoveryTestPassword,
        RecoveryCancellation(),
      );
      expect(candidate.status, RecoveryStatus.ready);
      final review = await engine.review(candidate.value!);
      expect(review.status, RecoveryStatus.ready);
      expect(
        (await engine.restore(review.value!, RecoveryCancellation())).status,
        RecoveryStatus.restored,
      );
      final restored = await destination.storage
          .select(
            'SELECT a.owner_id,s.status_code,t.archived FROM subtask_archives a '
            'JOIN subtasks s ON s.id=a.subtask_id AND s.owner_id=a.owner_id '
            'JOIN tasks t ON t.id=s.task_id AND t.owner_id=s.owner_id',
          )
          .getSingle();
      expect(restored.read<String>('owner_id'), 'owner');
      expect(restored.read<String>('status_code'), 'done');
      expect(restored.read<int>('archived'), 0);
      expect(
        await destination.storage.select('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
    } finally {
      await destination.close();
    }
  });

  test('quantity history retains exact progress when archive ordering changes the addition order', () async {
    final source = await _Workspace.create();
    final destination = await _Workspace.create();
    final sourceIdentity = DriftLocalIdentity(source.storage);
    final destinationIdentity = DriftLocalIdentity(destination.storage);
    try {
      await seedRecoveryHistory(source.storage);
      await sourceIdentity.load();
      final goals = DriftTaskGoalRepository(
        WorkRecordAccess(source.storage, sourceIdentity),
      );
      final target = await goals.create(
        id: 'large-goal',
        target: WorkTarget.subtask('sub'),
        scope: TaskGoalScope.cumulative,
        value: QuantityGoalTarget(minorUnits: 1, unitId: 'unit'),
      );
      final goal = target.fold((failure) => throw failure, (value) => value);
      const maximum = 0x7fffffffffffffff;
      // The write order is legal and never overflows. Archive dependency
      // order visits both independent credits before their correction.
      for (final (id, delta, correction) in [
        ('a-initial', maximum, null),
        ('c-correction', -1, 'a-initial'),
        ('b-credit', 1, null),
      ]) {
        expect(
          (await goals.record(
            GoalProgressRecord(
              id: id,
              goalId: goal.id,
              goalRevision: 1,
              delta: delta,
              recordedAt: recoveryTestClock,
              correctionOf: correction,
            ),
          )).isRight(),
          isTrue,
        );
      }
      final progress = (await goals.progress(goal))
          .fold((failure) => throw failure, (value) => value);
      expect((progress as QuantityProgress).minorUnits, maximum);
      final saved = RecoveryTestFile();
      expect(
        (await source.engine().export(
          saved,
          recoveryTestPassword,
          RecoveryCancellation(),
        )).status,
        RecoveryStatus.exported,
      );
      final engine = destination.engine();
      final candidate = await engine.prepare(
        saved,
        recoveryTestPassword,
        RecoveryCancellation(),
      );
      final review = await engine.review(candidate.value!);
      expect(
        (await engine.restore(review.value!, RecoveryCancellation())).status,
        RecoveryStatus.restored,
      );
      await destinationIdentity.load();
      final restoredGoals = DriftTaskGoalRepository(
        WorkRecordAccess(destination.storage, destinationIdentity),
      );
      final restored = (await restoredGoals.progress(goal))
          .fold((failure) => throw failure, (value) => value);
      expect((restored as QuantityProgress).minorUnits, maximum);
    } finally {
      await sourceIdentity.dispose();
      await destinationIdentity.dispose();
      await source.close();
      await destination.close();
    }
  });

  test('portable export of the ordinary v4 migration keeps old and unknown history', () async {
    final folder = await Directory.systemTemp.createTemp('zamaan-recovery-v4-');
    try {
      final file = File('${folder.path}/v4.sqlite');
      final raw = sqlite.sqlite3.open(file.path);
      try {
        raw.execute(await File('test/fixtures/schema_v4.sql').readAsString());
        raw.execute('''
          INSERT INTO local_profiles(id,display_name,avatar_path,created_at_ms) VALUES('older','Older','local-only',0);
          INSERT INTO local_profile_selection VALUES (1,'older');
          INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms)
            VALUES('task','older','Task',0,1,'medium','pending',0);
          INSERT INTO schedules VALUES('series','older','task',NULL,1);
          INSERT INTO schedule_revisions(schedule_id,owner_id,revision,calendar_code,anchor_date,shape,minute_of_day,timezone_mode,weekdays_mask,created_at_ms)
            VALUES('series','older',1,'gregorian','2030-01-02','legacy',480,'device',0,0);
          INSERT INTO scheduled_occurrences(id,owner_id,schedule_id,schedule_revision,nominal_key,shape,start_ms,resolved_timezone,status)
            VALUES('opaque','older','series',1,'legacy-key','legacy',1000,'prior-platform-zone','completed');
          PRAGMA user_version=4;
        ''');
      } finally {
        raw.close();
      }
      final source = await _Workspace.create(file: file);
      final destination = await _Workspace.create();
      try {
        final saved = RecoveryTestFile();
        expect(
          (await source.engine().export(
            saved,
            recoveryTestPassword,
            RecoveryCancellation(),
          )).status,
          RecoveryStatus.exported,
        );
        final engine = destination.engine();
        final result = await engine.prepare(
          saved,
          recoveryTestPassword,
          RecoveryCancellation(),
        );
        expect(result.value!.unavailableZoneCount, 1);
        final review = await engine.review(result.value!);
        expect(review.value!.freshStore, isTrue);
        expect(
          (await engine.restore(review.value!, RecoveryCancellation())).status,
          RecoveryStatus.restored,
        );
        final row = await destination.storage
            .select(
              'SELECT id,original_slot,civil_day,nominal_key,resolved_timezone FROM scheduled_occurrences',
            )
            .getSingle();
        expect(row.data, {
          'id': 'opaque',
          'original_slot': null,
          'civil_day': null,
          'nominal_key': 'legacy-key',
          'resolved_timezone': 'prior-platform-zone',
        });
      } finally {
        await source.close();
        await destination.close();
      }
    } finally {
      await folder.delete(recursive: true);
    }
  });

  test(
    'the original v1 SQLite fixture migrates before producing a v10 archive',
    () async {
      final folder = await Directory.systemTemp.createTemp(
        'zamaan-recovery-v1-',
      );
      final file = File('${folder.path}/v1.sqlite');
      try {
        final raw = sqlite.sqlite3.open(file.path);
        try {
          raw.execute(await File('test/fixtures/schema_v1.sql').readAsString());
          raw.execute('''
          INSERT INTO local_profiles(id,display_name,avatar_path,created_at_ms) VALUES('v1','Old profile','local',1);
          INSERT INTO local_profile_selection VALUES (1,'v1');
          PRAGMA user_version=1;
        ''');
        } finally {
          raw.close();
        }
        final source = await _Workspace.create(file: file);
        try {
          final engine = source.engine();
          final output = RecoveryTestFile();
          expect(
            (await engine.export(
              output,
              recoveryTestPassword,
              RecoveryCancellation(),
            )).status,
            RecoveryStatus.exported,
          );
          final prepared = await engine.prepare(
            output,
            recoveryTestPassword,
            RecoveryCancellation(),
          );
          expect(prepared.value!.sourceProfile, 'v1');
          expect(prepared.value!.recordCount, 1);
          expect(
            (await source.storage.select('PRAGMA user_version').getSingle())
                .data
                .values
                .single,
            13,
          );
        } finally {
          await source.close();
        }
      } finally {
        await folder.delete(recursive: true);
      }
    },
  );

  test('timer on an unselected profile blocks review, export and confirmed restore', () async {
    final fixture = await _Workspace.create();
    try {
      await seedRecoveryOwner(fixture.storage, 'selected');
      await seedRecoveryOwner(fixture.storage, 'inaccessible', select: false);
      final engine = fixture.engine();
      final review = await _reviewGolden(engine);
      await _startHiddenTimer(fixture.storage);
      expect(
        (await engine.export(
          RecoveryTestFile(),
          recoveryTestPassword,
          RecoveryCancellation(),
        )).status,
        RecoveryStatus.runningTimer,
      );
      expect(
        (await engine.review(review.candidate)).status,
        RecoveryStatus.runningTimer,
      );
      expect(
        (await engine.restore(review, RecoveryCancellation())).status,
        RecoveryStatus.runningTimer,
      );
      expect(fixture.gateway.cancellations, isEmpty);
      expect(fixture.generation.available, isTrue);
    } finally {
      await fixture.close();
    }
  });

  test('writer queues outside a pinned export snapshot and running timer races fail closed', () async {
    final fixture = await _Workspace.create();
    try {
      await seedRecoveryOwner(fixture.storage, 'selected');
      await seedRecoveryOwner(fixture.storage, 'inaccessible', select: false);
      final acquired = Completer<void>();
      final release = Completer<void>();
      final engine = fixture.engine(
        checkpoint: (point) async {
          if (point == RecoveryCheckpoint.snapshotAcquired &&
              !acquired.isCompleted) {
            acquired.complete();
            await release.future;
          }
        },
      );
      final length = Stopwatch()..start();
      final output = RecoveryTestFile();
      final capture = engine.export(
        output,
        recoveryTestPassword,
        RecoveryCancellation(),
      );
      await acquired.future;
      var wrote = false;
      final competingWriter = _startHiddenTimer(fixture.storage)
          .then((_) => wrote = true);
      await Future<void>.delayed(const Duration(milliseconds: 25));
      expect(wrote, isFalse);
      release.complete();
      await competingWriter;
      expect(
        length.elapsed,
        greaterThanOrEqualTo(const Duration(milliseconds: 25)),
      );
      expect((await capture).status, RecoveryStatus.exported);
      expect(
        (await engine.prepare(
          output,
          recoveryTestPassword,
          RecoveryCancellation(),
        )).status,
        RecoveryStatus.ready,
      );
      expect(
        (await engine.export(
          RecoveryTestFile(),
          recoveryTestPassword,
          RecoveryCancellation(),
        )).status,
        RecoveryStatus.runningTimer,
      );
    } finally {
      await fixture.close();
    }
  });

  for (final injected in [
    RecoveryCheckpoint.deleted,
    RecoveryCheckpoint.sectionInserted,
    RecoveryCheckpoint.beforeCommit,
  ]) {
    test(
      'failure at ${injected.name} rolls back and revokes the outgoing lifetime',
      () async {
        final fixture = await _Workspace.create();
        try {
          await seedRecoveryOwner(fixture.storage, 'old');
          final old = fixture.generation;
          final ordinary = SqlStore(fixture.database, generation: old);
          final observed = <String>[];
          final stream = ordinary
              .select('SELECT id FROM local_profiles', [], {'local_profiles'})
              .watch()
              .listen((rows) => observed.add(rows.single.read<String>('id')));
          final engine = fixture.engine(
            checkpoint: (point) async {
              if (point == injected) throw StateError('PRIVATE fault');
            },
          );
          final review = await _reviewGolden(engine);
          expect(
            (await engine.restore(review, RecoveryCancellation())).status,
            RecoveryStatus.rolledBack,
          );
          expect(await fixture.owner(), 'old');
          expect(fixture.generation, isNot(same(old)));
          expect(observed, everyElement('old'));
          await expectLater(
            ordinary.write(
              'UPDATE local_profiles SET display_name=?',
              ['bad'],
              {'local_profiles'},
            ),
            throwsStateError,
          );
          await stream.cancel();
        } finally {
          await fixture.close();
        }
      },
    );
  }

  test('changed data after confirmation blocks effects and keeps the original generation', () async {
    final fixture = await _Workspace.create();
    try {
      await seedRecoveryOwner(fixture.storage, 'old');
      final before = fixture.generation;
      final engine = fixture.engine();
      final review = await _reviewGolden(engine);
      await fixture.storage.write(
        'UPDATE local_profiles SET display_name=?',
        ['Changed'],
        {'local_profiles'},
      );
      expect(
        (await engine.restore(review, RecoveryCancellation())).status,
        RecoveryStatus.destinationChanged,
      );
      expect(fixture.generation, same(before));
      expect(fixture.gateway.cancellations, isEmpty);
    } finally {
      await fixture.close();
    }
  });

  test('cleanup after same-ID uncertainty is retryable without losing journal evidence', () async {
    final fixture = await _Workspace.create();
    try {
      await seedRecoveryOwner(fixture.storage, 'golden');
      await fixture.database.customStatement(
        "INSERT INTO device_reminder_requests VALUES(17,'golden','same','start','old',1)",
      );
      fixture.gateway.pendingEffects.addAll({17: 'old', 18: 'orphan'});
      fixture.gateway.failCancel = true;
      final engine = fixture.engine();
      final first = await _reviewGolden(engine);
      expect(
        (await engine.restore(first, RecoveryCancellation())).status,
        RecoveryStatus.reminderCleanupBlocked,
      );
      expect(
        (await fixture.storage
                .select(
                  'SELECT acknowledged,fingerprint FROM device_reminder_requests',
                )
                .getSingle())
            .data,
        {'acknowledged': 0, 'fingerprint': 'old'},
      );
      expect(await fixture.owner(), 'golden');
      expect(
        (await fixture.storage
                .select('SELECT display_name FROM local_profiles')
                .getSingle())
            .data
            .values
            .single,
        'Profile golden',
      );
      fixture.gateway.failCancel = false;
      final review = await engine.review(first.candidate);
      expect(
        (await engine.restore(review.value!, RecoveryCancellation())).status,
        RecoveryStatus.restored,
      );
      expect(fixture.gateway.cancellations, [17, 17, 18]);
      expect(
        (await fixture.storage
                .select(
                  'SELECT fingerprint FROM device_reminder_requests ORDER BY id',
                )
                .get())
            .map((r) => r.data.values.single),
        [null, null],
      );
    } finally {
      await fixture.close();
    }
  });

  test('unsupported delivery blocks possible effects and allows a clean store with pending reconciliation', () async {
    final fixture = await _Workspace.create();
    try {
      fixture.gateway.current = ReminderCapability.unsupported;
      fixture.reminderSuccess = false;
      await seedRecoveryOwner(fixture.storage, 'old');
      await fixture.database.customStatement(
        "INSERT INTO device_reminder_requests VALUES(17,'old','slot','key','possible',0)",
      );
      final engine = fixture.engine();
      final first = await _reviewGolden(engine);
      expect(
        (await engine.restore(first, RecoveryCancellation())).status,
        RecoveryStatus.reminderCleanupBlocked,
      );
      expect(await fixture.owner(), 'old');
      await fixture.storage.write(
        'UPDATE device_reminder_requests SET fingerprint=NULL',
        [],
        {'device_reminder_requests'},
      );
      fixture.gateway.pendingEffects[39] = 'possible cached output';
      final blocked = await engine.review(first.candidate);
      expect(
        (await engine.restore(blocked.value!, RecoveryCancellation())).status,
        RecoveryStatus.reminderCleanupBlocked,
      );
      expect(await fixture.owner(), 'old');
      fixture.gateway.pendingEffects.clear();
      final next = await engine.review(first.candidate);
      expect(
        (await engine.restore(next.value!, RecoveryCancellation())).status,
        RecoveryStatus.restoredReminderPending,
      );
      final committed = fixture.generation;
      fixture.reminderSuccess = true;
      expect((await engine.retryReminders()).status, RecoveryStatus.ready);
      expect(await fixture.owner(), 'golden');
      expect(fixture.generation, same(committed));
      expect(fixture.gateway.cancellations, isEmpty);
    } finally {
      await fixture.close();
    }
  });

  test(
    'post-commit acknowledgement uncertainty reopens and never replays SQL',
    () async {
      final folder = await Directory.systemTemp.createTemp(
        'zamaan-recovery-ack-',
      );
      final fixture = await _Workspace.create(
        file: File('${folder.path}/ack.sqlite'),
      );
      try {
        await seedRecoveryOwner(fixture.storage, 'old');
        var commits = 0;
        final engine = fixture.engine(
          checkpoint: (point) async {
            if (point == RecoveryCheckpoint.afterCommit) {
              commits++;
              throw StateError('PRIVATE lost reply');
            }
          },
        );
        final review = await _reviewGolden(engine);
        expect(
          (await engine.restore(review, RecoveryCancellation())).status,
          RecoveryStatus.outcomeUnknown,
        );
        expect(await fixture.owner(), 'golden');
        expect(fixture.reopened, 1);
        expect((await engine.resolveStorage()).status, RecoveryStatus.ready);
        expect(
          (await engine.restore(review, RecoveryCancellation())).status,
          RecoveryStatus.destinationChanged,
        );
        expect(commits, 1);
      } finally {
        await fixture.close();
        await folder.delete(recursive: true);
      }
    },
  );

  test('failed identity reload keeps the durable result gated until verified reopen', () async {
    final folder = await Directory.systemTemp.createTemp(
      'zamaan-recovery-reload-',
    );
    final workspace = await _Workspace.create(
      file: File('${folder.path}/reload.sqlite'),
    );
    try {
      await seedRecoveryOwner(workspace.storage, 'old');
      workspace.failReload = true;
      final engine = workspace.engine();
      final review = await _reviewGolden(engine);
      expect(
        (await engine.restore(review, RecoveryCancellation())).status,
        RecoveryStatus.outcomeUnknown,
      );
      expect(workspace.maintaining, isTrue);
      expect(workspace.generation.available, isFalse);
      expect(await workspace.owner(), 'golden');
      expect(
        (await engine.restore(review, RecoveryCancellation())).status,
        RecoveryStatus.outcomeUnknown,
      );
      workspace.failReload = false;
      expect((await engine.resolveStorage()).status, RecoveryStatus.ready);
      expect(workspace.generation.available, isTrue);
      expect(await workspace.owner(), 'golden');
    } finally {
      await workspace.close();
      await folder.delete(recursive: true);
    }
  });

  test(
    'file errors, unverified output and cancellation are typed and sanitized',
    () async {
      final fixture = await _Workspace.create();
      try {
        final engine = fixture.engine();
        final file = RecoveryTestFile()..failRead = true;
        expect(
          (await engine.prepare(file, '', RecoveryCancellation())).status,
          RecoveryStatus.fileReadFailed,
        );
        expect(
          (await engine.prepare(null, '', RecoveryCancellation())).status,
          RecoveryStatus.cancelled,
        );
        expect(
          (await engine.export(
            RecoveryTestFile(),
            recoveryTestPassword,
            RecoveryCancellation(),
          )).status,
          RecoveryStatus.noProfiles,
        );
        await seedRecoveryOwner(fixture.storage, 'old');
        for (final status in [
          RecoveryStatus.fileWriteFailed,
          RecoveryStatus.exportPartial,
          RecoveryStatus.exportUnverified,
        ]) {
          final destination = RecoveryTestFile(_golden().bytes)
            ..output = status;
          expect(
            (await engine.export(
              destination,
              recoveryTestPassword,
              RecoveryCancellation(),
            )).status,
            status,
          );
          expect(destination.bytes, _golden().bytes);
        }
        final cancelled = RecoveryCancellation()..cancel();
        expect(
          (await engine.export(file, recoveryTestPassword, cancelled)).status,
          RecoveryStatus.cancelled,
        );
      } finally {
        await fixture.close();
      }
    },
  );

  test('Windows output verifies new ciphertext and never clobbers an existing archive', () async {
    final directory = await Directory.systemTemp.createTemp(
      'zamaan-recovery-file-',
    );
    try {
      final file = File('${directory.path}/archive.zamaan');
      final output = WindowsRecoveryOutput(file);
      final bytes = _golden().bytes!;
      expect(
        await output.publish(bytes, RecoveryCancellation()),
        RecoveryStatus.exported,
      );
      expect(await file.readAsBytes(), bytes);
      expect(
        await output.publish(
          Uint8List.fromList([7, 8, 9]),
          RecoveryCancellation(),
        ),
        RecoveryStatus.fileWriteFailed,
      );
      expect(await file.readAsBytes(), bytes);
      expect(await directory.list().length, 1);
    } finally {
      await directory.delete(recursive: true);
    }
  }, skip: !Platform.isWindows);

  test('production composition restores fresh storage then revokes same-ID lazy and late commands', () async {
    final directory = await Directory.systemTemp.createTemp(
      'zamaan-recovery-composition-',
    );
    try {
      final file = File('${directory.path}/canonical.sqlite');
      await init(
        installationOpener: () async {
          final lock = await InstallationLock.acquire(directory);
          return (
            open: () => openCheckedNativeDatabase(file),
            reopen: () => openCheckedNativeDatabase(file),
            release: lock.close,
            exclusive: true,
          );
        },
        clock: () => recoveryTestClock,
        reminderGateway: RecoveryTestGateway(),
      );
      final engine = installationRecovery!;
      final first = await _reviewGolden(engine);
      expect(first.freshStore, isTrue);
      expect(
        (await engine.restore(first, RecoveryCancellation())).status,
        RecoveryStatus.restored,
      );
      expect(sl<CurrentUserProvider>().userId, 'golden');
      final old = sl;
      final oldIdentity = old<UserRepository>();
      final oldTimes = old<TimeTrackingRepository>();
      final oldSchedules = old<ScheduleRepository>();
      CurrentUserProvider lateLookup() => old<CurrentUserProvider>();
      final second = await engine.review(first.candidate);
      expect(
        (await engine.restore(second.value!, RecoveryCancellation())).status,
        RecoveryStatus.restored,
      );
      expect(sl, isNot(same(old)));
      expect(sl<CurrentUserProvider>().userId, 'golden');
      expect(lateLookup, throwsStateError);
      expect((await oldIdentity.getCurrentUser()).isLeft(), isTrue);
      expect(
        (await oldTimes.start(
          sessionId: 'stale-timer',
          target: WorkTarget.task('old'),
        )).isLeft(),
        isTrue,
      );
      expect(oldSchedules, isNot(same(sl<ScheduleRepository>())));
      expect(workspaceGraph.value, same(sl));
    } finally {
      await sl.reset();
      await directory.delete(recursive: true);
    }
  }, skip: !Platform.isWindows);
  test(
    'failed native startup keeps unreadable SQLite and its sidecars for retry',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'zamaan-recovery-unreadable-',
      );
      try {
        final file = File('${directory.path}/damaged.sqlite');
        final original = [for (var i = 0; i < 512; i++) i % 101];
        await file.writeAsBytes(original);
        final wal = File('${file.path}-wal');
        final shm = File('${file.path}-shm');
        await wal.writeAsBytes([1, 2, 3]);
        await shm.writeAsBytes([4, 5, 6]);
        Future<void> start() => init(
          installationOpener: () async {
            final lock = await InstallationLock.acquire(directory);
            return (
              open: () => openCheckedNativeDatabase(file),
              reopen: () => openCheckedNativeDatabase(file),
              release: lock.close,
              exclusive: true,
            );
          },
        );
        final unreadable = throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'Local storage has an unreadable database header.',
          ),
        );
        await expectLater(start(), unreadable);
        expect(installationRecovery, isNull);
        await expectLater(start(), unreadable);
        expect(await file.readAsBytes(), original);
        expect(await wal.readAsBytes(), [1, 2, 3]);
        expect(await shm.readAsBytes(), [4, 5, 6]);
      } finally {
        await directory.delete(recursive: true);
      }
    },
    skip: !Platform.isWindows,
  );

  test('production reminder retry reuses cleaned identity and schedules only future intent', () async {
    final directory = await Directory.systemTemp.createTemp(
      'zamaan-recovery-reminders-',
    );
    try {
      final clock = DateTime.utc(2030, 1, 2, 7, 55);
      final saved = RecoveryTestFile();
      final source = await _Workspace.create();
      try {
        await seedRecoveryHistory(source.storage);
        // This fixed child deadline is already overdue when the restored
        // occurrence's at-start reminder is still in the future.
        await source.storage.write(
          'INSERT INTO work_deadlines VALUES(?,?,?,?,?,?,?,?)',
          [
            'subtask:sub',
            'owner',
            null,
            'sub',
            21916,
            450,
            'UTC',
            DateTime.utc(2030, 1, 2, 7, 30).millisecondsSinceEpoch,
          ],
          {'work_deadlines'},
        );
        await source.storage.write(
          'INSERT INTO reminder_schedule_settings VALUES(?,?,?)',
          ['fixed', 'owner', '[1,[["atStart",0,null]]]'],
          {'reminder_schedule_settings'},
        );
        expect(
          (await source.engine().export(
            saved,
            recoveryTestPassword,
            RecoveryCancellation(),
          )).status,
          RecoveryStatus.exported,
        );
      } finally {
        await source.close();
      }
      final file = File('${directory.path}/canonical.sqlite');
      final gateway = RecoveryTestGateway()
        ..current = ReminderCapability.permissionBlocked;
      await init(
        installationOpener: () async {
          final lock = await InstallationLock.acquire(directory);
          return (
            open: () => openCheckedNativeDatabase(file),
            reopen: () => openCheckedNativeDatabase(file),
            release: lock.close,
            exclusive: true,
          );
        },
        clock: () => clock,
        reminderGateway: gateway,
        deviceZone: const _TestZone(),
      );
      final old = sl<SqlStore>();
      await seedRecoveryOwner(old, 'owner');
      await old.write(
        'INSERT INTO device_reminder_requests VALUES(?, ?, ?, ?, ?, ?)',
        [37, 'owner', 'fixed-slot', '["atStart",0,null]', 'old', 1],
        {'device_reminder_requests'},
      );
      gateway.pendingEffects[37] = 'old';
      final engine = installationRecovery!;
      final candidate = await engine.prepare(
        saved,
        recoveryTestPassword,
        RecoveryCancellation(),
      );
      final review = await engine.review(candidate.value!);
      expect(
        (await engine.restore(review.value!, RecoveryCancellation())).status,
        RecoveryStatus.restoredReminderPending,
      );
      expect(gateway.cancellations, [37]);
      expect(gateway.scheduled, isEmpty);
      final restoredGraph = sl;
      final outgoingDeadlines = restoredGraph<DeadlineRepository>();
      final target = WorkTarget.subtask('sub');
      final deadline = (await outgoingDeadlines.observe(
        'owner',
        target,
      )).fold((failure) => throw failure, (value) => value);
      expect(
        deadline.value,
        DeadlineValue(
          DeadlineIntent(21916, minuteOfDay: 450, timezoneId: 'UTC'),
          dueMs: DateTime.utc(2030, 1, 2, 7, 30).millisecondsSinceEpoch,
        ),
      );
      expect(deadline.value!.isOverdueAt(clock), isTrue);
      gateway.current = ReminderCapability.exact;
      expect((await engine.retryReminders()).status, RecoveryStatus.ready);
      expect(sl, same(restoredGraph));
      expect(
        (await outgoingDeadlines.observe(
          'owner',
          target,
        )).fold((failure) => throw failure, (value) => value),
        deadline,
      );
      expect(gateway.scheduled, contains((37, DateTime.utc(2030, 1, 2, 8))));
      expect(
        gateway.scheduled.every((request) => request.$2.isAfter(clock)),
        isTrue,
      );
      final outgoingSchedules = restoredGraph<ScheduleRepository>();
      final definitions = await outgoingSchedules.forTarget(
        WorkTarget.subtask('sub'),
      );
      final retained = definitions
          .getOrElse(() => [])
          .singleWhere((schedule) => schedule.id == 'fixed');
      final next = await engine.review(candidate.value!);
      expect(
        (await engine.restore(next.value!, RecoveryCancellation())).status,
        RecoveryStatus.restored,
      );
      final stale = await outgoingSchedules.materialize(
        retained,
        MaterializationWindow(
          from: clock,
          until: clock.add(const Duration(hours: 1)),
          civilFrom: 21916,
          civilUntil: 21917,
        ),
      );
      expect(stale.isLeft(), isTrue);
      // Same-ID restore replaces the entire graph, including deadline authority.
      // An old observation may not delete a newly restored identical value.
      expect(
        (await outgoingDeadlines.replace(deadline, null)).isLeft(),
        isTrue,
      );
      final fresh = sl<DeadlineRepository>();
      expect(fresh, isNot(same(outgoingDeadlines)));
      expect(
        (await fresh.observe(
          'owner',
          target,
        )).fold((failure) => throw failure, (value) => value),
        deadline,
      );
    } finally {
      await sl.reset();
      await directory.delete(recursive: true);
    }
  }, skip: !Platform.isWindows);
}

/// Deterministic destination zone for the normal materializer in Windows tests.
final class _TestZone implements DeviceScheduleZoneProvider {
  /// Injects the same named timezone for every capture.
  const _TestZone();

  /// Supplies only a named zone. Scheduling owns rules and offsets.
  @override
  Future<String> capture() async => 'Asia/Tehran';
}

/// An ordinary running timer on an owner who is absent from the current UI.
Future<void> _startHiddenTimer(SqlStore sql) => sql.transaction(() async {
  await sql.write(
    "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES('hidden','inaccessible','Hidden',0,0,'low','pending',0)",
    [],
    {'tasks'},
  );
  await sql.write(
    "INSERT INTO time_sessions VALUES('timer','inaccessible','hidden',NULL,NULL,'running','timer',0)",
    [],
    {'time_sessions'},
  );
  await sql.write(
    "INSERT INTO time_segments VALUES('open','inaccessible','timer',0,NULL)",
    [],
    {'time_segments'},
  );
});

/// Loads a fresh owned encrypted input from independently generated bytes.
RecoveryTestFile _golden() =>
    RecoveryTestFile(base64Decode(recoveryGoldenBase64));

/// Converts compact published hexadecimal vectors to exact bytes.
Uint8List _hex(String value) => Uint8List.fromList([
  for (var i = 0; i < value.length; i += 2)
    int.parse(value.substring(i, i + 2), radix: 16),
]);

/// Decrypts a synthetic export inside the test to make authenticated mutations
/// of actual v8 sections. All values and the test password are disposable.
Future<String> _syntheticPayload(Uint8List bytes) async {
  final header = Uint8List.sublistView(bytes, 0, 38);
  final key =
      await const DartArgon2id(
        memory: 65536,
        iterations: 3,
        parallelism: 4,
        hashLength: 32,
        maxIsolates: 1,
      ).deriveKey(
        secretKey: SecretKey(utf8.encode(recoveryTestPassword)),
        nonce: Uint8List.sublistView(header, 6, 22),
      );
  try {
    final end = bytes.length - 16;
    return utf8.decode(
      await DartAesGcm.with256bits().decrypt(
        SecretBox(
          Uint8List.sublistView(bytes, 38, end),
          nonce: Uint8List.sublistView(header, 22, 34),
          mac: Mac(Uint8List.sublistView(bytes, end)),
        ),
        secretKey: key,
        aad: header,
      ),
    );
  } finally {
    key.destroy();
  }
}

/// Seals synthetic adversarial bytes with a known test-only fixture key. This
/// exercises authenticated validation instead of just damaging ciphertext.
Future<RecoveryTestFile> _authenticatedFixture(List<int> body) async {
  final header = Uint8List.fromList(_golden().bytes!.sublist(0, 38));
  ByteData.sublistView(header).setUint32(34, body.length);
  final key = SecretKeyData(
    _hex(recoveryGoldenKeyHex),
    overwriteWhenDestroyed: true,
  );
  try {
    final sealed = await DartAesGcm.with256bits().encrypt(
      body,
      secretKey: key,
      nonce: Uint8List.sublistView(header, 22, 34),
      aad: header,
    );
    return RecoveryTestFile(
      Uint8List.fromList([
        ...header,
        ...sealed.cipherText,
        ...sealed.mac.bytes,
      ]),
    );
  } finally {
    key.destroy();
  }
}

/// Prepares the independent fixture and reviews its exact destination.
Future<RecoveryReview> _reviewGolden(RecoveryEngine engine) async {
  final candidate = await engine.prepare(
    _golden(),
    recoveryTestPassword,
    RecoveryCancellation(),
  );
  expect(candidate.status, RecoveryStatus.ready);
  final review = await engine.review(candidate.value!);
  expect(review.status, RecoveryStatus.ready);
  return review.value!;
}

/// SQLite-backed test workspace with deterministic graph release and explicit
/// hardware-independent reminder reconciliation outcome.
final class _Workspace implements RecoveryWorkspace {
  /// Owns the fixture [database] and optional durable [file] for reopen tests.
  _Workspace(this.database, this.file);

  /// Real SQLite database, reopened on lost-acknowledgement probes.
  ZamaanDatabase database;

  /// Optional disposable file retained for reopen.
  final File? file;

  /// Selected generation; stays revoked when the gate cannot be released.
  WorkspaceGeneration generation = WorkspaceGeneration();

  /// Serial maintenance ownership.
  bool maintaining = false;

  /// Final result returned by isolated reminder retry.
  bool reminderSuccess = true;

  /// Injects failure before a revoked generation's replacement is published.
  bool failReload = false;

  /// Number of ordinary reminder passes, including rollback recovery.
  int reconciled = 0;

  /// Number of times the same durable SQLite file was reopened.
  int reopened = 0;

  /// Native effects observed even when SQLite rolls back.
  final gateway = RecoveryTestGateway();

  /// Opens the schema through ordinary production migrations.
  static Future<_Workspace> create({File? file}) async {
    final database = ZamaanDatabase(
      file == null ? NativeDatabase.memory() : NativeDatabase(file),
    );
    await database.initialize();
    return _Workspace(database, file);
  }

  /// Private test authority over synthetic storage.
  @override
  bool get recoverySupported => true;

  /// Unique composition identity unrelated to records.
  @override
  Object get lifetime => generation;

  /// Privileged store for test orchestration and the engine's maintenance.
  @override
  SqlStore get storage => SqlStore(database);

  /// Acquires the same generation admission contract used by production.
  @override
  Future<RecoveryMaintenance?> acquire(Object expectedLifetime) async {
    if (maintaining || !identical(lifetime, expectedLifetime)) return null;
    maintaining = true;
    await generation.suspend();
    return _Lease(this);
  }

  /// Records a test-only reminder reconciliation without creating records.
  @override
  Future<bool> reconcileReminders() async {
    reconciled++;
    return reminderSuccess;
  }

  /// Constructs the production engine with deterministic fault boundaries.
  RecoveryEngine engine({
    Future<void> Function(RecoveryCheckpoint)? checkpoint,
  }) => RecoveryEngine(
    workspace: this,
    gateway: gateway,
    clock: () => recoveryTestClock,
    checkpoint: checkpoint,
  );

  /// Reads the authoritative selection for rollback and restart assertions.
  Future<String?> owner() async =>
      (await storage
                  .select('SELECT profile_id FROM local_profile_selection')
                  .getSingleOrNull())
              ?.data
              .values
              .single
          as String?;

  /// Releases the test connection before directory cleanup.
  Future<void> close() => database.close();
}

/// Supports deterministic revoke, reopen and publish for disposable fixtures.
final class _Lease implements RecoveryMaintenance {
  /// Admits replacement exclusively over the fixture's active workspace.
  _Lease(this.workspace);

  /// Workspace held gated while cancellation and SQL are in progress.
  final _Workspace workspace;

  /// Distinguishes resuming the old generation from rebuilding after rollback.
  bool revoked = false;

  /// Privileged connection under this fixture's lease.
  @override
  SqlStore get storage => workspace.storage;

  /// Permanently retires the outgoing generation.
  @override
  Future<void> revoke() async {
    workspace.generation.revoke();
    revoked = true;
  }

  /// Reopens only the exact disposable native file supplied by the test.
  @override
  Future<void> reopen() async {
    await workspace.database.close();
    workspace.database = ZamaanDatabase(NativeDatabase(workspace.file!));
    await workspace.database.initialize();
    workspace.reopened++;
  }

  /// Publishes a new generation only if maintenance revoked the original.
  @override
  Future<void> release() async {
    if (revoked) {
      if (workspace.failReload) {
        throw StateError('PRIVATE identity reload error');
      }
      workspace.generation = WorkspaceGeneration();
    } else {
      workspace.generation.resume();
    }
    workspace.maintaining = false;
  }
}
