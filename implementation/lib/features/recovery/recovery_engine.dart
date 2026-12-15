import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:drift/drift.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';
import 'package:zamaan/features/reminders/application/reminder_contracts.dart';
import 'package:zamaan/features/reminders/data/reminder_settings_sql.dart';
import 'package:zamaan/features/reminders/domain/reminder_intent.dart';
import 'package:zamaan/features/reminders/domain/reminder_plan.dart';
import 'package:zamaan/features/task_center/data/repositories/stored_quantity_total.dart';
import 'package:zamaan/features/task_center/data/timezone/iana_schedule_timezones.dart';
import 'package:zamaan/features/task_center/domain/entities/deadline.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_timezone.dart'
    show maximumScheduleOffsetMillis;

import 'recovery_contracts.dart';
import 'recovery_platform.dart';

export 'recovery_contracts.dart';

part 'recovery_archive.dart';
part 'recovery_schema.dart';
part 'recovery_store.dart';
part 'recovery_validation.dart';

/// Composition's live, exclusively owned SQLite installation boundary.
abstract interface class RecoveryWorkspace {
  /// Whether this runtime can prove native ownership and support recovery.
  bool get recoverySupported;

  /// Unique workflow lifetime, independent of all database keys.
  Object get lifetime;

  /// Snapshot access for this lifetime. Ordinary commands use a separate fence.
  SqlStore get storage;

  /// Stops new ordinary work and drains the current generation. Returns null
  /// for a stale lifetime or if maintenance could not be acquired.
  Future<RecoveryMaintenance?> acquire(Object expectedLifetime);

  /// Runs one normal reconciliation pass for the active selection.
  Future<bool> reconcileReminders();
}

/// Exclusive maintenance ownership. Release or publish only after the outcome
/// has been verified. Revocation is permanent even when replacement rolls back.
abstract interface class RecoveryMaintenance {
  /// Privileged access for cleanup and transactional replacement while gated.
  SqlStore get storage;

  /// Closes old route/workflow ownership before native effects or SQL changes.
  Future<void> revoke();

  /// Reopens the same store under the still-held installation lock.
  Future<void> reopen();

  /// Releases the gate, hydrating a fresh graph if the old one was revoked.
  Future<void> release();
}

/// Explicitly injected transaction and interruption test checkpoints.
enum RecoveryCheckpoint {
  /// The export transaction has pinned its schema and SQLite snapshot.
  snapshotAcquired,

  /// The export transaction finished copying the bounded snapshot.
  snapshotCaptured,

  /// Complete relational and semantic staging is about to start.
  beforeValidation,

  /// Complete staging finished successfully.
  candidateValidated,

  /// Outgoing effects were acknowledged before opening replacement SQL.
  outgoingCleaned,

  /// Destination checks passed inside the rollback boundary, before deletion.
  replacementStarted,

  /// All portable destination records have been deleted in the transaction.
  deleted,

  /// One candidate section has been inserted in the transaction.
  sectionInserted,

  /// Integrity checks passed and the driver is about to commit.
  beforeCommit,

  /// The driver acknowledged commit, before workflow reload.
  afterCommit,
}

/// Data exposed after full authentication and semantic validation.
typedef RecoveryProfile = ({String id, String displayName});

/// Immutable candidate. Only [RecoveryEngine] can produce an accepted instance.
final class RecoveryCandidate {
  /// Retains validated rows and their exact insert order.
  RecoveryCandidate._(this._data, this._order, this.unavailableZoneCount)
    : profiles = List.unmodifiable([
        for (final row in _data.profiles)
          (id: row[0] as String, displayName: row[1] as String),
      ]);

  /// Private authenticated data in stable archive order.
  final _Dataset _data;

  /// Private rows in forward FK and self-link order.
  final List<List<_Row>> _order;

  /// Validated landing profile choices.
  final List<RecoveryProfile> profiles;

  /// Authenticated capture time for review.
  DateTime get capturedAt =>
      DateTime.fromMillisecondsSinceEpoch(_data.capturedAt, isUtc: true);

  /// Default landing profile, or null when explicit selection is required.
  String? get sourceProfile => _data.selection;

  /// Installation-wide number of portable rows, excluding singleton selection.
  int get recordCount =>
      _data.rows.fold(0, (count, rows) => count + rows.length);

