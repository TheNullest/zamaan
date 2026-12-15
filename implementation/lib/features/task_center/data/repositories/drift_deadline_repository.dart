import 'package:drift/drift.dart';
import 'package:zamaan/core/utils/typedef.dart';

import '../../domain/entities/deadline.dart';
import '../../domain/entities/work_target.dart';
import '../../domain/repositories/deadline_repository.dart';
import '../../domain/services/schedule_temporal_resolver.dart';
import '../../domain/services/schedule_timezone.dart';
import 'work_record_access.dart';

/// SQLite implementation of independent, one-per-target deadline intent.
/// WorkRecordAccess supplies the same generation-fenced store and identity
/// used by scheduling and activity; no platform effect occurs in a write.
final class DriftDeadlineRepository implements DeadlineRepository {
  /// Injects the existing offline resolver and named device-zone source.
  DriftDeadlineRepository(this.access, this.resolver, this.deviceZone);

  /// Shared workspace owner, clock and SQLite transaction authority.
  final WorkRecordAccess access;

  /// Offline wall-minute resolver with established DST gap/overlap semantics.
  final ScheduleTemporalResolver resolver;

  /// Platform adapter consulted only on explicit device-zone selection.
  final DeviceScheduleZoneProvider deviceZone;

  /// Canonical target key, separated by kind even if task and child IDs match.
  String _id(WorkTarget target) => '${target.kind.name}:${target.id}';

  /// Verifies persisted selection as well as cached identity and route lifetime
  /// within the same transaction. An old route cannot authorize a new profile.
  Future<void> _requireOwner(String owner, bool Function()? current) async {
    final selected = await access.sql
        .select(
          'SELECT profile_id FROM local_profile_selection WHERE singleton_id=1',
        )
        .getSingleOrNull();
    if (owner.isEmpty ||
        selected?.read<String>('profile_id') != owner ||
        access.identity.userId != owner ||
        current?.call() == false) {
      throw StateError('Deadline access changed. Reopen the task details.');
    }
  }

  /// Validates the saved target directly using the captured owner, never a
  /// different owner sampled after an asynchronous boundary.
  Future<void> _requireTarget(String owner, WorkTarget target) async {
    final table = target.kind == WorkTargetKind.task ? 'tasks' : 'subtasks';
    if (await access.sql.select(
          'SELECT id FROM $table WHERE id=? AND owner_id=?',
          [target.id, owner],
        ).getSingleOrNull() ==
        null) {
      throw StateError('Saved deadline target is no longer available.');
    }
  }

  /// Decodes a retained projection without consulting current zone rules.
  DeadlineValue _value(QueryRow row) => DeadlineValue(
    DeadlineIntent(
      row.read<int>('civil_day'),
      minuteOfDay: row.readNullable<int>('minute_of_day'),
      timezoneId: row.readNullable<String>('timezone_id'),
    ),
    dueMs: row.readNullable<int>('due_ms'),
  );

  /// Reads exactly one target's optional deadline inside the caller's snapshot.
  Future<DeadlineObservation> _read(String owner, WorkTarget target) async {
    await _requireTarget(owner, target);
    final row = await access.sql.select(
      'SELECT * FROM work_deadlines WHERE id=? AND owner_id=?',
      [_id(target), owner],
    ).getSingleOrNull();
    return (
      owner: owner,
      target: target,
      value: row == null ? null : _value(row),
    );
  }

  /// Pins the owner and target for a later explicit compare-and-write.
  @override
  EResultFuture<DeadlineObservation> observe(String owner, WorkTarget target) =>
      access.sql.attempt(
        () => access.sql.transaction(() async {
          await _requireOwner(owner, null);
          final observed = await _read(owner, target);
          await _requireOwner(owner, null);
          return observed;
        }),
      );

  /// Resolves new wall intent once; unchanged intent keeps its stored instant
  /// even if the device or packaged rule dataset has changed in the meantime.
  DeadlineValue? _resolve(
    DeadlineObservation observed,
    DeadlineIntent? intent,
  ) {
    if (intent == null) return null;
    if (observed.value?.intent == intent) return observed.value;
    final minute = intent.minuteOfDay;
    if (minute == null) return DeadlineValue(intent);
    final placement = resolver.resolveWallMinute(
      intent.civilDay,
      minute,
      intent.timezoneId!,
    );
    return DeadlineValue(intent, dueMs: placement.utcMillis);
  }

  /// Compares and replaces only the optional deadline. A route revocation or
  /// any exception after the write escapes the transaction and rolls it back.
  @override
  EResultFuture<DeadlineObservation> replace(
    DeadlineObservation observed,
    DeadlineIntent? intent, {
    bool Function()? current,
  }) => access.sql.attempt(() async {
    final next = _resolve(observed, intent);
    return access.sql.transaction(() async {
      final owner = observed.owner;
      final target = observed.target;
      await _requireOwner(owner, current);
      if (await _read(owner, target) != observed) {
        throw StateError('Deadline changed. Reload before editing.');
      }
      if (next != observed.value) {
        final changed = next == null
            ? await access.sql.write(
                'DELETE FROM work_deadlines WHERE id=? AND owner_id=?',
                [_id(target), owner],
                {'work_deadlines'},
              )
            : await access.sql.write(
                '''
                INSERT INTO work_deadlines(id,owner_id,task_id,subtask_id,civil_day,minute_of_day,timezone_id,due_ms)
                VALUES(?,?,?,?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET
                  civil_day=excluded.civil_day,minute_of_day=excluded.minute_of_day,
                  timezone_id=excluded.timezone_id,due_ms=excluded.due_ms
                WHERE work_deadlines.owner_id=excluded.owner_id
                ''',
                [
                  _id(target),
                  owner,
                  ...access.columns(target),
                  next.intent.civilDay,
                  next.intent.minuteOfDay,
                  next.intent.timezoneId,
                  next.dueMs,
                ],
                {'work_deadlines'},
              );
        if (changed != 1) {
          throw StateError('Deadline changed before saving.');
        }
      }
      final saved = await _read(owner, target);
      if (saved.value != next) {
        throw StateError('Deadline readback differs.');
      }
      await _requireOwner(owner, current);
      return saved;
    });
  });

  /// Uses one committed selected-owner stream. Target table invalidation also
  /// catches SQLite's deadline cascade on an explicitly deleted target.
  @override
  Stream<Map<WorkTarget, DeadlineValue>> watchSelected() => access.sql
      .select(
        '''
      SELECT d.* FROM work_deadlines d JOIN local_profile_selection p
        ON p.profile_id=d.owner_id AND p.singleton_id=1
      ORDER BY d.id
      ''',
        const [],
        {'work_deadlines', 'local_profile_selection', 'tasks', 'subtasks'},
      )
      .watch()
      .map(
        (rows) => Map<WorkTarget, DeadlineValue>.unmodifiable({
          for (final row in rows) access.target(row): _value(row),
        }),
      );

  /// Supplies the same injected clock used by scheduling.
  @override
  DateTime now() => access.clock();

  /// Explicit user action obtains a named zone, not an inferred numeric offset.
  @override
  Future<String> captureDeviceZone() => deviceZone.capture();
}
