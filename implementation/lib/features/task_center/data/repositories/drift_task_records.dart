import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';
import 'package:zamaan/shared/domain/enums/priority.dart';
import 'package:zamaan/shared/domain/enums/task_status.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

/// Feature-local mapping and writes shared by task/subtask repositories and editor.
class DriftTaskRecords {
  DriftTaskRecords(this.sql, this.identity);
  final SqlStore sql;
  final CurrentUserProvider identity;
  String get owner {
    final id = identity.userId;
    if (id.isEmpty) throw StateError('A local profile is required.');
    return id;
  }

  String statusCode(TaskStatus s) => switch (s) {
    TaskStatus.inProgress => 'in_progress',
    TaskStatus.doneLate => 'done_late',
    _ => s.toString().split('.').last,
  };
  TaskStatus status(String code) =>
      TaskStatus.values.firstWhere((s) => statusCode(s) == code);
  String priorityCode(Priority p) => p.toString().split('.').last;
  DateTime date(int value) =>
      DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);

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
          'SELECT * FROM subtasks WHERE owner_id=? AND ($filter) ORDER BY sort_order,id',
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
            totalSpentTime: Duration(
              milliseconds: totalsBySubtask[r.read<String>('id')] ?? 0,
            ),
            order: r.readNullable<int>('sort_order'),
          ),
        )
        .toList();
  });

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
        '''UPDATE tasks SET title=?,description=?,color_code=?,icon_code=?,priority_code=?,status_code=?,project_id=?,category_id=?,archived=?,sort_order=?,updated_at_ms=? WHERE id=? AND owner_id=?''',
        [
          ...values,
          DateTime.now().toUtc().millisecondsSinceEpoch,
          t.id,
          t.userId,
        ],
        {'tasks'},
      );
      if (changed != 1) throw StateError('Task not found.');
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

  Future<void> putSubtask(SubtaskEntity s, {required bool create}) async {
    if (s.userId != owner) {
      throw StateError('Subtask belongs to another profile.');
    }
    if (s.title.trim().isEmpty || s.title.length > 100) {
      throw ArgumentError('A subtask title of 1–100 characters is required.');
    }
    s.validate();
    if (create) {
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
        'UPDATE subtasks SET title=?,description=?,priority_code=?,status_code=?,sort_order=?,updated_at_ms=? WHERE id=? AND owner_id=? AND task_id=?',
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
        ],
        {'subtasks'},
      );
      if (changed != 1) {
        throw StateError('Subtask not found or parent changed.');
      }
    }
  }
}
