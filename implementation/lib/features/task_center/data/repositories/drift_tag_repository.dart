// Persists reusable owner-scoped labels. Membership lives in task_tags; assigned tags cannot
// be deleted.
//
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/tag.dart';
import 'package:zamaan/features/task_center/domain/repositories/tag_repository.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

import 'checked_organization_write.dart';

/// Persists reusable owner-scoped labels. Membership lives in task_tags; assigned tags
/// cannot be deleted.
class DriftTagRepository implements TagRepository {
  /// Creates DriftTagRepository from its explicit dependencies and values.
  ///
  /// [sql]: Injected SQL/transaction mechanics; business policy remains here.
  /// [identity]: Injected local-profile owner/selection, not remote authentication.
  DriftTagRepository(this.sql, this.identity);

  /// Injected SQL/transaction mechanics; business policy remains here.
  final SqlStore sql;

  /// Injected local-profile owner/selection, not remote authentication.
  final CurrentUserProvider identity;

  /// Selected local-profile identity; throws StateError if none is available.
  String get owner {
    if (identity.userId.isEmpty) {
      throw StateError('A local profile is required.');
    }
    return identity.userId;
  }

  /// Reads owner-scoped rows in stable stored order without generating replacement
  /// identities.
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

  /// Rejects foreign-owner or invalid input before writing. Database constraints remain
  /// the final integrity guard.
  void _validate(TagEntity entity) {
    if (entity.userId != owner) {
      throw StateError('Record belongs to another profile.');
    }
    if (entity.title.trim().isEmpty) throw ArgumentError('Title is required.');
    entity.validate();
  }

  /// Observes owner-scoped changes after commit; subscribers must cancel when no longer
  /// needed.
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

  /// Returns owner-scoped records through the asynchronous success/failure result; an
  /// empty list is valid.
  @override
  EResultFuture<List<TagEntity>> get() => sql.attempt(_read);

  /// Looks up an identity within the owner scope; absence returns null.
  @override
  EResultFuture<TagEntity?> getById(String id) => sql.attempt(
    () async => (await _read()).where((e) => e.id == id).firstOrNull,
  );

  /// Returns existing owner-scoped matches, omitting missing identities.
  @override
  EResultFuture<List<TagEntity>> getByIds(List<String> ids) => sql.attempt(
    () async => (await _read()).where((e) => ids.contains(e.id)).toList(),
  );

  /// Persists a new owned record and returns its identity/payload after success;
  /// validation/constraint failures remain explicit results.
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

  /// Edits an existing owned record; missing/foreign identities fail rather than creating
  /// replacements.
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

  /// Creates an owned record while the original editor is still authorized.
  @override
  EResultFuture<String> createChecked(
    TagEntity entity, {
    required bool Function() current,
  }) => checkedOrganizationWrite(
    sql,
    identity,
    entity.userId,
    current,
    () => organizationResult(create(entity)),
  );

  /// Rejects stale snapshots before updating; keeps the original identity and
  /// runs the existing validation within the same transaction.
  @override
  EResultFuture<void> updateChecked(
    TagEntity expected,
    TagEntity edited, {
    required bool Function() current,
  }) => checkedOrganizationWrite(
    sql,
    identity,
    expected.userId,
    current,
    () async {
      if (expected.id != edited.id ||
          expected.userId != edited.userId ||
          expected.createdAt != edited.createdAt) {
        throw StateError(
          'Organization edit does not match the observed record.',
        );
      }
      await requireOrganizationObservation(expected, getById(expected.id));
      await organizationResult(update(edited));
    },
  );

  /// Deletes only the originally confirmed record, without detaching assignments.
  @override
  EResultFuture<void> deleteChecked(
    TagEntity expected, {
    required bool Function() current,
  }) => checkedOrganizationWrite(
    sql,
    identity,
    expected.userId,
    current,
    () async {
      await requireOrganizationObservation(expected, getById(expected.id));
      await organizationResult(delete(expected.id));
    },
  );

  /// Deletes one identity through the repository restrictions, without silently detaching
  /// history.
  @override
  EResultFuture<void> delete(String id) => deleteBatch([id]);

  /// Deletes atomically; an assigned or missing record aborts all removals in the
  /// transaction.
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

  /// Reports whether the identity exists within this owner scope.
  @override
  EResultFuture<bool> exists(String id) =>
      sql.attempt(() async => (await _read()).any((e) => e.id == id));
}
