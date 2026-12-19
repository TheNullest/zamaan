import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/data/database/installation_lock.dart';
import 'package:zamaan/core/data/database/open_database_native.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/di/init_dependencies.dart';
import 'package:zamaan/features/recovery/recovery_access.dart';
import 'package:zamaan/features/recovery/recovery_files_windows.dart';
import 'package:zamaan/features/recovery/recovery_text.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/work_insights_repository.dart';
import 'package:zamaan/main.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

import '../test/features/recovery/recovery_fixture.dart';

/// Measures normal recovery screens on the Windows Flutter runner using
/// temporary SQLite and real create-only/readback adapters. The restored
/// archive retains dated effort and lifetime revision history. Paths are injected
/// deterministically here. Common Item Dialogs are covered by native UI smoke.
/// Set `ZAMAAN_RECOVERY_HISTORY_SESSIONS` to add synthetic time history.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const historySessions = int.fromEnvironment(
    'ZAMAAN_RECOVERY_HISTORY_SESSIONS',
  );
  testWidgets('Windows app verified backup, same-ID replacement and restart', (
    tester,
  ) async {
    // Profile builds require the registered client's real ID for enterText.
    // Keep synthetic password entry independent of the host keyboard and IME.
    tester.testTextInput.register();
    addTearDown(tester.testTextInput.unregister);
    final root = await Directory.systemTemp.createTemp(
      'zamaan-recovery-windows-',
    );
    final file = File('${root.path}/zamaan.sqlite');
    final archive = File('${root.path}/synthetic.zamaan');
    final safety = File('${root.path}/destination-safety.zamaan');
    final metrics = _AppMetrics();
    final work = WorkTarget.task('task-1');
    final date = CivilDate(2030, 1, 2).dayNumber(ScheduleCalendar.gregorian);
    final settings = _settingsAction().hitTestable();
    try {
      await tester.pumpWidget(_app(root, file, archive));
      await _until(
        tester,
        () => workspaceGraph.value != null,
        scene: 'initial storage',
      );
      final store = sl<SqlStore>();
      await store.transaction(() async {
        await seedRecoveryOwner(store, 'owner');
        await seedRecoveryOwner(store, 'other', select: false);
        await store.database.customStatement('''
          WITH RECURSIVE n(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM n WHERE i<500)
          INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms)
          SELECT 'task-'||i,'owner','Synthetic task '||i,1,1,'low','pending',0 FROM n
        ''');
        if (historySessions > 0) {
          await _seedTimeHistory(store, historySessions);
        }
      });
      await _shutdown(tester);
      await tester.pumpWidget(_app(root, file, archive));
      await _until(
        tester,
        () => settings.evaluate().isNotEmpty,
        scene: 'workspace Settings action',
      );
      // Write the v6 archive payload through the normal effort repository.
      final effort = sl<WorkInsightsRepository>();
      expect(
        (await effort.setEstimate(
          work,
          owner: 'owner',
          expected: null,
          minutes: 25,
          current: () => true,
        )).isRight(),
        isTrue,
      );
      expect(
        (await effort.setEstimate(
          work,
          owner: 'owner',
          expected: 25,
          minutes: 40,
          current: () => true,
        )).isRight(),
        isTrue,
      );
      expect(
        (await effort.setEstimate(
          work,
          owner: 'owner',
          expected: null,
          minutes: 32,
          civilDay: date,
          current: () => true,
        )).isRight(),
        isTrue,
      );
      await tester.tap(settings);
      await _tap(tester, RecoveryText.title, kind: OutlinedButton);
      await _tap(tester, RecoveryText.export, kind: FilledButton);
      final fields = find.byType(TextField);
      await tester.enterText(fields.first, recoveryTestPassword);
      await tester.enterText(fields.last, recoveryTestPassword);

      metrics.start();
      await _tap(
        tester,
        RecoveryText.continueAction,
        kind: FilledButton,
        beforePress: metrics.resume,
      );
      await _until(
        tester,
        () => find.text(RecoveryText.exported.english).evaluate().isNotEmpty,
      );
      metrics.mark('exportMs');
      expect(await archive.length(), greaterThan(0));
      await _tap(tester, RecoveryText.options, kind: TextButton);
      await sl<SqlStore>().write(
        'UPDATE local_profiles SET display_name = ? WHERE id = ?',
        ['Edited destination', 'owner'],
        {'local_profiles'},
      );
      // Alter the destination's budget before review. Reopening must read
      // the archive's revision chain and date allocation from the new graph.
      expect(
        (await effort.setEstimate(
          work,
          owner: 'owner',
          expected: 40,
          minutes: 77,
          current: () => true,
        )).isRight(),
        isTrue,
      );
      await _tap(tester, RecoveryText.restore, kind: FilledButton);
      await tester.enterText(find.byType(TextField), recoveryTestPassword);
      await _tap(
        tester,
        RecoveryText.chooseFile,
        kind: FilledButton,
        beforePress: metrics.resume,
      );
      await _until(
        tester,
        () => find.text(RecoveryText.checked.english).evaluate().isNotEmpty,
      );
      metrics.mark('prepareReviewMs');
      await _tap(tester, RecoveryText.export, kind: OutlinedButton);
      await tester.enterText(
        fields.first,
        'separate synthetic safety password',
      );
      await tester.enterText(fields.last, 'separate synthetic safety password');
      await _tap(
        tester,
        RecoveryText.continueAction,
        kind: FilledButton,
        beforePress: metrics.resume,
      );
      await _until(
        tester,
        () => find.text(RecoveryText.exported.english).evaluate().isNotEmpty,
      );
      metrics.mark('safetyExportAndReviewMs');
      expect(await safety.length(), greaterThan(0));
      await _tap(tester, RecoveryText.continueAction, kind: FilledButton);
      expect(sl<CurrentUserProvider>().userId, 'owner');
      final old = workspaceGraph.value;
      await _tap(
        tester,
        RecoveryText.replace,
        kind: FilledButton,
        beforePress: metrics.resume,
      );
      await _until(
        tester,
        () => find
            .text(RecoveryText.restoredPending.english)
            .evaluate()
            .isNotEmpty,
      );
      metrics.mark('replaceReloadMs');
      expect(find.text(RecoveryText.windowsReminders.english), findsOneWidget);
      expect(workspaceGraph.value, isNot(same(old)));
      expect(
        sl<CurrentUserProvider>().currentUser!.displayName,
        'Profile owner',
      );
      await _tap(tester, RecoveryText.openWorkspace, kind: FilledButton);
      await _shutdown(tester);
      await tester.pumpWidget(_app(root, file, archive));
      await _until(
        tester,
        () => settings.evaluate().isNotEmpty,
        scene: 'workspace Settings action',
      );
      expect(sl<CurrentUserProvider>().userId, 'owner');
      expect(
        sl<CurrentUserProvider>().currentUser!.displayName,
        'Profile owner',
      );
      final tasks = await sl<SqlStore>()
          .select('SELECT count(*) AS total FROM tasks')
          .getSingle();
      final profiles = await sl<SqlStore>()
          .select('SELECT count(*) AS total FROM local_profiles')
          .getSingle();
      expect(tasks.read<int>('total'), 500);
      expect(profiles.read<int>('total'), 2);
      final restoredEffort = sl<WorkInsightsRepository>();
      final revisions = await restoredEffort.estimateHistory(work, 'owner');
      expect(revisions.map((row) => row.minutes), [40, 25]);
      expect(revisions.map((row) => row.previousMinutes), [25, null]);
      expect(
        (await restoredEffort.watchEffort(work, 'owner').first).minutes,
        40,
      );
      expect(
        await restoredEffort.watchPeriodPlan(work, 'owner', date, date).first,
        (minutes: 32, allocatedDays: 1),
      );
      final retainedHistory = await sl<SqlStore>().select('''
            SELECT COUNT(*) AS total
            FROM time_sessions AS s
            JOIN time_segments AS g ON g.session_id = s.id
            JOIN time_corrections AS c ON c.segment_id = g.id
            WHERE s.task_id = 'task-1' AND c.revision = 1
          ''').getSingle();
      expect(retainedHistory.read<int>('total'), historySessions);
      debugPrint(
        'RECOVERY_APP_METRICS ${jsonEncode(metrics.report(await archive.length(), historySessions))}',
      );
    } finally {
      metrics.dispose();
      await _shutdown(tester);
      await root.delete(recursive: true);
    }
  }, skip: !Platform.isWindows);
}

