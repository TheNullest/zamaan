// Behavior verification for organization management. Synthetic fixtures isolate rollback,
// mapping, integrity and lifecycle assertions from production data.
//
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/features/task_center/data/repositories/drift_project_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_category_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_tag_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_records.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_subtask_repository.dart';
import 'package:zamaan/features/task_center/domain/entities/project.dart';
import 'package:zamaan/features/task_center/domain/entities/category.dart';
import 'package:zamaan/features/task_center/domain/entities/tag.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';
import 'package:zamaan/features/task_center/presentation/organization/organization_cubit.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/task_form/task_form_cubit.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/task_form/task_form_state.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/base_owned_entity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/enums/enums.dart';
import 'package:zamaan/shared/domain/repositories/base_repository.dart';

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
  // Arrange only synthetic records/connections. Assertions below exercise the
  // named success/failure scenarios; teardown must never remove live user data.
  late ZamaanDatabase db;
  late SqlStore sql;
  late DriftLocalIdentity identity;
  late DriftProjectRepository projects;
  late DriftCategoryRepository categories;
  late DriftTagRepository tags;
  late DriftTaskRepository tasks;

  setUp(() async {
    db = ZamaanDatabase(NativeDatabase.memory());
    await db.initialize();
    sql = SqlStore(db);
    identity = DriftLocalIdentity(sql);
    await identity.createLocalUser(
      UserEntity.createLocal(displayName: 'Local'),
    );
    projects = DriftProjectRepository(sql, identity);
    categories = DriftCategoryRepository(sql, identity);
    tags = DriftTagRepository(sql, identity);
    tasks = DriftTaskRepository(DriftTaskRecords(sql, identity));
  });
  tearDown(() async {
    await identity.dispose();
    await db.close();
  });

  /// Computes entity from the supplied inputs using the explicit implementation below. No
  /// persistence action is implied beyond the explicit body.
  BaseOwnedEntity entity(
    OrganizationKind kind,
    String title, {
    String? owner,
    String? description,
  }) => switch (kind) {
    OrganizationKind.project => ProjectEntity.create(
      userId: owner ?? identity.userId,
      title: title,
      description: description,
      colorCode: 0,
      iconCode: 1,
    ),
    OrganizationKind.category => CategoryEntity.create(
      userId: owner ?? identity.userId,
      title: title,
      description: description,
      colorCode: 0,
      iconCode: 1,
    ),
    OrganizationKind.tag => TagEntity.create(
      userId: owner ?? identity.userId,
      title: title,
      description: description,
      colorCode: 0,
      iconCode: 1,
    ),
  };

  /// Computes renamed from the supplied inputs using the explicit implementation below. No
  /// persistence action is implied beyond the explicit body.
  BaseOwnedEntity renamed(BaseOwnedEntity value) => switch (value) {
    ProjectEntity p => p.copyWith(title: 'Renamed', description: ''),
    CategoryEntity c => c.copyWith(title: 'Renamed', description: ''),
    TagEntity t => t.copyWith(title: 'Renamed', description: ''),
    _ => throw StateError('Unexpected organization record'),
  };

  /// Computes title from the supplied inputs using the explicit implementation below. No
  /// persistence action is implied beyond the explicit body.
  String title(BaseOwnedEntity value) => switch (value) {
    ProjectEntity p => p.title,
    CategoryEntity c => c.title,
    TagEntity t => t.title,
    _ => throw StateError('Unexpected organization record'),
  };

  /// Computes task from the supplied inputs using the explicit implementation below. No
  /// persistence action is implied beyond the explicit body.
  TaskEntity task({
    String? project,
    String? category,
    List<String> tagIds = const [],
  }) => TaskEntity.create(
    userId: identity.userId,
    title: 'Task',
    colorCode: 0,
    iconCode: 1,
    priority: Priority.medium,
    archived: false,
    taskStatus: TaskStatus.pending,
    projectId: project,
    categoryId: category,
    fixedTagIds: tagIds,
  );

  for (final kind in OrganizationKind.values) {
    test(
      '${kind.name}: reactive CRUD, validation and owner isolation',
      () async {
        final BaseRepository<BaseOwnedEntity> repository = switch (kind) {
          OrganizationKind.project => projects,
          OrganizationKind.category => categories,
          OrganizationKind.tag => tags,
        };
        final Stream<List<BaseOwnedEntity>> stream = switch (kind) {
          OrganizationKind.project => projects.watch(),
          OrganizationKind.category => categories.watch(),
          OrganizationKind.tag => tags.watch(),
        };
        final snapshots = <List<BaseOwnedEntity>>[];
        final subscription = stream.listen(snapshots.add);
        addTearDown(subscription.cancel);
        expect(await stream.first, isEmpty);
        expect((await repository.create(entity(kind, ' '))).isLeft(), isTrue);
        expect(
          (await repository.create(
            entity(kind, 'Too long', description: 'x' * 501),
          )).isLeft(),
          isTrue,
        );
        expect(
          (await repository.create(entity(kind, 'Foreign', owner: 'other')))
              .isLeft(),
          isTrue,
        );

        final record = entity(kind, '  Original  ', description: 'Description');
        final created = stream.firstWhere((rows) => rows.length == 1);
        expect((await repository.create(record)).isRight(), isTrue);
        expect(title((await created).single), 'Original');
        final changed = stream.firstWhere(
          (rows) => rows.any((e) => title(e) == 'Renamed'),
        );
        expect((await repository.update(renamed(record))).isRight(), isTrue);
        final saved = (await changed).single;
        expect(saved.id, record.id);
        expect(
          saved.createdAt.millisecondsSinceEpoch,
          record.createdAt.millisecondsSinceEpoch,
        );
        expect(saved.updatedAt, isNotNull);
        expect(saved.description, isEmpty);

        final other = DriftLocalIdentity(sql);
        try {
          // A second identity observes its own explicit selection; no app-level profile switch.
          await db.customStatement(
            "INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES ('other','Other',0)",
          );
          await db.customStatement(
            "UPDATE local_profile_selection SET profile_id='other'",
          );
          await other.load();
          final BaseRepository<BaseOwnedEntity> foreign = switch (kind) {
            OrganizationKind.project => DriftProjectRepository(sql, other),
            OrganizationKind.category => DriftCategoryRepository(sql, other),
            OrganizationKind.tag => DriftTagRepository(sql, other),
          };
          expect(
            (await foreign.get()).getOrElse(
              () => throw StateError('Unexpected repository failure'),
            ),
            isEmpty,
          );
          expect(
            (await foreign.getById(record.id)).getOrElse(
              () => throw StateError('Unexpected repository failure'),
            ),
            isNull,
          );
          expect((await foreign.update(renamed(record))).isLeft(), isTrue);
          expect((await foreign.delete(record.id)).isLeft(), isTrue);
        } finally {
          await other.dispose();
        }
        final removed = stream.firstWhere((rows) => rows.isEmpty);
        expect((await repository.delete(record.id)).isRight(), isTrue);
        expect(await removed, isEmpty);
        expect(
          (await repository.get()).getOrElse(
            () => throw StateError('Unexpected repository failure'),
          ),
          isEmpty,
        );
        expect(
          snapshots.expand((rows) => rows).any((e) => title(e) == ' '),
          isFalse,
        );
      },
    );

    test(
      '${kind.name}: assigned deletion and batch rollback preserve relationships',
      () async {
        final BaseRepository<BaseOwnedEntity> repository = switch (kind) {
          OrganizationKind.project => projects,
          OrganizationKind.category => categories,
          OrganizationKind.tag => tags,
        };
        final linked = entity(kind, 'Linked');
        final unused = entity(kind, 'Unused');
        await repository.create(linked);
        await repository.create(unused);
        final parent = task(
          project: kind == OrganizationKind.project ? linked.id : null,
          category: kind == OrganizationKind.category ? linked.id : null,
          tagIds: kind == OrganizationKind.tag ? [linked.id] : [],
        );
        await tasks.create(parent);
        final result = await repository.deleteBatch([unused.id, linked.id]);
        expect(result.isLeft(), isTrue);
        expect(
          result.fold((f) => f.message, (_) => ''),
          contains('Remove its assignments'),
        );
        expect(
          (await repository.get())
              .getOrElse(
                () => throw StateError('Unexpected repository failure'),
              )
              .length,
          2,
        );
        final saved = (await tasks.getById(
          parent.id,
        )).getOrElse(() => throw StateError('Unexpected repository failure'))!;
        expect(saved.projectId, parent.projectId);
        expect(saved.categoryId, parent.categoryId);
        expect(saved.fixedTagIds, parent.fixedTagIds);
        expect((await repository.delete(unused.id)).isRight(), isTrue);
      },
    );
  }

  test('assignment save is atomic, owner scoped and inherited by subtasks', () async {
    final project =
        entity(OrganizationKind.project, 'Project') as ProjectEntity;
    final category =
        entity(OrganizationKind.category, 'Category') as CategoryEntity;
    final tag = entity(OrganizationKind.tag, 'Tag') as TagEntity;
    await projects.create(project);
    await categories.create(category);
    await tags.create(tag);
    final parent = task(
      project: project.id,
      category: category.id,
      tagIds: [tag.id],
    );
    final child = SubtaskEntity.create(
      userId: identity.userId,
      taskId: parent.id,
      title: 'Child',
      priority: Priority.medium,
      status: TaskStatus.pending,
      totalSpentTime: Duration.zero,
    );
    expect((await tasks.save(parent, [child])).isRight(), isTrue);
    final saved = (await tasks.getById(parent.id))
        .getOrElse(() => throw StateError('Unexpected repository failure'))!;
    await db.customStatement(
      "INSERT INTO local_profiles(id,display_name,created_at_ms) VALUES ('other','Other',0)",
    );
    for (final table in ['projects', 'categories', 'tags']) {
      await db.customStatement(
        "INSERT INTO $table(id,owner_id,title,color_code,icon_code,created_at_ms) VALUES (?,'other','Foreign',0,1,0)",
        ['foreign-$table'],
      );
    }
    final baseline = (await tasks.loadDraft(parent.id))
        .getOrElse(() => throw StateError('Could not load baseline'));
    for (final invalid in [
      saved.copyWith(projectId: 'foreign-projects'),
      saved.copyWith(categoryId: 'foreign-categories'),
      saved.copyWith(fixedTagIds: ['foreign-tags']),
      saved.copyWith(fixedTagIds: [tag.id, 'missing']),
    ]) {
      expect(
        (await tasks.saveChecked(invalid.copyWith(title: 'Rejected'), [
          baseline.subtasks.single.copyWith(title: 'Rejected child'),
        ], expected: baseline)).isLeft(),
        isTrue,
      );
      final unchanged = (await tasks.getById(parent.id))
          .getOrElse(() => throw StateError('Unexpected repository failure'))!;
      expect(unchanged.title, parent.title);
      expect(unchanged.projectId, project.id);
      expect(unchanged.categoryId, category.id);
      expect(unchanged.fixedTagIds, [tag.id]);
    }
    final context = await db
        .customSelect(
          'SELECT t.project_id,t.category_id,s.title FROM subtasks s JOIN tasks t ON s.task_id=t.id',
        )
        .get();
    // Read through the parent, never a duplicated subtask category/project field.
    expect(context.single.read<String>('project_id'), project.id);
    expect(context.single.read<String>('category_id'), category.id);
    expect(context.single.read<String>('title'), 'Child');
    expect(
      (await tasks.saveChecked(
        saved.copyWith(
          clearProjectId: true,
          clearCategoryId: true,
          fixedTagIds: [],
        ),
        baseline.subtasks,
        expected: baseline,
      )).isRight(),
      isTrue,
    );
    final cleared = (await tasks.getById(parent.id))
        .getOrElse(() => throw StateError('Unexpected repository failure'))!;
    expect(cleared.projectId, isNull);
    expect(cleared.categoryId, isNull);
    expect(cleared.fixedTagIds, isEmpty);
    expect((await projects.delete(project.id)).isRight(), isTrue);
    expect((await categories.delete(category.id)).isRight(), isTrue);
    expect((await tags.delete(tag.id)).isRight(), isTrue);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });

  test('organization Cubit observes external writes and rejects concurrent submissions', () async {
    final cubit = OrganizationCubit(
      projects: projects,
      categories: categories,
      tags: tags,
      identity: identity,
    );
    addTearDown(cubit.close);
    await cubit.stream.firstWhere((s) => !s.loading);
    final creating = cubit.saveProject(null, 'Project', '');
    expect(await cubit.saveProject(null, 'Duplicate', ''), isFalse);
    expect(await creating, isTrue);
    if (cubit.state.projects.isEmpty) {
      await cubit.stream.firstWhere((s) => s.projects.isNotEmpty);
    }
    expect(cubit.state.projects.length, 1);
    final project = cubit.state.projects.single;
    final renamed = cubit.stream.firstWhere(
      (s) => s.projects.singleOrNull?.title == 'External',
    );
    await projects.update(project.copyWith(title: 'External'));
    await renamed;
    expect(await cubit.saveCategory(null, '', ''), isFalse);
    expect(cubit.state.saving, isFalse);
    expect(cubit.state.error, contains('Title is required'));
    expect(await cubit.saveCategory(null, 'Valid', ''), isTrue);
    expect(cubit.state.error, isNull);
  });

  // Use real owner-scoped rows and independent writes rather than fake Cubit
  // responses. A stale snapshot must never overwrite or delete the newer row.
  test(
    'checked organization commands reject stale edits and deletes',
    () async {
      final cubit = OrganizationCubit(
        projects: projects,
        categories: categories,
        tags: tags,
        identity: identity,
      );
      addTearDown(cubit.close);
      await cubit.stream.firstWhere((s) => !s.loading);
      for (final kind in OrganizationKind.values) {
        if (kind == OrganizationKind.project) {
          final draft = entity(kind, 'Project') as ProjectEntity;
          expect((await projects.create(draft)).isRight(), isTrue);
          final old = (await projects.getById(draft.id)).getOrElse(() => null)!;
          expect(
            (await projects.update(old.copyWith(title: 'New project')))
                .isRight(),
            isTrue,
          );
          expect(await cubit.saveProject(old, 'Stale', ''), isFalse);
          expect(await cubit.deleteProject(old), isFalse);
          final fresh = (await projects.getById(draft.id))
              .getOrElse(() => null)!;
          expect(fresh.title, 'New project');
          expect(await cubit.saveProject(fresh, 'Fresh project', ''), isTrue);
          final edited = (await projects.getById(draft.id))
              .getOrElse(() => null)!;
          expect(await cubit.deleteProject(edited), isTrue);
        } else if (kind == OrganizationKind.category) {
          final draft = entity(kind, 'Category') as CategoryEntity;
          expect((await categories.create(draft)).isRight(), isTrue);
          final old = (await categories.getById(draft.id))
              .getOrElse(() => null)!;
          expect(
            (await categories.update(old.copyWith(title: 'New category')))
                .isRight(),
            isTrue,
          );
          expect(await cubit.saveCategory(old, 'Stale', ''), isFalse);
          expect(await cubit.deleteCategory(old), isFalse);
          final fresh = (await categories.getById(draft.id))
              .getOrElse(() => null)!;
          expect(fresh.title, 'New category');
          expect(await cubit.saveCategory(fresh, 'Fresh category', ''), isTrue);
          final edited = (await categories.getById(draft.id))
              .getOrElse(() => null)!;
          expect(await cubit.deleteCategory(edited), isTrue);
        } else {
          final draft = entity(kind, 'Tag') as TagEntity;
          expect((await tags.create(draft)).isRight(), isTrue);
          final old = (await tags.getById(draft.id)).getOrElse(() => null)!;
          expect(
            (await tags.update(old.copyWith(title: 'New tag'))).isRight(),
            isTrue,
          );
          expect(await cubit.saveTag(old, 'Stale', ''), isFalse);
          expect(await cubit.deleteTag(old), isFalse);
          final fresh = (await tags.getById(draft.id)).getOrElse(() => null)!;
          expect(fresh.title, 'New tag');
          expect(await cubit.saveTag(fresh, 'Fresh tag', ''), isTrue);
          final edited = (await tags.getById(draft.id)).getOrElse(() => null)!;
          expect(await cubit.deleteTag(edited), isTrue);
        }
        expect(cubit.state.saving, isFalse);
        expect(cubit.state.error, isNull);
      }
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    },
  );

  // The route guard succeeds for the opening checks and fails after a write.
  // The outer transaction must roll back even though the nested result passed.
  test(
    'revocation after organization mutation rolls back create edit and delete',
    () async {
      final draft =
          entity(OrganizationKind.project, 'Retained') as ProjectEntity;
      expect((await projects.create(draft)).isRight(), isTrue);
      final old = (await projects.getById(draft.id)).getOrElse(() => null)!;
      var calls = 0;

      /// Simulates authority loss at the final transaction boundary.
      bool current() => ++calls <= 2;
      final other =
          entity(OrganizationKind.project, 'Not retained') as ProjectEntity;
      expect(
        (await projects.createChecked(other, current: current)).isLeft(),
        isTrue,
      );
      expect((await projects.getById(other.id)).getOrElse(() => null), isNull);
      calls = 0;
      expect(
        (await projects.updateChecked(
          old,
          old.copyWith(title: 'Not applied'),
          current: current,
        )).isLeft(),
        isTrue,
      );
      expect((await projects.getById(old.id)).getOrElse(() => null), old);
      calls = 0;
      expect(
        (await projects.deleteChecked(old, current: current)).isLeft(),
        isTrue,
      );
      expect((await projects.getById(old.id)).getOrElse(() => null), old);
    },
  );

  // A cleared and reselected owner must not revive the stale route or its lists.
  test(
    'organization route remains revoked after same profile returns',
    () async {
      final cubit = OrganizationCubit(
        projects: projects,
        categories: categories,
        tags: tags,
        identity: identity,
      );
      addTearDown(cubit.close);
      await cubit.stream.firstWhere((s) => !s.loading);
      expect(await cubit.saveProject(null, 'Retained project', ''), isTrue);
      if (cubit.state.projects.isEmpty) {
        await cubit.stream.firstWhere((s) => s.projects.isNotEmpty);
      }
      final old = cubit.state.projects.single;
      final profile = identity.currentUser!;
      await identity.setCurrentUser(null);
      expect(cubit.state.revoked, isTrue);
      expect(cubit.state.projects, isEmpty);
      await identity.setCurrentUser(profile);
      await cubit.load();
      expect(await cubit.saveProject(old, 'Rejected', ''), isFalse);
      expect(await cubit.deleteProject(old), isFalse);
      expect(await cubit.saveProject(null, 'Rejected create', ''), isFalse);
      expect(cubit.state.revoked, isTrue);
      expect(
        (await projects.get()).getOrElse(() => []).single.title,
        'Retained project',
      );
    },
  );

  test('task draft retains missing assignment on failure and can explicitly clear it', () async {
    final category =
        entity(OrganizationKind.category, 'Draft category') as CategoryEntity;
    await categories.create(category);
    final cubit = TaskFormCubit(
      tasks: tasks,
      subtasks: DriftSubtaskRepository(DriftTaskRecords(sql, identity)),
      editor: tasks,
      userProvider: identity,
    );
    addTearDown(cubit.close);
    cubit.updateTitle('Draft task');
    cubit.assignCategory(category.id);
    cubit.addSubtask();
    cubit.updateSubtask(0, 'Child');
    await categories.delete(category.id);
    await cubit.saveTask();
    final failed = cubit.state as TaskFormLoaded;
    expect(failed.error, isNotNull);
    expect(failed.task.categoryId, category.id);
    expect(failed.task.title, 'Draft task');
    expect(failed.subtasks.single.title, 'Child');
    expect(
      (await tasks.get()).getOrElse(
        () => throw StateError('Unexpected repository failure'),
      ),
      isEmpty,
    );
    cubit.assignCategory(null);
    await cubit.saveTask();
    expect(cubit.state, isA<TaskFormSuccess>());
    expect(
      (await tasks.get())
          .getOrElse(() => throw StateError('Unexpected repository failure'))
          .single
          .categoryId,
      isNull,
    );
  });

  test('organization streams do not publish rolled back writes', () async {
    final values = <List<ProjectEntity>>[];
    final subscription = projects.watch().listen(values.add);
    addTearDown(subscription.cancel);
    await projects.watch().first;
    await expectLater(
      sql.transaction(() async {
        await projects.create(
          entity(OrganizationKind.project, 'Rolled back') as ProjectEntity,
        );
        throw StateError('Abort');
      }),
      throwsStateError,
    );
    final committed = projects.watch().firstWhere(
      (rows) => rows.any((p) => p.title == 'Committed'),
    );
    await projects.create(
      entity(OrganizationKind.project, 'Committed') as ProjectEntity,
    );
    await committed;
    expect(
      values.expand((rows) => rows).any((p) => p.title == 'Rolled back'),
      isFalse,
    );
  });
}
