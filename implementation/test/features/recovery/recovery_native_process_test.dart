@Tags(['recovery-native'])
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Exercises process ownership and termination using native Windows SQLite
/// against disposable directories. This suite is counted separately.
void main() {
  test(
    'a second Windows process fails closed before it opens SQLite',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'zamaan-recovery-lock-',
      );
      try {
        final owner = await _start(directory, 'hold');
        try {
          expect(await _run(directory, 'inspect'), 'busy');
        } finally {
          await owner.kill();
        }
        expect(await _run(directory, 'seed'), 'seeded');
      } finally {
        await directory.delete(recursive: true);
      }
    },
    skip: !Platform.isWindows,
  );

  for (final (checkpoint, committed, cancellationAcknowledged) in [
    ('beforeValidation', false, false),
    ('duringCancel', false, false),
    ('outgoingCleaned', false, true),
    ('deleted', false, true),
    ('sectionInserted', false, true),
    ('beforeCommit', false, true),
    ('afterCommit', true, true),
  ]) {
    test(
      'termination at $checkpoint exposes exactly one committed graph on reopen',
      () async {
        final directory = await Directory.systemTemp.createTemp(
          'zamaan-recovery-kill-',
        );
        try {
          expect(await _run(directory, 'seed'), 'seeded');
          final child = await _start(directory, 'replace', checkpoint);
          await child.kill();
          final evidence = jsonDecode(
            await _run(directory, 'inspect'),
          ) as Map<String, Object?>;
          expect(evidence['owner'], committed ? 'golden' : 'original');
          expect(evidence['tasks'], committed ? [] : ['existing']);
          expect(evidence['journalMode'], 'wal');
          expect(evidence['synchronous'], 2);
          expect(evidence['effects'], [
            {
              'id': 19,
              'fingerprint': cancellationAcknowledged ? null : 'old-effect',
              'acknowledged': checkpoint == 'beforeValidation' ? 1 : 0,
            },
          ]);
          if (checkpoint == 'duringCancel') {
            expect(await _run(directory, 'replace', 'none'), 'restored');
            final after = jsonDecode(
              await _run(directory, 'inspect'),
            ) as Map<String, Object?>;
            expect(after['effects'], [
              {'id': 19, 'fingerprint': null, 'acknowledged': 0},
            ]);
          }
        } finally {
          await directory.delete(recursive: true);
        }
      },
      skip: !Platform.isWindows,
      timeout: const Timeout(Duration(minutes: 2)),
    );
  }
}

/// Path of the test-only child under the canonical app working directory.
const _probe = 'test/features/recovery/recovery_process_probe.dart';

/// Runs a bounded finite probe with the configured Dart SDK and package assets.
Future<String> _run(
  Directory directory,
  String mode, [
  String checkpoint = 'none',
]) async {
  final result = await Process.run('dart', [
    'run',
    _probe,
    mode,
    directory.path,
    checkpoint,
  ], runInShell: true);
  expect(result.exitCode, 0, reason: result.stderr.toString());
  return result.stdout.toString().trim().split(RegExp(r'\r?\n')).last;
}

/// Starts a parked child and learns the actual VM PID from its checkpoint.
Future<_ParkedChild> _start(
  Directory directory,
  String mode, [
  String checkpoint = 'none',
]) async {
  final process = await Process.start('dart', [
    'run',
    _probe,
    mode,
    directory.path,
    checkpoint,
  ], runInShell: true);
  final parked = Completer<int>();
  final errors = StringBuffer();
  final stdout = process.stdout
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .listen((line) {
        if (line.startsWith('checkpoint:') && !parked.isCompleted) {
          parked.complete(int.parse(line.substring('checkpoint:'.length)));
        }
      });
  final stderr = process.stderr.transform(utf8.decoder).listen(errors.write);
  unawaited(
    process.exitCode.then((code) {
      if (!parked.isCompleted) {
        parked.completeError(StateError('Probe exited $code. $errors'));
      }
    }),
  );
  try {
    final vm = await parked.future.timeout(const Duration(seconds: 45));
    return _ParkedChild(process, vm, stdout, stderr);
  } catch (_) {
    process.kill();
    await stdout.cancel();
    await stderr.cancel();
    rethrow;
  }
}

/// Owns the launched VM and its pipe listeners until hard termination completes.
final class _ParkedChild {
  /// Stores both the launcher process and the actual SQLite owner's [vm].
  _ParkedChild(this.process, this.vm, this.stdout, this.stderr);

  /// SDK launcher and exit acknowledgement.
  final Process process;

  /// Dart VM PID, independent of the Windows batch-file launcher.
  final int vm;

  /// Owned pipe drain for stdout.
  final StreamSubscription<String> stdout;

  /// Owned pipe drain for stderr.
  final StreamSubscription<String> stderr;

  /// Terminates the actual process, exercises kernel lock release, and drains pipes.
  Future<void> kill() async {
    try {
      expect(Process.killPid(vm, ProcessSignal.sigkill), isTrue);
      await process.exitCode.timeout(const Duration(seconds: 15));
    } finally {
      await stdout.cancel();
      await stderr.cancel();
    }
  }
}