  /// Stored zone identifiers that the installed offline rules cannot resolve.
  /// Historical placements retain their original bytes even in this case.
  final int unavailableZoneCount;
}

/// Review of a destination and landing profile bound to one exact candidate.
/// Passing this instance back into [RecoveryEngine.restore] confirms the
/// displayed installation-wide replacement.
final class RecoveryReview {
  /// Stores the original comparison evidence and lifetime in operation memory.
  RecoveryReview._(
    this._issuer,
    this._lifetime,
    this._original,
    this.candidate,
    this.landingProfile,
  );

  /// Engine that issued the review.
  final Object _issuer;

  /// Exact outgoing workflow generation.
  final Object _lifetime;

  /// Destination state displayed for confirmation and retained for verification.
  final _Dataset _original;

  /// Candidate authenticated before the review was generated.
  final RecoveryCandidate candidate;

  /// Chosen validated source profile ID to select in the commit.
  final String landingProfile;

  /// Current destination profile count, including unselected local profiles.
  int get destinationProfiles => _original.profiles.length;

  /// Whether the store has any local profiles to replace.
  bool get freshStore => destinationProfiles == 0;

  /// Whether [other] reviews the same portable destination rows and selection
  /// under the same installation lifetime, regardless of the landing choice.
  bool coversSameDestinationAs(RecoveryReview other) =>
      identical(_issuer, other._issuer) &&
      identical(_lifetime, other._lifetime) &&
      _original.sameData(other._original, selection: _original.selection);
}

/// Sanitized, internal typed control flow shared with the isolate worker.
final class _Rejected implements Exception {
  /// Carries only an approved recovery status.
  const _Rejected(this.status);

  /// Safe result to publish at the engine boundary.
  final RecoveryStatus status;
}

/// Recovery engine for a healthy installation. It has no production navigation
/// entry point while the format and platform gates remain provisional.
final class RecoveryEngine {
  /// Injects the installation [_workspace], existing device [_gateway] and [_clock].
  /// An optional [_checkpoint] injects deterministic transaction interruption.
  RecoveryEngine({
    required this._workspace,
    required this._gateway,
    required this._clock,
    this._checkpoint,
  });

  /// Composition-level ownership and publication boundary.
  final RecoveryWorkspace _workspace;

  /// Existing user-permission-aware native reminder adapter.
  final ReminderGateway _gateway;

  /// Timestamp source for authenticated capture metadata.
  final DateTime Function() _clock;

  /// Optional deterministic failure/interruption boundary for tests.
  final Future<void> Function(RecoveryCheckpoint)? _checkpoint;

  /// A review created by another installation instance has no authority here.
  final _issuer = Object();

  /// Serializes recovery operations and the memory-hard worker.
  bool _busy = false;

  /// Whether this installation owns the supported native storage boundary.
  /// Presentation activation is a separate build decision.
  bool get available => _workspace.recoverySupported;

  /// Held only while a revoked installation cannot yet be safely shown.
  ({RecoveryMaintenance lease, RecoveryReview review, bool mayHaveCommitted})?
  _unresolved;

  /// Captures and validates a consistent installation snapshot, then encrypts
  /// outside SQLite. Success requires exact output readback from the boundary.
  /// For a [safetyReview], refuse to publish if the captured snapshot differs
  /// from the destination shown when the user requested the safety backup.
  Future<RecoveryResult<void>> export(
    RecoveryOutput? output,
    String password,
    RecoveryCancellation cancellation, {
    RecoveryReview? safetyReview,
  }) => _run<void>(() async {
    if (output == null) return _result(RecoveryStatus.cancelled);
    _cancelIfRequested(cancellation);
    final sql = _workspace.storage;
    final stamp = _clock().toUtc().millisecondsSinceEpoch;
    final snapshot = await sql.transaction(() async {
      await verifyRecoverySchema(sql);
      await _checkpoint?.call(RecoveryCheckpoint.snapshotAcquired);
      final captured = await _capture(sql, stamp);
      await _checkpoint?.call(RecoveryCheckpoint.snapshotCaptured);
      return captured;
    });
    _cancelIfRequested(cancellation);
    if (safetyReview != null &&
        (!identical(safetyReview._issuer, _issuer) ||
            !identical(safetyReview._lifetime, _workspace.lifetime) ||
            !safetyReview._original.sameData(
              snapshot,
              selection: safetyReview._original.selection,
            ))) {
      return _result(RecoveryStatus.destinationChanged);
    }
    await _validateCandidate(snapshot);
    _cancelIfRequested(cancellation);
    final encrypted = await _sealOffThread(snapshot, password);
    _cancelIfRequested(cancellation);
    try {
      return _result(await output.publish(encrypted, cancellation));
    } catch (_) {
      return _result(RecoveryStatus.fileWriteFailed);
    }
  });

