// Persists one-level subtasks with owner/parent validation. Project/category context is
// derived through the parent, never duplicated.
//
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/subtask_repository.dart';
import 'package:zamaan/shared/domain/enums/enums.dart';

import 'drift_task_records.dart';

/// Persists one-level subtasks with owner/parent validation. Project/category context is
/// derived through the parent, never duplicated.
class DriftSubtaskRepository implements SubtaskRepository {
  /// Creates DriftSubtaskRepository from its explicit dependencies and values.
  ///
  /// [records]: Injected task/subtask mapper and owner-scoped operations.
  DriftSubtaskRepository(this.records);

  /// Injected task/subtask mapper and owner-scoped operations.
  final DriftTaskRecords records;

  /// Loads owner-scoped filtered rows with bound parameters and converts failures at the
  /// repository boundary.
  EResultFuture<List<SubtaskEntity>> _get([
    String filter = '1',
    List<Object?> args = const [],
  ]) => records.sql.attempt(() => records.subtasks(filter, args));

  /// Returns owner-scoped records through the asynchronous success/failure result; an
  /// empty list is valid.
  @override
  EResultFuture<List<SubtaskEntity>> get() => _get();

  /// Looks up an identity within the owner scope; absence returns null.
  @override
  EResultFuture<SubtaskEntity?> getById(String id) => records.sql.attempt(
    () async => (await records.subtasks('id=?', [id])).firstOrNull,
  );

  /// Returns existing owner-scoped matches, omitting missing identities.
  @override
  EResultFuture<List<SubtaskEntity>> getByIds(List<String> ids) =>
      records.sql.attempt(
        () async => (await records.subtasks())
            .where((s) => ids.contains(s.id))
            .toList(),
      );

  /// Persists a new owned record and returns its identity/payload after success;
  /// validation/constraint failures remain explicit results.
  @override
  EResultFuture<String> create(SubtaskEntity s) => records.sql.attempt(
    () => records.sql.transaction(() async {
      await records.putSubtask(s, create: true);
      return s.id;
    }),
  );

  /// Edits an existing owned record; missing/foreign identities fail rather than creating
  /// replacements.
  @override
  EResultFuture<void> update(SubtaskEntity s) => records.sql.attempt(
    () => records.sql.transaction(() => records.putSubtask(s, create: false)),
  );

  /// Deletes one identity through the repository restrictions, without silently detaching
  /// history.
  @override
  EResultFuture<void> delete(String id) => deleteBatch([id]);

  /// Deletes atomically; an assigned or missing record aborts all removals in the
  /// transaction.
  @override
  EResultFuture<void> deleteBatch(List<String> ids) => records.sql.attempt(
    () => records.sql.transaction(() async {
      for (final id in ids) {
        if (await records.sql.write(
              'DELETE FROM subtasks WHERE id=? AND owner_id=?',
              [id, records.owner],
              {'subtasks'},
            ) !=
            1) {
          throw StateError('Subtask not found.');
        }
      }
    }),
  );

  /// Reports whether the identity exists within this owner scope.
  @override
  EResultFuture<bool> exists(String id) => records.sql.attempt(
    () async => (await records.subtasks('id=?', [id])).isNotEmpty,
  );

  /// Returns owner-scoped by task id matches without mutating tasks or inferring
  /// scheduling policy.
  @override
  EResultFuture<List<SubtaskEntity>> getByTaskId(String id) =>
      _get('task_id=?', [id]);

  /// Returns owner-scoped by status matches without mutating tasks or inferring scheduling
  /// policy.
  @override
  EResultFuture<List<SubtaskEntity>> getByStatus(TaskStatus s) =>
      _get('status_code=?', [records.statusCode(s)]);

  /// Returns owner-scoped by priority matches without mutating tasks or inferring
  /// scheduling policy.
  @override
  EResultFuture<List<SubtaskEntity>> getByPriority(Priority p) =>
      _get('priority_code=?', [records.priorityCode(p)]);

  /// Returns owner-scoped completedsubtasks matches without mutating tasks or inferring
  /// scheduling policy.
  @override
  EResultFuture<List<SubtaskEntity>> getCompletedsubtasks() =>
      _get("status_code IN ('done','done_late')");

  /// Atomically removes owned children of this task; linked goals/time/schedules
  /// restrict deletion and roll the operation back.
  @override
  EResultFuture<void> deleteAllByTaskId(String id) => records.sql.attempt(
    () => records.sql.transaction(() async {
      await records.sql.write(
        'DELETE FROM subtasks WHERE task_id=? AND owner_id=?',
        [id, records.owner],
        {'subtasks'},
      );
    }),
  );
}
