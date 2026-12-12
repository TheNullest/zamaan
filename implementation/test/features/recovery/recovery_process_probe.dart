import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:zamaan/core/data/database/installation_lock.dart';
import 'package:zamaan/core/data/database/native_sqlite_executor.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';
import 'package:zamaan/features/recovery/recovery_engine.dart';
import 'package:zamaan/features/recovery/recovery_files_windows.dart';
import 'package:zamaan/features/reminders/application/reminder_contracts.dart';

import 'recovery_fixture.dart';
import 'recovery_golden.dart';

/// Native child process used only with an explicitly supplied synthetic root.
/// Reports its VM PID so the parent terminates the real transaction owner.
Future<void> main(List<String> args) async {
  final mode = args[0];
  final directory = Directory(args[1]);
  final InstallationLock lock;
  try {
    lock = await InstallationLock.acquire(directory);
  } on FileSystemException {
    stdout.writeln('busy');
    return;
  }
  final workspace = _ProcessWorkspace(File('${directory.path}/store.sqlite'));
  final gateway = _ProcessGateway(args.length > 2 && args[2] == 'duringCancel');
  try {
    await workspace.open();
    final sql = workspace.storage;
    switch (mode) {
      case 'hold':
        await _park();
      case 'inspect':
        final owner = await sql
            .select('SELECT profile_id FROM local_profile_selection')
            .getSingle();
        final effects = await sql
            .select(
              'SELECT id,fingerprint,acknowledged FROM device_reminder_requests',
            )
            .get();
        stdout.writeln(
          jsonEncode({
            'owner': owner.data.values.single,
            'effects': effects.map((row) => row.data).toList(),
            'tasks':
                (await sql.select('SELECT id FROM tasks ORDER BY id').get())
                    .map((r) => r.data.values.single)
                    .toList(),
            'journalMode': (await sql.select('PRAGMA journal_mode').getSingle())
                .data
                .values
                .single,
            'synchronous': (await sql.select('PRAGMA synchronous').getSingle())
                .data
                .values
                .single,
          }),
        );
      case 'seed':
        await seedRecoveryOwner(sql, 'original');
        await sql.write(
          "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) "
          "VALUES('existing','original','Existing',0,0,'low','pending',0)",
          [],
          {'tasks'},
        );
        await sql.write(
          "INSERT INTO device_reminder_requests VALUES(19,'original','prior','key','old-effect',1)",
          [],
          {'device_reminder_requests'},
        );
        stdout.writeln('seeded');
      case 'replace':
        final checkpoint = args[2];
        final engine = RecoveryEngine(
          workspace: workspace,
          gateway: gateway,
          clock: () => recoveryTestClock,
          checkpoint: (stage) async {
            if (stage.name == checkpoint) await _park();
          },
        );
        final candidate = await engine.prepare(
          RecoveryTestFile(base64Decode(recoveryGoldenBase64)),
          recoveryTestPassword,
          RecoveryCancellation(),
        );
        if (candidate.value == null) throw StateError(candidate.status.name);
        final review = await engine.review(candidate.value!);
        if (review.value == null) throw StateError(review.status.name);
        final result = await engine.restore(
          review.value!,
          RecoveryCancellation(),
        );
        stdout.writeln(result.status.name);
      case 'benchmark':
        await _benchmark(workspace, gateway, directory, int.parse(args[2]));
      default:
        throw ArgumentError('Unknown test action.');
    }
  } finally {
    await workspace.close();
    await lock.close();
  }
}

/// Signals the parent after durable progress, then waits for hard termination.
Future<void> _park() async {
  stdout.writeln('checkpoint:$pid');
  await stdout.flush();
  await Completer<void>().future;
}

