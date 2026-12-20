// Behavior verification for organization widgets. Synthetic fixtures isolate rollback,
// mapping, integrity and lifecycle assertions from production data.
//
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/core/di/init_dependencies.dart';
import 'package:zamaan/features/task_center/domain/repositories/project_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/category_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/tag_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/subtask_repository.dart';
import 'package:zamaan/features/task_center/presentation/organization/organization_cubit.dart';
import 'package:zamaan/features/task_center/presentation/organization/organization_view.dart';
import 'package:zamaan/main.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
  // Arrange only synthetic records/connections. Assertions below exercise the
  // named success/failure scenarios; teardown must never remove live user data.
  setUp(() async {
    await init(database: ZamaanDatabase(NativeDatabase.memory()));
    await sl<CurrentUserProvider>().setCurrentUser(
      UserEntity.createLocal(displayName: 'Local'),
    );
  });
  tearDown(() => sl.reset());

  /// Persists the requested draft/command before reporting success; failed writes preserve
  /// existing data.
  Future<void> save(WidgetTester tester, String title) async {
    await tester.enterText(
      find.byKey(const ValueKey('organization-title')),
      title,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
  }

  testWidgets('all organization lists create, edit, validate and delete', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OrganizationView(createCubit: () => sl<OrganizationCubit>()),
      ),
    );
    await tester.pumpAndSettle();
    for (final (kind, label) in [
      ('project', 'Projects'),
      ('category', 'Categories'),
      ('tag', 'Tags'),
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('create-$kind')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Name is required.'), findsOneWidget);
      await save(tester, 'My $kind');
      expect(find.text('My $kind'), findsOneWidget);
      await tester.tap(find.byTooltip('Edit $kind'));
      await tester.pumpAndSettle();
      await save(tester, 'Edited $kind');
      expect(find.text('Edited $kind'), findsOneWidget);
      await tester.tap(find.byTooltip('Delete $kind'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Edited $kind'), findsOneWidget);
      await tester.tap(find.byTooltip('Delete $kind'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Edited $kind'), findsNothing);
    }
    expect((await sl<ProjectRepository>().get()).getOrElse(() => []), isEmpty);
    expect((await sl<CategoryRepository>().get()).getOrElse(() => []), isEmpty);
    expect((await sl<TagRepository>().get()).getOrElse(() => []), isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  // Render the actual organization view at compact RTL and desktop widths,
  // and persist a record using the translated controls.
  testWidgets('organization workspace supports compact Persian and resize', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fa'),
        supportedLocales: const [Locale('en'), Locale('fa')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: OrganizationView(createCubit: () => sl<OrganizationCubit>()),
      ),
    );
    await tester.pumpAndSettle();
    final create = find.byKey(const ValueKey('create-project'));
    expect(Directionality.of(tester.element(create)), TextDirection.rtl);
    expect(create.hitTestable(), findsOneWidget);
    await tester.tap(create);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('organization-title')),
      'پروژه آزمایشی',
    );
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();
    expect(find.text('پروژه آزمایشی'), findsOneWidget);
    // Arabic yeh matches a Persian record across independent tab searches.
    final search = find.byKey(
      const ValueKey(('organization-search', OrganizationKind.project)),
    );
    await tester.enterText(search, 'آزمايشي');
    await tester.pumpAndSettle();
    expect(find.text('پروژه آزمایشی'), findsOneWidget);
    await tester.enterText(search, 'نام دیگر');
    await tester.pumpAndSettle();
    expect(find.text('مورد مطابقی یافت نشد.'), findsOneWidget);
    await tester.tap(find.text('دسته‌ها'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('پروژه‌ها'));
    await tester.pumpAndSettle();
    expect(find.text('مورد مطابقی یافت نشد.'), findsOneWidget);
    await tester.enterText(search, '');
    await tester.pumpAndSettle();
    expect(find.byTooltip('ویرایش پروژه').hitTestable(), findsOneWidget);
    expect(find.byTooltip('حذف پروژه').hitTestable(), findsOneWidget);
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    expect(find.text('پروژه آزمایشی'), findsOneWidget);
    expect(
      (await sl<ProjectRepository>().get()).getOrElse(() => []).single.title,
      'پروژه آزمایشی',
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('failed organization saves retain input for retry', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OrganizationView(createCubit: () => sl<OrganizationCubit>()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('create-project')));
    await tester.pumpAndSettle();
    await sl<ZamaanDatabase>().customStatement(
      '''CREATE TEMP TRIGGER fail_project
      BEFORE INSERT ON projects BEGIN SELECT RAISE(ABORT, 'Injected failure'); END''',
    );
    await save(tester, 'Preserved draft');
    expect(find.text('New project'), findsWidgets);
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('organization-title')),
          )
          .controller!
          .text,
      'Preserved draft',
    );
    expect(
      find.text(
        'The operation conflicts with existing records or relationships.',
      ),
      findsWidgets,
    );
    await sl<ZamaanDatabase>().customStatement('DROP TRIGGER fail_project');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Preserved draft'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  // Two real repository mutations while dialogs are open: retain the user's
  // edit on conflict and never apply a previously confirmed stale deletion.
  testWidgets('stale organization dialogs preserve newer committed data', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OrganizationView(createCubit: () => sl<OrganizationCubit>()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('create-project')));
    await tester.pumpAndSettle();
    await save(tester, 'Original project');
    final repository = sl<ProjectRepository>();
    final original = (await repository.get()).getOrElse(() => []).single;
    await tester.tap(find.byTooltip('Edit project'));
    await tester.pumpAndSettle();
    expect(
      (await repository.update(original.copyWith(title: 'External edit')))
          .isRight(),
      isTrue,
    );
    await tester.pumpAndSettle();
    await save(tester, 'My retained draft');
    expect(find.text('My retained draft'), findsOneWidget);
    expect(find.textContaining('Record changed.'), findsWidgets);
    expect(
      (await repository.get()).getOrElse(() => []).single.title,
      'External edit',
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    final fresh = (await repository.get()).getOrElse(() => []).single;
    await tester.tap(find.byTooltip('Delete project'));
    await tester.pumpAndSettle();
    expect(
      (await repository.update(fresh.copyWith(title: 'Keep this project')))
          .isRight(),
      isTrue,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Keep this project'), findsOneWidget);
    expect(find.byKey(const ValueKey('organization-error')), findsOneWidget);
    expect(
      (await repository.get()).getOrElse(() => []).single.title,
      'Keep this project',
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets(
    'task organization is reactive, survives editing and can be cleared',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('task-title')),
        'Organized task',
      );
      // Simple creation keeps organization optional and preserves the draft.
      final organize = find.text('Organize task');
      expect(find.text('Manage'), findsNothing);
      await tester.ensureVisible(organize);
      await tester.tap(organize);
      await tester.pumpAndSettle();
      // Create options through the nested management route without losing the task draft.
      await tester.tap(find.text('Manage'));
      await tester.pumpAndSettle();
      for (final (kind, label, title) in [
        ('project', 'Projects', 'Work'),
        ('category', 'Categories', 'Learning'),
        ('tag', 'Tags', 'Focus'),
        ('tag', 'Tags', 'Reading'),
      ]) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey('create-$kind')));
        await tester.pumpAndSettle();
        await save(tester, title);
      }
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Organized task'), findsOneWidget);

      /// Computes choose from the supplied inputs using the explicit implementation below.
      /// Await the returned operation before relying on its outcome.
      Future<void> choose(String field, String label) async {
        await tester.ensureVisible(find.byKey(ValueKey('assign-$field')));
        await tester.tap(find.byKey(ValueKey('assign-$field')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      await choose('project', 'Work');
      await choose('category', 'Learning');
      for (final title in ['Focus', 'Reading']) {
        await tester.ensureVisible(find.text(title));
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text('Add subtask'));
      await tester.tap(find.text('Add subtask'));
      await tester.pumpAndSettle();
      // An overlength child title fails before either record is persisted.
      final childTitle = find.widgetWithText(TextFormField, 'Subtask title');
      await tester.enterText(childTitle, List.filled(101, 'x').join());
      await tester.tap(find.text('Save task'));
      await tester.pumpAndSettle();
      expect(find.text('Use 1–100 characters.'), findsOneWidget);
      expect((await sl<TaskRepository>().get()).getOrElse(() => []), isEmpty);
      await tester.enterText(childTitle, 'Child');
      await tester.ensureVisible(find.text('Save task'));
      await tester.tap(find.text('Save task'));
      await tester.pumpAndSettle();
      final original = (await sl<TaskRepository>().get())
          .getOrElse(() => [])
          .single;
      final project = (await sl<ProjectRepository>().get())
          .getOrElse(() => [])
          .single;
      final category = (await sl<CategoryRepository>().get())
          .getOrElse(() => [])
          .single;
      final tags = (await sl<TagRepository>().get()).getOrElse(() => []);
      expect(original.projectId, project.id);
      expect(original.categoryId, category.id);
      expect(original.fixedTagIds.toSet(), tags.map((t) => t.id).toSet());
      final child = (await sl<SubtaskRepository>().getByTaskId(original.id))
          .getOrElse(() => [])
          .single;
      expect(child.title, 'Child');
      // Simulate a retained title outside the current write limit. Saving
      // parent organization should leave the unchanged child eligible to read.
      final retainedTitle = List.filled(101, 'y').join();
      await sl<ZamaanDatabase>().customStatement(
        'UPDATE subtasks SET title = ? WHERE id = ?',
        [retainedTitle, child.id],
      );
      // The routed task list is lazy beneath the mobile agenda and filters.
      final organized = find.text('Organized task');
      await tester.scrollUntilVisible(
        organized,
        180,
        scrollable: find
            .descendant(
              of: find.byKey(const PageStorageKey('tasks-dashboard-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await Scrollable.ensureVisible(tester.element(organized), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(organized.hitTestable());
      await tester.pumpAndSettle();
      // Rename while the task draft is open; selections retain IDs and refresh labels.
      await sl<ProjectRepository>().update(
        project.copyWith(title: 'Renamed work'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Renamed work'), findsOneWidget);
      expect(
        tester
            .widget<DropdownButton<String>>(
              find.byKey(const ValueKey('assign-project')),
            )
            .value,
        project.id,
      );
      // The responsive layout can place Organization below the task tools.
      final manage = find.text('Manage');
      await tester.ensureVisible(manage);
      await tester.pumpAndSettle();
      expect(manage.hitTestable(), findsOneWidget);
      await tester.tap(manage.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete project'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Remove its assignments'), findsOneWidget);
      expect(find.text('Renamed work'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await choose('project', 'No project');
      await choose('category', 'No category');
      for (final title in ['Focus', 'Reading']) {
        await tester.ensureVisible(find.text(title));
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text('Save task'));
      await tester.tap(find.text('Save task'));
      await tester.pumpAndSettle();
      final cleared = (await sl<TaskRepository>().get())
          .getOrElse(() => [])
          .single;
      expect(cleared.projectId, isNull);
      expect(cleared.categoryId, isNull);
      expect(cleared.fixedTagIds, isEmpty);
      expect(
        (await sl<SubtaskRepository>().getByTaskId(original.id))
            .getOrElse(() => [])
            .single
            .title,
        retainedTitle,
      );
      expect(
        (await sl<ProjectRepository>().delete(project.id)).isRight(),
        isTrue,
      );
      expect(
        (await sl<CategoryRepository>().delete(category.id)).isRight(),
        isTrue,
      );
      for (final tag in tags) {
        expect((await sl<TagRepository>().delete(tag.id)).isRight(), isTrue);
      }
      // Verify the tab composition also resolves the production organization factory.
      sl<GoRouter>().go(RoutePaths.projects);
      await tester.pumpAndSettle();
      expect(find.text('No projects yet.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}
