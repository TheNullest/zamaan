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
import 'package:zamaan/main.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

import '../test/features/recovery/recovery_fixture.dart';

/// Measures normal recovery screens on the Windows Flutter runner using
/// temporary SQLite and real create-only/readback adapters. Paths are injected
/// deterministically here. Common Item Dialogs are covered by native UI smoke.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Windows app verified backup, same-ID replacement and restart', (
    tester,
  ) async {
    final root = await Directory.systemTemp.createTemp(
      'zamaan-recovery-windows-',
    );
    final file = File('${root.path}/zamaan.sqlite');
    final archive = File('${root.path}/synthetic.zamaan');
    final safety = File('${root.path}/destination-safety.zamaan');
    final metrics = _AppMetrics();
    try {
      await tester.pumpWidget(_app(root, file, archive));
      await _until(tester, () => workspaceGraph.value != null);
      final store = sl<SqlStore>();
      await store.transaction(() async {
        await seedRecoveryOwner(store, 'owner');
        await seedRecoveryOwner(store, 'other', select: false);
        await store.database.customStatement('''
          WITH RECURSIVE n(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM n WHERE i<500)
          INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms)
          SELECT 'task-'||i,'owner','Synthetic task '||i,1,1,'low','pending',0 FROM n
        ''');
      });
      await _shutdown(tester);
      await tester.pumpWidget(_app(root, file, archive));
      await _until(
        tester,
        () => find.byTooltip('Settings').evaluate().isNotEmpty,
      );
      await tester.tap(find.byTooltip('Settings'));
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
        () => find.byTooltip('Settings').evaluate().isNotEmpty,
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
      debugPrint(
        'RECOVERY_APP_METRICS ${jsonEncode(metrics.report(await archive.length()))}',
      );
    } finally {
      metrics.dispose();
      await _shutdown(tester);
      await root.delete(recursive: true);
    }
  }, skip: !Platform.isWindows);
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

/// Uses real time for isolate/physical database work and keeps rendering live.
Future<void> _until(WidgetTester tester, bool Function() condition) async {
  final time = Stopwatch()..start();
  while (!condition()) {
    if (time.elapsed > const Duration(seconds: 30)) {
      fail('Native recovery did not reach the expected visible state.');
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
  await _until(tester, () => target.evaluate().isNotEmpty);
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

  /// Registers physical frame and process sampling.
  void start() {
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

  /// Records numeric measurements only, with no names, records or paths.
  Map<String, int> report(int bytes) => {
    ..._timings,
    'fileBytes': bytes,
    'sampledPeakRssBytes': _peak,
    'frameSamples': _frames.length,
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

  /// Stops callbacks before leaving the owning integration test.
  void dispose() {
    _timer?.cancel();
    SchedulerBinding.instance.removeTimingsCallback(_takeFrames);
  }
}