/// Measures provisional Windows capacity using the production SQLite executor
/// and encrypted output adapter. Event-loop latency is a responsiveness proxy.
Future<void> _benchmark(
  _ProcessWorkspace workspace,
  ReminderGateway gateway,
  Directory directory,
  int rows,
) async {
  final sql = workspace.storage;
  await seedRecoveryOwner(sql, 'benchmark');
  await sql.write(
    '''
    WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM n WHERE i<?)
    INSERT INTO tasks(id,owner_id,title,description,color_code,icon_code,priority_code,status_code,created_at_ms)
    SELECT printf('task-%06d',i),'benchmark','Synthetic task',printf('%064d',i),0,1,'low','pending',i
    FROM n
  ''',
    [rows - 1],
    {'tasks'},
  );

  final timing = <String, int>{};
  var lastSample = Duration.zero;
  var maxLoopGap = Duration.zero;
  final elapsed = Stopwatch()..start();
  final heartbeat = Timer.periodic(const Duration(milliseconds: 10), (_) {
    final now = elapsed.elapsed;
    final gap = now - lastSample;
    if (gap > maxLoopGap) maxLoopGap = gap;
    lastSample = now;
  });
  final acquired = Completer<void>();
  final archive = File('${directory.path}/benchmark.zamaan');
  final engine = RecoveryEngine(
    workspace: workspace,
    gateway: gateway,
    clock: () => recoveryTestClock,
    checkpoint: (stage) async {
      timing[stage.name] = elapsed.elapsedMilliseconds;
      if (stage == RecoveryCheckpoint.snapshotAcquired) acquired.complete();
    },
  );
  try {
    final kdf = Stopwatch()..start();
    await Isolate.run(() async {
      final key =
          await const DartArgon2id(
            parallelism: 4,
            memory: 65536,
            iterations: 3,
            hashLength: 32,
            maxIsolates: 1,
          ).deriveKey(
            secretKey: SecretKey(utf8.encode(recoveryTestPassword)),
            nonce: List.generate(16, (i) => i),
          );
      key.destroy();
    });
    kdf.stop();
    final export = engine.export(
      WindowsRecoveryOutput(archive),
      recoveryTestPassword,
      RecoveryCancellation(),
    );
    await acquired.future.timeout(const Duration(seconds: 15));
    final wait = Stopwatch()..start();
    // This write is scheduled outside the snapshot zone. Its row is absent
    // from the snapshot only if SQLite pinned a single consistent view.
    await sql.write(
      "UPDATE local_profiles SET display_name='Competing write' WHERE id='benchmark'",
      [],
      {'local_profiles'},
    );
    wait.stop();
    final exported = await export;
    if (exported.status != RecoveryStatus.exported) {
      throw StateError(exported.status.name);
    }
    final exportValidation =
        timing['candidateValidated']! - timing['beforeValidation']!;
    final candidate = await engine.prepare(
      WindowsRecoveryInput(archive),
      recoveryTestPassword,
      RecoveryCancellation(),
    );
    if (candidate.value == null) throw StateError(candidate.status.name);
    if (candidate.value!.recordCount != rows ||
        candidate.value!.profiles.single.displayName == 'Competing write') {
      throw StateError('Inconsistent snapshot.');
    }
    final importValidation =
        timing['candidateValidated']! - timing['beforeValidation']!;
    final review = await engine.review(candidate.value!);
    if (review.value == null) throw StateError(review.status.name);
    final replacement = Stopwatch()..start();
    final restored = await engine.restore(
      review.value!,
      RecoveryCancellation(),
    );
    replacement.stop();
    if (restored.status != RecoveryStatus.restored) {
      throw StateError(restored.status.name);
    }
    stdout.writeln(
      jsonEncode({
        'rows': rows,
        'archiveBytes': await archive.length(),
        'kdfMs': kdf.elapsedMilliseconds,
        'writerDelayMs': wait.elapsedMilliseconds,
        'snapshotMs': timing['snapshotCaptured']! - timing['snapshotAcquired']!,
        'exportValidationMs': exportValidation,
        'importValidationMs': importValidation,
        'replacementMs': replacement.elapsedMilliseconds,
        'transactionBodyMs':
            timing['beforeCommit']! - timing['replacementStarted']!,
        'maxEventLoopGapMs': maxLoopGap.inMilliseconds,
        'peakRssBytes': ProcessInfo.maxRss,
        'sqliteVersion':
            (await sql.select('SELECT sqlite_version()').getSingle())
                .data
                .values
                .single,
      }),
    );
  } finally {
    heartbeat.cancel();
  }
}

/// Workspace stub for native process probes. The real store, lock, encryption,
/// replacement transaction, file boundaries and journal are exercised.
final class _ProcessWorkspace
    implements RecoveryWorkspace, RecoveryMaintenance {
  /// Owns the sole disposable store path.
  _ProcessWorkspace(this.file);

  /// Bound native database path, never read from an archive.
  final File file;

  /// SQLite connection to the disposable test file.
  late ZamaanDatabase database;

  /// Registration token used for the confirmed workspace.
  Object generation = Object();

  /// Opens the same SQLite executor used by the normal production opener.
  Future<void> open() async {
    database = ZamaanDatabase(await openCheckedNativeDatabase(file));
    await database.initialize();
  }

  /// Closes the connection before its process ownership is released.
  Future<void> close() => database.close();

  /// Parent probe established the app's physical file ownership.
  @override
  bool get recoverySupported => true;

  /// Current independent confirmation token.
  @override
  Object get lifetime => generation;

  /// Sole connection under the test process lock.
  @override
  SqlStore get storage => SqlStore(database);

  /// Binds the privileged lease to the exact synthetic installation.
  @override
  Future<RecoveryMaintenance?> acquire(Object expectedLifetime) async =>
      identical(expectedLifetime, lifetime) ? this : null;

  /// The CLI probe has no routed workflows.
  @override
  Future<void> revoke() async {}

  /// Reopens only the process-owned SQLite file.
  @override
  Future<void> reopen() async {
    await close();
    await open();
  }

  /// Issues a fresh lifetime once the original or restored store is known.
  @override
  Future<void> release() async {
    generation = Object();
  }

  /// Fake platform acknowledgement is enough for the native storage probe.
  @override
  Future<bool> reconcileReminders() async => true;
}

/// Child process reminder gateway with an interruptible cancellation reply.
final class _ProcessGateway implements ReminderGateway {
  /// Optionally pauses after journaled cancellation begins.
  _ProcessGateway(this.parkCancellation);

  /// Selects the mid-native-call restart scenario.
  final bool parkCancellation;

  /// Test platform availability, independent of Windows delivery capability.
  @override
  Future<ReminderCapability> capability() async => ReminderCapability.exact;

  /// This process uses a journal-backed request, without native cache entries.
  @override
  Future<Map<int, String>> pending() async => const {};

  /// Holds the native cancellation response when the parent requested interruption.
  @override
  Future<void> cancel(int id) async {
    if (parkCancellation) await _park();
  }

  /// This probe does not install any native requests.
  @override
  Future<void> schedule(
    int id,
    DateTime instant,
    ReminderPrecision precision,
    String fingerprint,
  ) async => throw StateError('Unexpected schedule.');

  /// Recovery never prompts for notification permissions.
  @override
  Future<void> requestNotifications() async =>
      throw StateError('Unexpected prompt.');

  /// Recovery never prompts for exact alarm permissions.
  @override
  Future<void> requestExactAlarms() async =>
      throw StateError('Unexpected prompt.');
}
