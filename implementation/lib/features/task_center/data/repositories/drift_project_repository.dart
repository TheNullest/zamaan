import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/project.dart';
import 'package:zamaan/features/task_center/domain/repositories/project_repository.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

class DriftProjectRepository implements ProjectRepository {
  DriftProjectRepository(this.sql, this.identity);
  final SqlStore sql;
  final CurrentUserProvider identity;
  String get owner {
    if (identity.userId.isEmpty) {
      throw StateError('A local profile is required.');
    }
    return identity.userId;
  }

  Future<List<ProjectEntity>> _read() async {
    final id = owner;
    final rows = await sql.select(
      'SELECT * FROM projects WHERE owner_id=? ORDER BY sort_order,id',
      [id],
    ).get();
    return rows
        .map(
          (r) => ProjectEntity(
            id: r.read<String>('id'),
            userId: id,
            title: r.read<String>('title'),
            description: r.readNullable<String>('description'),
            colorCode: r.read<int>('color_code'),
            iconCode: r.read<int>('icon_code'),
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              r.read<int>('created_at_ms'),
              isUtc: true,
            ),
            updatedAt: r.readNullable<int>('updated_at_ms') == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(
                    r.read<int>('updated_at_ms'),
                    isUtc: true,
                  ),
            order: r.readNullable<int>('sort_order'),
            archived: r.read<int>('archived') == 1,
          ),
        )
        .toList();
  }

  void _validate(ProjectEntity entity) {
    if (entity.userId != owner) {
      throw StateError('Record belongs to another profile.');
    }
    if (entity.title.trim().isEmpty) throw ArgumentError('Title is required.');
    entity.validate();
  }

  @override
  Stream<List<ProjectEntity>> watch() {
    final profile = owner;
    return sql
        .select(
          'SELECT id FROM projects WHERE owner_id=?',
          [profile],
          {'projects'},
        )
        .watch()
        .asyncMap((_) {
          if (profile != owner) throw StateError('Local profile changed.');
          return _read();
        });
  }

  @override
  EResultFuture<List<ProjectEntity>> get() => sql.attempt(_read);
  @override
  EResultFuture<ProjectEntity?> getById(String id) => sql.attempt(
    () async => (await _read()).where((e) => e.id == id).firstOrNull,
  );
  @override
  EResultFuture<List<ProjectEntity>> getByIds(List<String> ids) => sql.attempt(
    () async => (await _read()).where((e) => ids.contains(e.id)).toList(),
  );
  @override
  EResultFuture<String> create(ProjectEntity entity) => sql.attempt(() async {
    _validate(entity);
    await sql.write(
      'INSERT INTO projects(id,owner_id,title,description,color_code,icon_code,sort_order,created_at_ms,updated_at_ms,archived) VALUES (?,?,?,?,?,?,?,?,?,?)',
      [
        entity.id,
        entity.userId,
        entity.title.trim(),
        entity.description,
        entity.colorCode,
        entity.iconCode,
        entity.order,
        entity.createdAt.millisecondsSinceEpoch,
        entity.updatedAt?.millisecondsSinceEpoch,
        entity.archived ? 1 : 0,
      ],
      {'projects'},
    );
    return entity.id;
  });
  @override
  EResultFuture<void> update(ProjectEntity entity) => sql.attempt(() async {
    _validate(entity);
    if (await sql.write(
          'UPDATE projects SET title=?,description=?,color_code=?,icon_code=?,sort_order=?,updated_at_ms=?,archived=? WHERE id=? AND owner_id=?',
          [
            entity.title.trim(),
            entity.description,
            entity.colorCode,
            entity.iconCode,
            entity.order,
            DateTime.now().toUtc().millisecondsSinceEpoch,
            entity.archived ? 1 : 0,
            entity.id,
            entity.userId,
          ],
          {'projects'},
        ) !=
        1) {
      throw StateError('Record not found.');
    }
  });
  @override
  EResultFuture<void> delete(String id) => deleteBatch([id]);
  @override
  EResultFuture<void> deleteBatch(List<String> ids) => sql.attempt(
    () => sql.transaction(() async {
      final profile = owner;
      for (final id in ids) {
        final assigned = await sql.select(
          'SELECT 1 FROM tasks WHERE project_id=? AND owner_id=? LIMIT 1',
          [id, profile],
        ).getSingleOrNull();
        if (assigned != null) {
          throw StateError(
            'This project is assigned to a task. Remove its assignments before deleting it.',
          );
        }
        if (await sql.write(
              'DELETE FROM projects WHERE id=? AND owner_id=?',
              [id, profile],
              {'projects'},
            ) !=
            1) {
          throw StateError('Record not found.');
        }
      }
    }),
  );
  @override
  EResultFuture<bool> exists(String id) =>
      sql.attempt(() async => (await _read()).any((e) => e.id == id));
}
