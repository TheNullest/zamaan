import 'package:dartz/dartz.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/error/exceptions/failure.dart';
import 'package:zamaan/core/error/exceptions/local_exception.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

import '../../domain/entities/schedule/schedule_edit.dart';
import '../../domain/entities/work_target.dart';
import '../../domain/repositories/occurrence_activity_authority.dart';
import '../../domain/repositories/schedule_repository.dart';

/// Adds atomic observed-slot validation without changing S8's existing
/// repository contracts, schema or binding authority. All injected repositories
/// must use the same Drift database as [sql]. Nested writes remain enclosed
/// by this transaction; a Left must escape as an exception to trigger rollback.
final class DriftOccurrenceActivityAuthority
    implements OccurrenceActivityAuthority {
  /// Uses the existing application connection, schedule read contract and live
  /// identity. No connection or independent persisted state is created.
  const DriftOccurrenceActivityAuthority(
    this.sql,
    this.schedules,
    this.identity,
  );

  /// Shared connection/transaction mechanics.
  final SqlStore sql;

  /// Canonical occurrence token and placement authority.
  final ScheduleRepository schedules;

  /// Live local profile authority.
  final CurrentUserProvider identity;

  /// Validates and executes a new write as one transaction, retaining typed
  /// repository failures rather than converting them into apparent success.
  @override
  EResultFuture<T> commit<T>(
    OccurrenceEditState observed,
    EResultFuture<T> Function() command, {
    required bool Function() current,
  }) async {
    try {
      return await sql.transaction<EResult<T>>(() async {
        /// Rejects profile revocation before and after the nested write.
        void requireCurrent() {
          if (!current() || identity.userId != observed.schedule.ownerId) {
            throw StateError('The selected profile changed.');
          }
        }

        requireCurrent();
        final result = await schedules.occurrenceForEdit(
          observed.schedule,
          observed.occurrence.id,
        );
        final matches = result.fold<bool>(
          (_) => false,
          (actual) =>
              !actual.schedule.lifecycleRetired &&
              matchesOccurrenceActivity(observed, actual),
        );
        requireCurrent();
        if (!matches) {
          throw StateError(
            'Occurrence changed. Select it again before recording activity.',
          );
        }
        final written = await command();
        // A failed nested write or revoked route cannot commit any enclosing
        // changes, including a paused previous timer or first goal binding.
        written.fold<void>(
          (failure) => throw _RejectedActivity(failure),
          (_) {},
        );
        requireCurrent();
        return written;
      });
    } on _RejectedActivity catch (error) {
      return Left(error.failure);
    } on Object catch (error, stack) {
      return Left(
        LocalException(
          message: error is StateError
              ? error.message
              : 'Unable to save selected occurrence activity. Please retry.',
          stackTrace: stack,
        ),
      );
    }
  }

  /// Collects exact linked slot identities in a single owner-scoped query.
  /// Includes timer intent, zero-net quantity and effort revisions, including
  /// a cleared allocation whose earlier plan is still part of the slot audit.
  @override
  Future<List<String>> savedActivityIds(WorkTarget target) async {
    final owner = identity.userId;
    if (owner.isEmpty) throw StateError('A local profile is required.');
    final column = target.kind == WorkTargetKind.task
        ? 'task_id'
        : 'subtask_id';
    final rows = await sql
        .select(
          """
      WITH linked(id) AS (
        SELECT t.occurrence_id FROM time_sessions t
        WHERE t.owner_id=? AND t.$column=? AND t.occurrence_id IS NOT NULL
          AND ((t.source='timer' AND t.state!='stopped') OR EXISTS (
            SELECT 1 FROM time_segments e WHERE e.owner_id=t.owner_id AND e.session_id=t.id))
        UNION
        SELECT p.occurrence_id FROM goal_progress p
        JOIN task_goals g ON g.id=p.goal_id AND g.owner_id=p.owner_id
        WHERE g.owner_id=? AND g.$column=? AND g.kind='quantity'
          AND g.scope='occurrence' AND p.occurrence_id IS NOT NULL
        UNION
        SELECT r.occurrence_id FROM work_effort_revisions r
        WHERE r.owner_id=? AND r.target_key=? AND r.occurrence_id IS NOT NULL
      )
      SELECT o.id FROM linked
      JOIN scheduled_occurrences o ON o.id=linked.id AND o.owner_id=?
      JOIN schedules s ON s.id=o.schedule_id AND s.owner_id=o.owner_id AND s.$column=?
      ORDER BY o.civil_day DESC, o.start_ms DESC, o.id
      """,
          [
            owner,
            target.id,
            owner,
            target.id,
            owner,
            '${target.kind.name}:${target.id}',
            owner,
            target.id,
          ],
        )
        .get();
    if (identity.userId != owner) {
      throw StateError('The selected profile changed.');
    }
    return [for (final row in rows) row.read<String>('id')];
  }

  /// Reads the retained placement by exact foreign-key identity, including
  /// protected historical rows. Only an owned matching task/subtask can be read.
  @override
  Future<OccurrenceActivityReference?> reference(
    WorkTarget target,
    String occurrenceId,
  ) async {
    final owner = identity.userId;
    if (owner.isEmpty) {
      return null;
    }
    final column = target.kind == WorkTargetKind.task
        ? 'task_id'
        : 'subtask_id';
    final row = await sql
        .select(
          '''
      SELECT o.schedule_id,o.nominal_key,o.civil_day,o.start_ms,o.end_ms,
        o.resolved_timezone,e.kind AS exception_kind
      FROM scheduled_occurrences o JOIN schedules s
        ON s.id=o.schedule_id AND s.owner_id=o.owner_id
      LEFT JOIN schedule_exceptions e ON e.owner_id=o.owner_id
        AND e.schedule_id=o.schedule_id AND e.nominal_key=o.nominal_key
      WHERE o.id=? AND o.owner_id=? AND s.$column=?
      ''',
          [occurrenceId, owner, target.id],
        )
        .getSingleOrNull();
    if (row == null || identity.userId != owner) {
      return null;
    }
    final start = row.readNullable<int>('start_ms');
    final end = row.readNullable<int>('end_ms');
    return OccurrenceActivityReference(
      scheduleId: row.read<String>('schedule_id'),
      nominalKey: row.read<String>('nominal_key'),
      civilDay: row.readNullable<int>('civil_day'),
      startsAt: start == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(start, isUtc: true),
      endsAt: end == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(end, isUtc: true),
      zone: row.readNullable<String>('resolved_timezone'),
      moved: row.readNullable<String>('exception_kind') == 'move',
    );
  }
}

/// Carries an existing typed command failure through the outer rollback.
final class _RejectedActivity implements Exception {
  /// Retains the exact safe failure returned by the persistence repository.
  const _RejectedActivity(this.failure);

  /// Original command failure, returned after rollback.
  final Failure failure;
}