  /// Reads the selected input once, authenticates the exact copied bytes, then
  /// validates every row in an isolated disposable SQLite database.
  Future<RecoveryResult<RecoveryCandidate>> prepare(
    RecoveryInput? input,
    String password,
    RecoveryCancellation cancellation,
  ) => _run(() async {
    if (input == null) return _result(RecoveryStatus.cancelled);
    _cancelIfRequested(cancellation);
    final buffer = BytesBuilder();
    try {
      await for (final chunk in input.openRead(cancellation)) {
        _cancelIfRequested(cancellation);
        if (chunk.length > RecoveryLimits.archiveBytes - buffer.length) {
          throw const _Rejected(RecoveryStatus.limitExceeded);
        }
        buffer.add(chunk);
      }
    } on RecoveryInputCancelled {
      return _result(RecoveryStatus.cancelled);
    } on RecoveryInputTooLarge {
      return _result(RecoveryStatus.limitExceeded);
    } on _Rejected {
      rethrow;
    } catch (_) {
      return _result(RecoveryStatus.fileReadFailed);
    }
    _cancelIfRequested(cancellation);
    final data = await _unlockOffThread(buffer.takeBytes(), password);
    _cancelIfRequested(cancellation);
    final validated = await _validateCandidate(data);
    _cancelIfRequested(cancellation);
    return _result(
      RecoveryStatus.ready,
      RecoveryCandidate._(
        data,
        data.ordered(validated.dependencyIndices),
        validated.unavailableZoneCount,
      ),
    );
  });

  /// Captures the confirmed destination scope. Omitting [landingProfile] uses
  /// the authenticated source selection if it exists.
  Future<RecoveryResult<RecoveryReview>> review(
    RecoveryCandidate candidate, {
    String? landingProfile,
  }) => _run(() async {
    final landing = landingProfile ?? candidate.sourceProfile;
    if (landing == null || !candidate.profiles.any((p) => p.id == landing)) {
      return _result(RecoveryStatus.invalidBackup);
    }
    final lifetime = _workspace.lifetime;
    final sql = _workspace.storage;
    final original = await sql.transaction(() async {
      await verifyRecoverySchema(sql);
      return _capture(sql, 0);
    });
    if (!identical(lifetime, _workspace.lifetime)) {
      return _result(RecoveryStatus.destinationChanged);
    }
    return _result(
      RecoveryStatus.ready,
      RecoveryReview._(_issuer, lifetime, original, candidate, landing),
    );
  });

