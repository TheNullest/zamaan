// Maps owner-scoped tasks, subtasks, authoritative tag links and effective time totals.
// Callers wrap writes in transactions; reads assemble consistent snapshots.
//
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';
import 'package:zamaan/shared/domain/enums/priority.dart';
import 'package:zamaan/shared/domain/enums/task_status.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

/// Feature-local mapping and writes shared by task/subtask repositories and editor.
class DriftTaskRecords {
  /// Creates DriftTaskRecords from its explicit dependencies and values.
  ///
  /// [sql]: Injected SQL/transaction mechanics; business policy remains here.
  /// [identity]: Injected local-profile owner/selection, not remote authentication.
  DriftTaskRecords(this.sql, this.identity);

  /// Injected SQL/transaction mechanics; business policy remains here.
  final SqlStore sql;

  /// Injected local-profile owner/selection, not remote authentication.
  final CurrentUserProvider identity;

  /// Selected local-profile identity; throws StateError if none is available.
  String get owner {
    final id = identity.userId;
    if (id.isEmpty) throw StateError('A local profile is required.');
    return id;
  }

  /// Converts legacy status into an explicit SQL text code, not an enum ordinal.
  String statusCode(TaskStatus s) => switch (s) {
    TaskStatus.inProgress => 'in_progress',
    TaskStatus.doneLate => 'done_late',
    _ => s.toString().split('.').last,
  };

  /// Maps stored status text back to the legacy domain status value.
  TaskStatus status(String code) =>
      TaskStatus.values.firstWhere((s) => statusCode(s) == code);

  /// Converts the priority label to the stable lowercase SQL representation.
  String priorityCode(Priority p) => p.toString().split('.').last;