/// Adds [count] stopped manual sessions, each with a closed segment and a
/// correction. The caller owns the temporary installation and seed transaction.
Future<void> _seedTimeHistory(SqlStore store, int count) async {
  const sequence = '''
    WITH RECURSIVE n(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM n WHERE i<?)
  ''';
  await store.database.customStatement(
    '''
    $sequence
    INSERT INTO time_sessions
    SELECT 'session-'||i,'owner','task-1',NULL,NULL,'stopped','manual',i*60000
    FROM n
  ''',
    [count],
  );
  await store.database.customStatement(
    '''
    $sequence
    INSERT INTO time_segments
    SELECT 'segment-'||i,'owner','session-'||i,i*60000,i*60000+1000 FROM n
  ''',
    [count],
  );
  await store.database.customStatement(
    '''
    $sequence
    INSERT INTO time_corrections
    SELECT 'segment-'||i,1,i*60000,i*60000+2000,'Synthetic edit',i*60000+3000 FROM n
  ''',
    [count],
  );
}

/// Injects one disposable native installation and its scoped file choices.
ZamaanStartup _app(Directory root, File file, File archive) => ZamaanStartup(
  initialize: () => init(
    installationOpener: () async {
      final lock = await InstallationLock.acquire(root);
      return (
        open: () => openCheckedNativeDatabase(file),
        reopen: () => openCheckedNativeDatabase(file, existing: true),
        release: lock.close,
        exclusive: true,
      );
    },
    preferenceStorage: RecoveryEvaluationPreferences(),
    clock: () => recoveryTestClock,
  ),
  access: RecoveryAccess.evaluation,
  recoveryEngine: () => installationRecovery,
  recoveryFiles: (
    input: () => WindowsRecoveryInput(archive),
    output: () => WindowsRecoveryOutput(
      archive.existsSync()
          ? File('${root.path}/destination-safety.zamaan')
          : archive,
    ),
  ),
  locale: const Locale('en'),
);