  /// Executes the exact confirmed [review] once. Cancellation applies through
  /// cleanup, before the commit stage begins. Only committed and hydrated
  /// state may be reported as restored.
  Future<RecoveryResult<void>> restore(
    RecoveryReview review,
    RecoveryCancellation cancellation,
  ) => _run<void>(() async {
    _cancelIfRequested(cancellation);
    if (!identical(review._issuer, _issuer) ||
        !identical(review._lifetime, _workspace.lifetime)) {
      return _result(RecoveryStatus.destinationChanged);
    }
    final lease = await _workspace.acquire(review._lifetime);
    if (lease == null) return _result(RecoveryStatus.storageBusy);
    var revoked = false;
    var inCommit = false;
    try {
      final sql = lease.storage;
      final current = await sql.transaction(() => _capture(sql, 0));
      if (!review._original.sameData(
        current,
        selection: review._original.selection,
      )) {
        throw const _Rejected(RecoveryStatus.destinationChanged);
      }
      final originalOrder = current.ordered(current.dependencyIndices());
      _cancelIfRequested(cancellation);
      revoked = true;
      await lease.revoke();
      if (!await _clearReminders(sql, cancellation)) {
        throw const _Rejected(RecoveryStatus.reminderCleanupBlocked);
      }
      await _checkpoint?.call(RecoveryCheckpoint.outgoingCleaned);
      _cancelIfRequested(cancellation);
      await sql.transaction(() async {
        if (!identical(review._lifetime, _workspace.lifetime)) {
          throw const _Rejected(RecoveryStatus.destinationChanged);
        }
        await _checkTimers(sql);
        await _verifyNoReminderEffects(sql);
        await _verifyForeignKeys(sql);
        final unchanged = await _capture(sql, 0);
        if (!current.sameData(unchanged, selection: current.selection)) {
          throw const _Rejected(RecoveryStatus.destinationChanged);
        }
        await _checkpoint?.call(RecoveryCheckpoint.replacementStarted);
        await _delete(sql, current, originalOrder);
        await _checkpoint?.call(RecoveryCheckpoint.deleted);
        await _insert(
          sql,
          review.candidate._order,
          review.landingProfile,
          checkpoint: _checkpoint,
        );
        await _verifyForeignKeys(sql);
        final installed = await _capture(sql, 0);
        if (!review.candidate._data.sameData(
          installed,
          selection: review.landingProfile,
        )) {
          _invalid();
        }
        await _checkpoint?.call(RecoveryCheckpoint.beforeCommit);
        // From here an exception may be a lost commit response. Verification
        // requires reopening the same database, and the engine never replays.
        inCommit = true;
      });
      await _checkpoint?.call(RecoveryCheckpoint.afterCommit);
      await lease.release();
    } catch (error) {
      final status = error is _Rejected
          ? error.status
          : revoked
          ? RecoveryStatus.rolledBack
          : RecoveryStatus.storageUnavailable;
      if (inCommit || revoked) {
        _unresolved = (
          lease: lease,
          review: review,
          mayHaveCommitted: inCommit,
        );
        final verified = await _verifyOutcome(reopen: inCommit);
        if (!verified) return _result(RecoveryStatus.outcomeUnknown);
        if (inCommit) {
          await _tryReconcile();
          return _result(RecoveryStatus.outcomeUnknown);
        }
      } else {
        await lease.release();
      }
      if (revoked) await _tryReconcile();
      return _result(status);
    }
    return _result(
      await _tryReconcile()
          ? RecoveryStatus.restored
          : RecoveryStatus.restoredReminderPending,
    );
  });

  /// Retries opening and verifying an unresolved commit, with the old and new
  /// datasets retained privately for comparison. No replacement is replayed.
  Future<RecoveryResult<void>> resolveStorage() => _run<void>(() async {
    if (_unresolved == null) return _result(RecoveryStatus.ready);
    if (!await _verifyOutcome(reopen: true)) {
      return _result(RecoveryStatus.outcomeUnknown);
    }
    await _tryReconcile();
    return _result(RecoveryStatus.ready);
  }, resolve: true);

  /// Stages the complete candidate away from the calling UI isolate.
  Future<_ValidatedDataset> _validateCandidate(_Dataset data) async {
    await _checkpoint?.call(RecoveryCheckpoint.beforeValidation);
    final order = await _validateOffThread(data);
    await _checkpoint?.call(RecoveryCheckpoint.candidateValidated);
    return order;
  }

  /// Reconciles only current committed reminder intent without touching recovery data.
  Future<RecoveryResult<void>> retryReminders() => _run<void>(
    () async => _result(
      await _tryReconcile()
          ? RecoveryStatus.ready
          : RecoveryStatus.restoredReminderPending,
    ),
  );