  /// Rehydrates epoch milliseconds as a UTC execution instant.
  DateTime date(int value) =>
      DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);

  /// Reads tasks, tag links and effective time totals in one read transaction so assembled
  /// entities share a consistent snapshot.
  Future<List<TaskEntity>> tasks([
    String filter = '1',
    List<Object?> args = const [],
  ]) => sql.transaction(() async {
    final id = owner;
    final rows = await sql.select(
      'SELECT * FROM tasks WHERE owner_id=? AND ($filter) ORDER BY sort_order,id',
      [id, ...args],
    ).get();
    final tags = await sql.select(
      'SELECT task_id,tag_id FROM task_tags WHERE owner_id=? ORDER BY tag_id',
      [id],
    ).get();
    final totals = await sql
        .select(
          '''SELECT s.task_id,sum(e.ended_at_ms-e.started_at_ms) AS total FROM time_sessions s
      JOIN effective_time_segments e ON e.session_id=s.id WHERE s.owner_id=? AND s.task_id IS NOT NULL AND e.ended_at_ms IS NOT NULL GROUP BY s.task_id''',
          [id],
        )
        .get();
    final tagsByTask = <String, List<String>>{};
    for (final tag in tags) {
      (tagsByTask[tag.read<String>('task_id')] ??= []).add(
        tag.read<String>('tag_id'),
      );
    }
    final totalsByTask = {
      for (final total in totals)
        total.read<String>('task_id'): total.read<int>('total'),
    };
    return rows
        .map(
          (r) => TaskEntity(
            id: r.read<String>('id'),
            userId: id,
            createdAt: date(r.read<int>('created_at_ms')),
            updatedAt: r.readNullable<int>('updated_at_ms') == null
                ? null
                : date(r.read<int>('updated_at_ms')),
            title: r.read<String>('title'),
            description: r.readNullable<String>('description'),
            colorCode: r.read<int>('color_code'),
            iconCode: r.read<int>('icon_code'),
            priority: Priority.fromName(r.read<String>('priority_code')),
            categoryId: r.readNullable<String>('category_id'),
            fixedTagIds: List.unmodifiable(
              tagsByTask[r.read<String>('id')] ?? const <String>[],
            ),
            totalSpentTime: Duration(
              milliseconds: totalsByTask[r.read<String>('id')] ?? 0,
            ),
            archived: r.read<int>('archived') == 1,
            taskStatus: status(r.read<String>('status_code')),
            projectId: r.readNullable<String>('project_id'),
            order: r.readNullable<int>('sort_order'),
          ),
        )
        .toList();
  });

  /// Reads owned child rows and effective time totals in one snapshot; organization context
  /// remains on the parent.
  Future<List<SubtaskEntity>> subtasks([
    String filter = '1',
    List<Object?> args = const [],
  ]) => sql.transaction(() async {
    final id = owner;
    final totals = await sql
        .select(
          '''SELECT s.subtask_id,sum(e.ended_at_ms-e.started_at_ms) AS total FROM time_sessions s
      JOIN effective_time_segments e ON e.session_id=s.id WHERE s.owner_id=? AND s.subtask_id IS NOT NULL AND e.ended_at_ms IS NOT NULL GROUP BY s.subtask_id''',
          [id],
        )
        .get();
    final totalsBySubtask = {
      for (final total in totals)
        total.read<String>('subtask_id'): total.read<int>('total'),
    };
    return (await sql.select(
          'SELECT subtasks.*, EXISTS(SELECT 1 FROM subtask_archives a '
          'WHERE a.subtask_id=subtasks.id AND a.owner_id=subtasks.owner_id) AS archived '
          'FROM subtasks WHERE owner_id=? AND ($filter) ORDER BY sort_order,id',
          [id, ...args],
        ).get())
        .map(
          (r) => SubtaskEntity(
            id: r.read<String>('id'),
            userId: id,
            createdAt: date(r.read<int>('created_at_ms')),
            updatedAt: r.readNullable<int>('updated_at_ms') == null
                ? null
                : date(r.read<int>('updated_at_ms')),
            taskId: r.read<String>('task_id'),
            title: r.read<String>('title'),
            description: r.readNullable<String>('description'),
            priority: Priority.fromName(r.read<String>('priority_code')),
            status: status(r.read<String>('status_code')),
            archived: r.read<int>('archived') == 1,
            totalSpentTime: Duration(
              milliseconds: totalsBySubtask[r.read<String>('id')] ?? 0,
            ),
            order: r.readNullable<int>('sort_order'),
          ),
        )
        .toList();
  });

  /// Writes the validated task and replaces its tag links; the caller must wrap the
  /// complete draft in a transaction.
  Future<void> putTask(TaskEntity t, {required bool create}) async {
    if (t.userId != owner) throw StateError('Task belongs to another profile.');
    if (!t.isValid) {
      throw ArgumentError('A valid title, icon and color are required.');
    }
    if (t.fixedTagIds.toSet().length != t.fixedTagIds.length) {
      throw ArgumentError('Duplicate tags are not allowed.');
    }
    t.validate();
    final values = <Object?>[
      t.title.trim(),
      t.description,
      t.colorCode,
      t.iconCode,
      priorityCode(t.priority),
      statusCode(t.taskStatus),
      t.projectId,
      t.categoryId,
      t.archived ? 1 : 0,
      t.order,
    ];
    if (create) {
      if (t.archived || t.taskStatus == TaskStatus.cancelled) {
        throw StateError(
          'Use the explicit work lifecycle action after saving.',
        );
      }
      await sql.write(
        '''INSERT INTO tasks(title,description,color_code,icon_code,priority_code,status_code,project_id,category_id,archived,sort_order,id,owner_id,created_at_ms,updated_at_ms)
        VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)''',
        [
          ...values,
          t.id,
          t.userId,
          t.createdAt.millisecondsSinceEpoch,
          t.updatedAt?.millisecondsSinceEpoch,
        ],
        {'tasks'},
      );
    } else {
      final changed = await sql.write(
        '''UPDATE tasks SET title=?,description=?,color_code=?,icon_code=?,priority_code=?,status_code=?,project_id=?,category_id=?,archived=?,sort_order=?,updated_at_ms=? WHERE id=? AND owner_id=?
        AND archived=? AND (status_code='cancelled')=?''',
        [
          ...values,
          DateTime.now().toUtc().millisecondsSinceEpoch,
          t.id,
          t.userId,
          t.archived ? 1 : 0,
          t.taskStatus == TaskStatus.cancelled ? 1 : 0,
        ],
        {'tasks'},
      );
      // A stale ordinary editor cannot undo cancellation or archival, or
      // perform those transitions without resolving schedules and timers.
      if (changed != 1) throw StateError('Task missing or lifecycle changed.');
    }
    await sql.write(
      'DELETE FROM task_tags WHERE task_id=? AND owner_id=?',
      [t.id, t.userId],
      {'task_tags'},
    );
    for (final tag in t.fixedTagIds) {
      await sql.write(
        'INSERT INTO task_tags(task_id,tag_id,owner_id) VALUES (?,?,?)',
        [t.id, tag, t.userId],
        {'task_tags'},
      );
    }
  }

  /// Writes one validated owned child with the expected parent; stale parent changes are
  /// rejected. Archived children can only be changed by lifecycle commands.
  Future<void> putSubtask(SubtaskEntity s, {required bool create}) async {
    if (s.archived) {
      throw StateError('Restore the subtask before editing.');
    }
    if (s.userId != owner) {
      throw StateError('Subtask belongs to another profile.');
    }
    if (s.title.trim().isEmpty || s.title.length > 100) {
      throw ArgumentError('A subtask title of 1–100 characters is required.');
    }
    s.validate();
    if (create) {
      if (s.status == TaskStatus.cancelled) {
        throw StateError(
          'Use the explicit work lifecycle action after saving.',
        );
      }
      await sql.write(
        'INSERT INTO subtasks(id,owner_id,task_id,title,description,priority_code,status_code,sort_order,created_at_ms,updated_at_ms) VALUES (?,?,?,?,?,?,?,?,?,?)',
        [
          s.id,
          s.userId,
          s.taskId,
          s.title.trim(),
          s.description,
          priorityCode(s.priority),
          statusCode(s.status),
          s.order,
          s.createdAt.millisecondsSinceEpoch,
          s.updatedAt?.millisecondsSinceEpoch,
        ],
        {'subtasks'},
      );
    } else {
      final changed = await sql.write(
        'UPDATE subtasks SET title=?,description=?,priority_code=?,status_code=?,sort_order=?,updated_at_ms=? WHERE id=? AND owner_id=? AND task_id=? AND (status_code=\'cancelled\')=? '
        'AND NOT EXISTS(SELECT 1 FROM subtask_archives a WHERE a.subtask_id=subtasks.id AND a.owner_id=subtasks.owner_id)',
        [
          s.title.trim(),
          s.description,
          priorityCode(s.priority),
          statusCode(s.status),
          s.order,
          DateTime.now().toUtc().millisecondsSinceEpoch,
          s.id,
          s.userId,
          s.taskId,
          s.status == TaskStatus.cancelled ? 1 : 0,
        ],
        {'subtasks'},
      );
      if (changed != 1) {
        throw StateError('Subtask not found or parent changed.');
      }
    }
  }
}
