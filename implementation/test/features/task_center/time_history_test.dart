// Behavior verification for time history. Synthetic fixtures isolate rollback, mapping,
// integrity and lifecycle assertions from production data.
//
import 'dart:async';

import 'package:zamaan/features/task_center/domain/entities/time_accounting.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_history_queries.dart';

import 'dart:io';

import 'package:drift/drift.dart' show QueryRow, Selectable;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/open_database_native.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_time_tracking_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_goal_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/work_record_access.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/presentation/history/history_filters.dart';
import 'package:zamaan/features/task_center/presentation/history/time_history_cubit.dart';
import 'package:zamaan/features/task_center/presentation/reports/report_summary.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';

/// Unwraps test success and throws on unexpected failure, preventing silent fallback
/// assertions.
T right<T>(EResult<T> result) =>
    result.fold((f) => throw StateError(f.message), (value) => value);

/// Measures audit rows actually returned by SQLite, before repository grouping.
/// Only audit result sets are wrapped; all SQL, arguments and transactions stay
/// on the real disposable database.
final class _AuditReadProbe extends SqlStore {
  /// Uses the suite-owned connection without taking ownership of its lifetime.
  _AuditReadProbe(super.database);

  /// Last fetched row count per audit result set, independent of elapsed time.
  final counts = <String, int>{};

  /// Sum of elapsed one-shot SQLite/Drift result fetches since the last reset.
  /// This includes row materialization, not pure SQLite execution alone.
  int fetchMicros = 0;

  /// Total rows transferred by those fetches, including unclassified queries.
  int resultRows = 0;

  /// Starts fresh measurement without disturbing existing audit count checks.
  void resetMeasurements() {
    fetchMicros = 0;
    resultRows = 0;
  }

  /// Observes correction, clock and organization audit query result sizes.
  @override
  Selectable<QueryRow> select(
    String sql, [
    List<Object?> args = const [],
    Set<String> tables = const {},
  ]) {
    final query = super.select(sql, args, tables);
    final key = sql.contains('SELECT c.* FROM time_corrections')
        ? 'corrections'
        : sql.contains('SELECT c.* FROM timer_clock_events')
        ? 'clock'
        : sql.contains('SELECT c.* FROM time_organization_attributions')
        ? 'organization'
        : sql.contains('SELECT totals.*,CASE WHEN')
        ? 'reportTotals'
        : sql.contains('h.bucket=t.bucket')
        ? 'reportOrganization'
        : null;
    return _CountedAudit(query, (count, micros) {
      if (key != null) counts[key] = count;
      fetchMicros += micros;
      resultRows += count;
    });
  }
}

/// Records actual one-shot result sizes without modifying rows or ordering.
final class _CountedAudit with Selectable<QueryRow> {
  /// Wraps the real SQLite query and a fixture-local row-count callback.
  _CountedAudit(this.query, this.record);

  /// The original query, including all bound parameters.
  final Selectable<QueryRow> query;

  /// Receives row count and fetch elapsed microseconds before repository mapping.
  final void Function(int count, int micros) record;

  /// Retains every row and records the actual result size.
  @override
  Future<List<QueryRow>> get() async {
    final watch = Stopwatch()..start();
    final rows = await query.get();
    watch.stop();
    record(rows.length, watch.elapsedMicroseconds);
    return rows;
  }

  /// Preserves stream behavior; the production audit queries use get().
  @override
  Stream<List<QueryRow>> watch() => query.watch();
}

/// Pauses one transaction before it enters SQLite, modeling a queued operation
/// without blocking the separate identity fixture's selection transaction.
final class _HistoryAdmissionGate extends SqlStore {
  /// Uses the existing fixture connection; only this repository sees the gate.
  _HistoryAdmissionGate(super.database);

  /// Signals that the repository has reached transaction admission.
  final entered = Completer<void>();

  /// Released by the test after the selected profile has changed.
  final release = Completer<void>();