  /// Reopens when a driver reply was lost, then compares the only two legal
  /// authoritative datasets. A commit acknowledgement is never reconstructed.
  Future<bool> _verifyOutcome({required bool reopen}) async {
    final pending = _unresolved!;
    try {
      if (reopen) await pending.lease.reopen();
      final sql = pending.lease.storage;
      final observed = await sql.transaction(() => _capture(sql, 0));
      final review = pending.review;
      final original = review._original.sameData(
        observed,
        selection: review._original.selection,
      );
      final restored =
          pending.mayHaveCommitted &&
          review.candidate._data.sameData(
            observed,
            selection: review.landingProfile,
          );
      if (!original && !restored) {
        return false;
      }
      await pending.lease.release();
      _unresolved = null;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Cancels every tracked effect and app-owned pending request. Journal
  /// uncertainty is persisted before cancel and cleared only after native ack.
  Future<bool> _clearReminders(
    SqlStore sql,
    RecoveryCancellation cancellation,
  ) async {
    const workLimit = reminderDeviceCapacity * 4;
    try {
      final rows = await sql.select(
        'SELECT id FROM device_reminder_requests WHERE fingerprint IS NOT NULL ORDER BY id LIMIT ?',
        [workLimit + 1],
      ).get();
      final tracked = rows.map((row) => row.read<int>('id')).toSet();
      if (await _gateway.capability() == ReminderCapability.unsupported) {
        return tracked.isEmpty && (await _gateway.pending()).isEmpty;
      }
      final native = await _gateway.pending();
      final effects = {...tracked, ...native.keys};
      if (effects.length > workLimit) return false;
      for (final id in effects) {
        _cancelIfRequested(cancellation);
        // A cache orphan can lose native visibility before cancel acknowledges.
        // Reserve its exact ID as device-only uncertainty, including when a
        // prior mapping exists with a cleared fingerprint.
        await sql.write(
          '''
          INSERT INTO device_reminder_requests(id,owner_id,occurrence_id,trigger_key,fingerprint,acknowledged)
          VALUES(?,'','',?,?,0) ON CONFLICT(id) DO UPDATE SET
          fingerprint=coalesce(device_reminder_requests.fingerprint,excluded.fingerprint),acknowledged=0
        ''',
          [id, 'recovery-orphan/$id', native[id] ?? 'recovery-cancellation'],
          {'device_reminder_requests'},
        );
        await _gateway.cancel(id);
        await sql.write(
          '''
          UPDATE device_reminder_requests SET fingerprint=NULL,acknowledged=0 WHERE id=?
        ''',
          [id],
          {'device_reminder_requests'},
        );
      }
      return (await _gateway.pending()).isEmpty;
    } on _Rejected {
      rethrow;
    } catch (_) {
      return false;
    }
  }

  /// Native acknowledgement is represented by the absence of unresolved
  /// journal fingerprints. Checks the durable evidence just before deletion.
  Future<void> _verifyNoReminderEffects(SqlStore sql) async {
    if (await sql
            .select(
              'SELECT 1 FROM device_reminder_requests WHERE fingerprint IS NOT NULL LIMIT 1',
            )
            .getSingleOrNull() !=
        null) {
      throw const _Rejected(RecoveryStatus.reminderCleanupBlocked);
    }
  }

  /// Reminder failure after SQL commit is independent of database restoration.
  Future<bool> _tryReconcile() async {
    try {
      return await _workspace.reconcileReminders();
    } catch (_) {
      return false;
    }
  }

  /// Maps internal and platform errors to typed public outcomes.
  Future<RecoveryResult<T>> _run<T>(
    Future<RecoveryResult<T>> Function() operation, {
    bool resolve = false,
  }) async {
    if (!_workspace.recoverySupported) {
      return _result(RecoveryStatus.unsupportedRuntime);
    }
    if (_busy) return _result(RecoveryStatus.storageBusy);
    if (_unresolved != null && !resolve) {
      return _result(RecoveryStatus.outcomeUnknown);
    }
    _busy = true;
    try {
      return await operation();
    } on _Rejected catch (error) {
      return _result(error.status);
    } catch (_) {
      return _result(RecoveryStatus.storageUnavailable);
    } finally {
      _busy = false;
    }
  }
}

/// Creates a uniformly shaped public result with no diagnostics.
RecoveryResult<T> _result<T>(RecoveryStatus status, [T? value]) =>
    (status: status, value: value);

/// Checks cooperative cancellation at a safe boundary.
void _cancelIfRequested(RecoveryCancellation cancellation) {
  if (cancellation.requested) throw const _Rejected(RecoveryStatus.cancelled);
}

/// Keeps the isolate message limited to portable data and the exact password.
Future<Uint8List> _sealOffThread(_Dataset data, String password) =>
    Isolate.run(() => _seal(data, password));

/// Keeps untrusted parsing and KDF work away from the calling UI isolate.
Future<_Dataset> _unlockOffThread(Uint8List bytes, String password) =>
    Isolate.run(() => _unlock(bytes, password));

/// Keeps staging SQL and historical graph checks off the UI isolate.
Future<_ValidatedDataset> _validateOffThread(_Dataset data) =>
    Isolate.run(() => _validate(data));