/// Finds the one Settings action owned by the active responsive layout.
Finder _settingsAction() => find.byWidgetPredicate(
  (widget) =>
      widget.key == const ValueKey('home-settings') ||
      widget.key == const ValueKey('dashboard-settings'),
);

/// Uses real time for isolate/physical database work and keeps rendering live.
/// [scene] identifies the expected transition if a run stalls.
Future<void> _until(
  WidgetTester tester,
  bool Function() condition, {
  String scene = 'recovery result',
}) async {
  final time = Stopwatch()..start();
  while (!condition()) {
    if (time.elapsed > const Duration(seconds: 30)) {
      fail('Native recovery did not reach $scene.');
    }
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// Navigates through the intended real Material action, even below the fold.
/// [beforePress] starts a measurement after any test-driven scrolling.
Future<void> _tap(
  WidgetTester tester,
  RecoveryText copy, {
  required Type kind,
  VoidCallback? beforePress,
}) async {
  final target = find.widgetWithText(kind, copy.english);
  await _until(tester, () => target.evaluate().isNotEmpty, scene: copy.english);
  await tester.ensureVisible(target);
  await tester.pump(const Duration(milliseconds: 300));
  beforePress?.call();
  await tester.tap(target.hitTestable());
  await tester.pump();
}

/// Drops the old navigator and disposes the complete installation before reopen.
Future<void> _shutdown(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  if (workspaceGraph.value != null) await sl.reset();
}

/// Samples the real Flutter process for this workload. Frame maxima include
/// integration-test rendering/input work and do not establish release budgets.
final class _AppMetrics {
  /// Stops between stages so user navigation is excluded from operation timings.
  final _clock = Stopwatch();

  /// Rendering samples from the native Flutter engine.
  final _frames = <FrameTiming>[];

  /// Elapsed milliseconds from pre-tap to visible result for each stage.
  final _timings = <String, int>{};

  /// Periodic VM process working-set samples taken while this test runs.
  Timer? _timer;

  /// Largest sampled process RSS in bytes.
  int _peak = 0;

  /// Process working set just before the first measured recovery action.
  int _baseline = 0;

  /// Registers physical frame and process sampling.
  void start() {
    _baseline = ProcessInfo.currentRss;
    _peak = _baseline;
    SchedulerBinding.instance.addTimingsCallback(_takeFrames);
    _timer = Timer.periodic(const Duration(milliseconds: 20), (_) {
      final rss = ProcessInfo.currentRss;
      if (rss > _peak) _peak = rss;
    });
  }

  /// Starts the next stage before its affirmative action.
  void resume() {
    _clock.reset();
    _clock.start();
  }

  /// Records a stage only after its result was visible.
  void mark(String key) {
    _clock.stop();
    _timings[key] = _clock.elapsedMilliseconds;
  }

  /// Receives native Flutter frame timings for the measured scene.
  void _takeFrames(List<FrameTiming> frames) => _frames.addAll(frames);

  /// Reports process-wide working set and native frame metrics for [sessions]
  /// synthetic sessions and an encrypted output of [bytes] bytes.
  Map<String, int> report(int bytes, int sessions) => {
    ..._timings,
    'fileBytes': bytes,
    'historySessions': sessions,
    'baselineRssBytes': _baseline,
    'sampledPeakRssBytes': _peak,
    'frameSamples': _frames.length,
    'p95BuildUs': _p95(_frames.map((frame) => frame.buildDuration)),
    'p95RasterUs': _p95(_frames.map((frame) => frame.rasterDuration)),
    'maxBuildUs': _frames.fold(
      0,
      (max, frame) => max > frame.buildDuration.inMicroseconds
          ? max
          : frame.buildDuration.inMicroseconds,
    ),
    'maxRasterUs': _frames.fold(
      0,
      (max, frame) => max > frame.rasterDuration.inMicroseconds
          ? max
          : frame.rasterDuration.inMicroseconds,
    ),
  };

  /// Returns the nearest-rank 95th percentile in microseconds, or zero when
  /// the Flutter engine delivered no [samples].
  int _p95(Iterable<Duration> samples) {
    final sorted = samples.map((sample) => sample.inMicroseconds).toList()
      ..sort();
    if (sorted.isEmpty) return 0;
    return sorted[(sorted.length * 0.95).ceil() - 1];
  }

  /// Removes callbacks only if measurement started. An earlier failure
  /// remains visible and the fixture can still close its isolated database.
  void dispose() {
    final timer = _timer;
    if (timer == null) return;
    _timer = null;
    timer.cancel();
    SchedulerBinding.instance.removeTimingsCallback(_takeFrames);
  }
}