  /// Delegates to the ordinary real transaction after the controlled delay.
  @override
  Future<T> transaction<T>(Future<T> Function() action) async {
    entered.complete();
    await release.future;
    return super.transaction(action);
  }
}

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
  // Arrange only synthetic records/connections. Assertions below exercise the
  // named success/failure scenarios; teardown must never remove live user data.
  late ZamaanDatabase db;
  late DriftLocalIdentity identity;
  late DriftTimeTrackingRepository time;
  late DriftTaskGoalRepository goals;
  final clock = DateTime.utc(2026, 12, 3, 12);
  final start = DateTime.utc(2026, 12, 2, 8);
  final task = WorkTarget.task('task');
  final child = WorkTarget.subtask('child');

  /// Computes connect from the supplied inputs using the explicit implementation below.
  /// Await the returned operation before relying on its outcome.
  Future<void> connect(ZamaanDatabase database, {bool seed = true}) async {
    db = database;
    await db.initialize();
    identity = DriftLocalIdentity(SqlStore(db));
    await identity.load();
    if (seed) {
      right(
        await identity.createLocalUser(
          UserEntity.createLocal(displayName: 'Local'),
        ),
      );
      await db.customStatement(
        "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Read',0,1,'medium','pending',0)",
        [identity.userId],
      );
      await db.customStatement(
        "INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms) VALUES ('child',?,'task','Chapter','medium','pending',0)",
        [identity.userId],
      );
    }
    final access = WorkRecordAccess(SqlStore(db), identity, clock: () => clock);
    time = DriftTimeTrackingRepository(access);
    goals = DriftTaskGoalRepository(access);
  }

  setUp(() => connect(ZamaanDatabase(NativeDatabase.memory())));
  tearDown(() async {
    await identity.dispose();
    await db.close();
  });

  test(
    'manual target and standalone histories are isolated and reactive',
    () async {
      final parentUpdate = time
          .watchHistory(target: task)
          .firstWhere((rows) => rows.length == 1);
      right(
        await time.recordManual(
          sessionId: 'parent',
          target: task,
          from: start,
          until: start.add(const Duration(hours: 1)),
        ),
      );
      expect((await parentUpdate).single.target, task);
      right(
        await time.recordManual(
          sessionId: 'child',
          target: child,
          from: start,
          until: start.add(const Duration(minutes: 10)),
        ),
      );
      right(
        await time.recordManual(
          sessionId: 'free',
          from: start,
          until: start.add(const Duration(minutes: 30)),
        ),
      );
      final all = await time.watchHistory().first;
      expect(all.length, 3);
      expect(
        all.singleWhere((e) => e.original.sessionId == 'free').target,
        isNull,
      );
      expect(
        (await time.watchHistory(target: task).first).single.original.sessionId,
        'parent',
      );
      expect(
        (await time.watchHistory(target: child).first).single.targetLabel,
        'Read / Chapter',
      );
      expect(
        right(await time.recordedDuration(task)),
        const Duration(hours: 1),
      );
      expect(
        right(await time.recordedDuration(child)),
        const Duration(minutes: 10),
      );
    },
  );

  // Representative synthetic history: 5,000 original intervals, two retained
  // corrections, one restart observation and one organization snapshot each.
  // Seed in SQL so the probes measure production reads and the report projection.
  test('7.17-A scoped history fetches only matching audit rows', () async {
    const total = int.fromEnvironment(
      'ZAMAAN_REPORT_INTERVALS',
      defaultValue: 5000,
    );
    const selected = 12;
    final owner = identity.userId;
    final epoch = start.millisecondsSinceEpoch;
    await db.transaction(() async {
      await db.customStatement(
        """WITH RECURSIVE n(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM n WHERE i<?)
        INSERT INTO time_sessions(id,owner_id,task_id,subtask_id,occurrence_id,state,source,created_at_ms)
        SELECT 'capacity-session-'||i,?,CASE WHEN i<=? THEN 'task' END,
          CASE WHEN i>? THEN 'child' END,NULL,'stopped','timer',? FROM n""",
        [total, owner, selected, selected, epoch],
      );
      await db.customStatement(
        """WITH RECURSIVE n(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM n WHERE i<?)
        INSERT INTO time_segments(id,owner_id,session_id,started_at_ms,ended_at_ms)
        SELECT 'capacity-segment-'||i,?,'capacity-session-'||i,
          ?+i*120000,?+i*120000+60000 FROM n""",
        [total, owner, epoch, epoch],
      );
      await db.customStatement(
        """INSERT INTO time_corrections(segment_id,revision,started_at_ms,ended_at_ms,reason,created_at_ms)
        SELECT id,1,started_at_ms,ended_at_ms+1000,'First review',ended_at_ms+2000
        FROM time_segments WHERE owner_id=?""",
        [owner],
      );
      await db.customStatement(
        """INSERT INTO time_corrections(segment_id,revision,started_at_ms,ended_at_ms,reason,created_at_ms)
        SELECT id,2,started_at_ms,ended_at_ms+2000,'Second review',ended_at_ms+3000
        FROM time_segments WHERE owner_id=?""",
        [owner],
      );
      await db.customStatement(
        """INSERT INTO timer_clock_events(id,segment_id,kind,observed_at_ms)
        SELECT 'restart-'||id,id,'reconstructed',started_at_ms+1000
        FROM time_segments WHERE owner_id=?""",
        [owner],
      );
      await db.customStatement(
        """INSERT INTO time_organization_attributions(segment_id,revision,captured_at_ms,tags_json)
        SELECT id,0,started_at_ms,'[]' FROM time_segments WHERE owner_id=?""",
        [owner],
      );
    });
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    final probe = _AuditReadProbe(db);
    final reader = DriftTimeTrackingRepository(
      WorkRecordAccess(probe, identity, clock: () => clock),
    );
    final watch = Stopwatch()..start();
    final scoped = await reader.watchHistory(target: task).first;
    watch.stop();
    final scopedMicros = watch.elapsedMicroseconds;
    expect(scoped.length, selected);
    expect(probe.counts, {
      'corrections': selected * 2,
      'clock': selected,
      'organization': selected,
    });
    expect(scoped.every((entry) => entry.target == task), isTrue);
    expect(scoped.every((entry) => entry.revision == 2), isTrue);
    expect(
      scoped.every((entry) => entry.duration == const Duration(seconds: 62)),
      isTrue,
    );
    expect(
      scoped.every(
        (entry) =>
            entry.clockEvents.single.kind == TimerClockEventKind.reconstructed,
      ),
      isTrue,
    );
    watch
      ..reset()
      ..start();
    final global = await reader.watchHistory().first;
    watch.stop();
    expect(global.length, total);
    final globalMicros = watch.elapsedMicroseconds;
    expect(probe.counts, {
      'corrections': total * 2,
      'clock': total,
      'organization': total,
    });
    // Exact equality protects all original/corrected fields, audit order and
    // provenance, not just totals or target IDs.
    expect(scoped, global.where((entry) => entry.target == task).toList());
    final subtask = await reader.watchHistory(target: child).first;
    expect(subtask, global.where((entry) => entry.target == child).toList());
    expect(probe.counts, {
      'corrections': (total - selected) * 2,
      'clock': total - selected,
      'organization': total - selected,
    });
    watch
      ..reset()
      ..start();
    final report = ReportSummary.fromHistory(
      global,
      const HistoryFilter(),
      clock,
    );
    watch.stop();
    final projectionMicros = watch.elapsedMicroseconds;
    expect(report.closedCount, total);
    expect(report.correctedCount, total);
    expect(report.groups, hasLength(2));
    expect(report.timerMicros, BigInt.from(total * 62000000));
    final all = const HistoryFilter().scope(clock);
    probe.resetMeasurements();
    watch
      ..reset()
      ..start();
    final page = await reader.watchHistoryPage(all, 0).first;
    watch.stop();
    final pageMicros = watch.elapsedMicroseconds;
    final pageFetchMicros = probe.fetchMicros;
    final pageResultRows = probe.resultRows;
    expect(page.entries, global.take(25).toList());
    expect(page.count, total);
    expect(page.closedCount, total);
    expect(page.recordedMicros, report.timerMicros);
    expect(probe.counts, {'corrections': 50, 'clock': 25, 'organization': 25});
    final next = await reader.watchHistoryPage(all, 1).first;
    expect(next.entries, global.skip(25).take(25).toList());
    expect(next.recordedMicros, page.recordedMicros);
    final exact = await reader
        .watchHistoryPage(HistoryFilter(target: task).scope(clock), 20)
        .first;
    expect(exact.page, 0);
    expect(exact.entries, scoped);

    watch
      ..reset()
      ..start();
    final reportRows = await reader.watchReportHistory(all).first;
    watch.stop();
    final reportReadMicros = watch.elapsedMicroseconds;
    expect(probe.counts['corrections'], total);
    expect(probe.counts['organization'], total);
    expect(reportRows.every((row) => row.clockEvents.isEmpty), isTrue);
    watch
      ..reset()
      ..start();
    final projected = ReportSummary.fromHistory(
      reportRows,
      const HistoryFilter(),
      clock,
    );
    final priorOrganizations = projected.organizations(all.window);
    watch.stop();
    final priorSummaryMicros = watch.elapsedMicroseconds;
    expect(projected.coverage.recordedMicros, report.coverage.recordedMicros);
    expect(projected.coverage.uniqueMicros, report.coverage.uniqueMicros);
    expect(projected.correctedCount, report.correctedCount);

    // Compare the database aggregate with the prior all-dates projection on
    // the same retained correction and organization workload.
    probe.resetMeasurements();
    watch
      ..reset()
      ..start();
    final totals = await reader.watchTimeReport(all, organization: true).first;
    watch.stop();
    final aggregateReadMicros = watch.elapsedMicroseconds;
    final aggregateFetchMicros = probe.fetchMicros;
    final aggregateResultRows = probe.resultRows;
    expect(totals.closedCount, projected.closedCount);
    expect(totals.correctedCount, projected.correctedCount);
    expect(totals.coverage.recordedMicros, projected.coverage.recordedMicros);
    expect(totals.coverage.uniqueMicros, projected.coverage.uniqueMicros);
    expect(totals.timerMicros, projected.timerMicros);
    expect(
      totals.groups.map((group) => group.target),
      projected.groups.map((group) => group.target),
    );
    expect(totals.organizations.single.micros, projected.timerMicros);
    watch
      ..reset()
      ..start();
    final summary = ReportSummary.fromTotals(totals);
    final summaryOrganizations = summary.organizations(all.window);
    watch.stop();
    final aggregateSummaryMicros = watch.elapsedMicroseconds;
    expect(summary.coverage.recordedMicros, projected.coverage.recordedMicros);
    expect(
      summaryOrganizations.single.micros,
      priorOrganizations.single.micros,
    );
    expect(
      probe.counts['reportTotals'],
      lessThanOrEqualTo(2 * ((total + 255) ~/ 256) + 1),
    );
    debugPrint(
      '8.3 CAPACITY: aggregateMicros=$aggregateReadMicros '
      'totalsRows=${probe.counts['reportTotals']} organizationRows=${probe.counts['reportOrganization']}',
    );
    debugPrint(
      '8.4 CAPACITY: segments=$total '
      'historyFetchMicros=$pageFetchMicros historyTransferRows=$pageResultRows '
      'historyRepositoryMicros=$pageMicros '
      'priorSummaryMicros=$priorSummaryMicros priorTotalMicros=${reportReadMicros + priorSummaryMicros} '
      'aggregateFetchMicros=$aggregateFetchMicros aggregateTransferRows=$aggregateResultRows '
      'aggregateRepositoryMicros=$aggregateReadMicros aggregateSummaryMicros=$aggregateSummaryMicros '
      'aggregateTotalMicros=${aggregateReadMicros + aggregateSummaryMicros}',
    );
    final TimeHistoryScope bounded = (
      target: task,
      standalone: false,
      occurrenceId: null,
      window: TimeAccountingWindow(
        start: start.add(const Duration(seconds: 150)),
        end: start.add(const Duration(seconds: 270)),
      ),
      now: clock,
    );
    final clipped = await reader.watchHistoryPage(bounded, 0).first;
    expect(clipped.entries, [scoped[11], scoped[10]].reversed.toList());
    expect(clipped.recordedMicros, BigInt.from(62000000));
    final boundedReport = await reader.watchReportHistory(bounded).first;
    expect(boundedReport, hasLength(2));
    final day = DateTime(
      start.toLocal().year,
      start.toLocal().month,
      start.toLocal().day,
    );
    final boundedTotals = await reader
        .watchTimeReport(bounded, days: [day])
        .first;
    expect(boundedTotals.coverage.recordedMicros, clipped.recordedMicros);
    expect(boundedTotals.daily[day], clipped.recordedMicros);
    debugPrint(
      '8.2 CAPACITY: pageMicros=$pageMicros '
      'reportReadMicros=$reportReadMicros pageRows=25 pageAuditRows=100 '
      'reportRows=$total reportAuditRows=${total * 2}',
    );
    debugPrint(
      '7.17-A CAPACITY: segments=$total scoped=$selected '
      'scopedAuditRows=${selected * 4} globalAuditRows=${total * 4} '
      'scopedMicros=$scopedMicros globalMicros=$globalMicros '
      'reportMicros=$projectionMicros',
    );
  });

  // The aggregate and page must move together after a correction changes
  // eligibility and ordering. The old audit remains after the interval moves.
  test(
    'paged history and reports react to a committed correction out of range',
    () async {
      right(
        await time.recordManual(
          sessionId: 'move-out',
          target: task,
          from: start,
          until: start.add(const Duration(minutes: 5)),
        ),
      );
      final TimeHistoryScope scope = (
        target: task,
        standalone: false,
        occurrenceId: null,
        window: TimeAccountingWindow(
          start: start,
          end: start.add(const Duration(hours: 1)),
        ),
        now: clock,
      );
      final history = StreamIterator(time.watchHistoryPage(scope, 0));
      final reports = StreamIterator(time.watchTimeReport(scope));
      try {
        expect(await history.moveNext(), isTrue);
        expect(await reports.moveNext(), isTrue);
        final entry = history.current.entries.single;
        expect(history.current.recordedMicros, BigInt.from(300000000));
        expect(
          reports.current.coverage.recordedMicros,
          history.current.recordedMicros,
        );
        expect(reports.current.groups.single.target, task);
        final nextHistory = history.moveNext();
        final nextReports = reports.moveNext();
        right(
          await time.correct(
            segmentId: entry.original.id,
            from: start.subtract(const Duration(minutes: 20)),
            until: start.subtract(const Duration(minutes: 10)),
            reason: 'Correct historical time',
            expectedRevision: 0,
          ),
        );
        expect(await nextHistory, isTrue);
        expect(await nextReports, isTrue);
        expect(history.current.entries, isEmpty);
        expect(history.current.recordedMicros, BigInt.zero);
        expect(reports.current.closedCount, 0);
        expect(reports.current.groups, isEmpty);
        final all = await time
            .watchHistoryPage(const HistoryFilter().scope(clock), 0)
            .first;
        expect(all.entries.single.original, entry.original);
        expect(
          all.entries.single.corrections.single.reason,
          'Correct historical time',
        );
      } finally {
        await history.cancel();
        await reports.cancel();
      }
    },
  );

  // A queued standalone write used to capture whichever owner was selected
  // when SQLite finally admitted it. Exercise read, insert and correction
  // gates using one real database and a deterministic pre-transaction delay.
  test(
    '7.17-A queued history operations reject a different selected owner',
    () async {
      right(
        await time.recordManual(
          sessionId: 'original',
          from: start,
          until: clock,
        ),
      );
      final original = (await time.watchHistory().first).single;
      final oldOwner = identity.userId;
      final readGate = _HistoryAdmissionGate(db);
      final manualGate = _HistoryAdmissionGate(db);
      final correctionGate = _HistoryAdmissionGate(db);
      final gates = [readGate, manualGate, correctionGate];
      final reader = DriftTimeTrackingRepository(
        WorkRecordAccess(readGate, identity),
      );
      final writer = DriftTimeTrackingRepository(
        WorkRecordAccess(manualGate, identity),
      );
      final editor = DriftTimeTrackingRepository(
        WorkRecordAccess(correctionGate, identity),
      );
      final read = expectLater(reader.watchHistory().first, throwsStateError);
      final manual = writer.recordManual(
        sessionId: 'queued',
        from: start,
        until: clock,
      );
      final correction = editor.correct(
        segmentId: original.original.id,
        from: start,
        until: start.add(const Duration(minutes: 5)),
        reason: 'Queued',
        expectedRevision: 0,
      );
      try {
        await Future.wait(gates.map((gate) => gate.entered.future))
            .timeout(const Duration(seconds: 5));
        await identity.setCurrentUser(null);
        await identity.setCurrentUser(
          UserEntity.createLocal(displayName: 'Other'),
        );
        expect(identity.userId, isNot(oldOwner));
      } finally {
        for (final gate in gates) {
          gate.release.complete();
        }
      }
      await read;
      expect((await manual).isLeft(), isTrue);
      expect((await correction).isLeft(), isTrue);
      expect(await time.watchHistory().first, isEmpty);
      final sessions = await db
          .customSelect('SELECT id,owner_id FROM time_sessions')
          .get();
      expect(sessions.single.read<String>('id'), 'original');
      expect(sessions.single.read<String>('owner_id'), oldOwner);
      expect(
        await db.customSelect('SELECT * FROM time_corrections').get(),
        isEmpty,
      );
    },
  );

  test('invalid intervals, associations and fractional-millisecond zero intervals are rejected', () async {
    for (final end in [
      start,
      start.subtract(const Duration(seconds: 1)),
      start.add(const Duration(microseconds: 1)),
    ]) {
      expect(
        (await time.recordManual(
          sessionId: 'bad',
          from: start,
          until: end,
        )).isLeft(),
        isTrue,
      );
    }
    expect(
      (await time.recordManual(
        sessionId: 'bad',
        occurrenceId: 'missing',
        from: start,
        until: start.add(const Duration(minutes: 1)),
      )).isLeft(),
      isTrue,
    );
    expect(
      (await time.recordManual(
        sessionId: 'bad',
        target: WorkTarget.task('missing'),
        from: start,
        until: start.add(const Duration(minutes: 1)),
      )).isLeft(),
      isTrue,
    );
    expect(await time.watchHistory().first, isEmpty);
    expect(await db.select(db.timeSessions).get(), isEmpty);
  });

  test('overlaps are allowed across standalone and task records while timer uniqueness is preserved', () async {
    right(
      await time.recordManual(
        sessionId: 'base',
        target: task,
        from: start,
        until: start.add(const Duration(hours: 1)),
      ),
    );
    final base = (await time.watchHistory().first).single;
    final overlap = right(
      await time.recordManual(
        sessionId: 'overlap',
        from: start.add(const Duration(minutes: 10)),
        until: start.add(const Duration(minutes: 20)),
      ),
    );
    expect(overlap.overlappingSegmentIds, [base.original.id]);
    final adjacent = right(
      await time.recordManual(
        sessionId: 'adjacent',
        target: child,
        from: start.add(const Duration(hours: 1)),
        until: start.add(const Duration(hours: 2)),
      ),
    );
    expect(adjacent.overlappingSegmentIds, isEmpty);
    right(await time.start(sessionId: 'running', target: task));
    final running = (await time.watchHistory(target: task).first).singleWhere(
      (e) => e.state == TimerSessionState.running,
    );
    expect(
      (await time.correct(
        segmentId: running.original.id,
        from: start,
        until: clock,
        reason: 'Blocked',
      )).isLeft(),
      isTrue,
    );
    right(
      await time.recordManual(
        sessionId: 'during-timer',
        from: clock.subtract(const Duration(minutes: 1)),
        until: clock.add(const Duration(minutes: 1)),
      ),
    );
    expect((await time.watchActive().first)!.id, 'running');
    expect(
      (await time.start(sessionId: 'second', target: child)).isLeft(),
      isTrue,
    );
  });

  test('corrections retain originals and all revisions and update duration goal progress', () async {
    final goal = right(
      await goals.create(
        id: 'goal',
        target: task,
        scope: TaskGoalScope.cumulative,
        value: DurationGoalTarget(const Duration(minutes: 30)),
      ),
    );
    right(
      await time.recordManual(
        sessionId: 'manual',
        target: task,
        from: start,
        until: start.add(const Duration(hours: 1)),
      ),
    );
    final original = (await time.watchHistory(target: task).first).single;
    final changed = goals
        .watchProgress(goal)
        .firstWhere(
          (p) =>
              p is DurationProgress && p.value == const Duration(minutes: 20),
        );
    right(
      await time.correct(
        segmentId: original.original.id,
        from: start,
        until: start.add(const Duration(minutes: 20)),
        reason: 'Correct end',
        expectedRevision: 0,
      ),
    );
    await changed;
    right(
      await time.correct(
        segmentId: original.original.id,
        from: start,
        until: start.add(const Duration(minutes: 40)),
        reason: 'Second review',
        expectedRevision: 1,
      ),
    );
    final revised = (await time.watchHistory(target: task).first).single;
    expect(revised.original, original.original);
    expect(revised.corrections.map((c) => c.reason), [
      'Correct end',
      'Second review',
    ]);
    expect(revised.duration, const Duration(minutes: 40));
    expect(
      (await time.correct(
        segmentId: original.original.id,
        from: start,
        until: clock,
        reason: 'Stale',
        expectedRevision: 0,
      )).isLeft(),
      isTrue,
    );
    expect(
      (await time.correct(
        segmentId: original.original.id,
        from: start,
        until: clock,
        reason: ' ',
      )).isLeft(),
      isTrue,
    );
    expect(
      (await db
              .customSelect("SELECT status_code FROM tasks WHERE id='task'")
              .getSingle())
          .read<String>('status_code'),
      'pending',
    );
    expect(
      (await time.watchHistory(target: task).first).single.corrections.length,
      2,
    );
  });

  test(
    'cross-owner history, overlap information and corrections stay isolated',
    () async {
      await db.customStatement(
        "INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES ('other','Other',0)",
      );
      await db.customStatement(
        "INSERT INTO time_sessions VALUES ('foreign','other',NULL,NULL,NULL,'stopped','manual',0)",
      );
      await db.customStatement(
        "INSERT INTO time_segments VALUES ('foreign-segment','other','foreign',?,?)",
        [start.millisecondsSinceEpoch, clock.millisecondsSinceEpoch],
      );
      final result = right(
        await time.recordManual(sessionId: 'local', from: start, until: clock),
      );
      expect(result.overlappingSegmentIds, isEmpty);
      expect(
        (await time.watchHistory().first).single.original.sessionId,
        'local',
      );
      expect(
        (await time.correct(
          segmentId: 'foreign-segment',
          from: start,
          until: clock,
          reason: 'Foreign edit',
        )).isLeft(),
        isTrue,
      );
    },
  );

  test('failed manual writes and corrections roll back without reactive phantom history', () async {
    final emissions = <List<TimeHistoryEntry>>[];
    final subscription = time.watchHistory().listen(emissions.add);
    addTearDown(subscription.cancel);
    await time.watchHistory().first;
    await db.customStatement(
      "CREATE TEMP TRIGGER fail_segment BEFORE INSERT ON time_segments BEGIN SELECT RAISE(ABORT,'Injected failure'); END",
    );
    expect(
      (await time.recordManual(
        sessionId: 'rolled-back',
        from: start,
        until: clock,
      )).isLeft(),
      isTrue,
    );
    expect(await db.select(db.timeSessions).get(), isEmpty);
    await db.customStatement('DROP TRIGGER fail_segment');
    right(
      await time.recordManual(sessionId: 'saved', from: start, until: clock),
    );
    final saved = (await time.watchHistory().first).single;
    await db.customStatement(
      "CREATE TEMP TRIGGER fail_correction BEFORE INSERT ON time_corrections BEGIN SELECT RAISE(ABORT,'Injected failure'); END",
    );
    expect(
      (await time.correct(
        segmentId: saved.original.id,
        from: start,
        until: start.add(const Duration(minutes: 1)),
        reason: 'Failed',
      )).isLeft(),
      isTrue,
    );
    final unchanged = (await time.watchHistory().first).single;
    expect(unchanged.corrections, isEmpty);
    expect(unchanged.original, saved.original);
    expect(
      emissions
          .expand((rows) => rows)
          .any((e) => e.original.sessionId == 'rolled-back'),
      isFalse,
    );
  });

  test('history Cubit preserves save errors and prevents duplicate in-flight entries', () async {
    final cubit = TimeHistoryCubit(repository: time);
    addTearDown(cubit.close);
    await cubit.stream.firstWhere((s) => !s.loading);
    expect(await cubit.save(from: start, until: start), isFalse);
    expect(cubit.state.error, isNotNull);
    final saving = cubit.save(from: start, until: clock);
    expect(await cubit.save(from: start, until: clock), isFalse);
    expect(await saving, isTrue);
    if (cubit.state.entries.isEmpty) {
      await cubit.stream.firstWhere((s) => s.entries.isNotEmpty);
    }
    expect(cubit.state.entries.length, 1);
    expect(cubit.state.error, isNull);
  });

  test(
    'standalone history and correction chain survive native database reopening',
    () async {
      await identity.dispose();
      await db.close();
      final folder = await Directory.systemTemp.createTemp(
        'zamaan-history-reopen-',
      );
      final file = File('${folder.path}/history.sqlite');
      try {
        await connect(ZamaanDatabase(openNativeDatabase(file)));
        right(
          await time.recordManual(
            sessionId: 'standalone',
            from: start,
            until: clock,
          ),
        );
        final original = (await time.watchHistory().first).single;
        right(
          await time.correct(
            segmentId: original.original.id,
            from: start,
            until: start.add(const Duration(minutes: 15)),
            reason: 'Saved review',
          ),
        );
        await identity.dispose();
        await db.close();
        await connect(ZamaanDatabase(openNativeDatabase(file)), seed: false);
        final recovered = (await time.watchHistory().first).single;
        expect(recovered.target, isNull);
        expect(recovered.original, original.original);
        expect(recovered.corrections.single.reason, 'Saved review');
        expect(recovered.duration, const Duration(minutes: 15));
      } finally {
        await identity.dispose();
        await db.close();
        await folder.delete(recursive: true);
        // The suite teardown owns an open replacement connection.
        await connect(ZamaanDatabase(NativeDatabase.memory()));
      }
    },
  );
}
