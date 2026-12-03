import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/tag.dart';
import 'package:zamaan/features/task_center/domain/repositories/tag_repository.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

class DriftTagRepository implements TagRepository {
  DriftTagRepository(this.sql, this.identity);
  final SqlStore sql;
  final CurrentUserProvider identity;
  String get owner {
    if (identity.userId.isEmpty) {
      throw StateError('A local profile is required.');
    }
    return identity.userId;
  }

  Future<List<TagEntity>> _read() async {
    final id = owner;
    final rows = await sql.select(
      'SELECT * FROM tags WHERE owner_id=? ORDER BY sort_order,id',
      [id],
    ).get();

    return rows
        .map(
          (r) => TagEntity(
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
          ),
        )
        .toList();
  }

  void _validate(TagEntity entity) {
    if (entity.userId != owner) {
      throw StateError('Record belongs to another profile.');
    }
    if (entity.title.trim().isEmpty) throw ArgumentError('Title is required.');
    entity.validate();
  }

  @override
  Stream<List<TagEntity>> watch() {
    final profile = owner;
    return sql
        .select('SELECT id FROM tags WHERE owner_id=?', [profile], {'tags'})
        .watch()
        .asyncMap((_) {
          if (profile != owner) throw StateError('Local profile changed.');
          return _read();
        });
  }

  @override
  EResultFuture<List<TagEntity>> get() => sql.attempt(_read);
  @override
  EResultFuture<TagEntity?> getById(String id) => sql.attempt(
    () async => (await _read()).where((e) => e.id == id).firstOrNull,
  );
  @override
  EResultFuture<List<TagEntity>> getByIds(List<String> ids) => sql.attempt(
    () async => (await _read()).where((e) => ids.contains(e.id)).toList(),
  );
  @override
  EResultFuture<String> create(TagEntity entity) => sql.attempt(() async {
    _validate(entity);
    await sql.write(
      'INSERT INTO tags(id,owner_id,title,description,color_code,icon_code,sort_order,created_at_ms,updated_at_ms) VALUES (?,?,?,?,?,?,?,?,?)',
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
      ],
      {'tags'},
    );
    return entity.id;
  });
  @override
  EResultFuture<void> update(TagEntity entity) => sql.attempt(() async {
    _validate(entity);
    if (await sql.write(
          'UPDATE tags SET title=?,description=?,color_code=?,icon_code=?,sort_order=?,updated_at_ms=? WHERE id=? AND owner_id=?',
          [
            entity.title.trim(),
            entity.description,
            entity.colorCode,
            entity.iconCode,
            entity.order,
            DateTime.now().toUtc().millisecondsSinceEpoch,
            entity.id,
            entity.userId,
          ],
          {'tags'},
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
          'SELECT 1 FROM task_tags WHERE tag_id=? AND owner_id=? LIMIT 1',
          [id, profile],
        ).getSingleOrNull();
        if (assigned != null) {
          throw StateError(
            'This tag is assigned to a task. Remove its assignments before deleting it.',
          );
        }
        if (await sql.write(
              'DELETE FROM tags WHERE id=? AND owner_id=?',
              [id, profile],
              {'tags'},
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
