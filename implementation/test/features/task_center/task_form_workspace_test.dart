import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';
import 'package:zamaan/core/di/init_dependencies.dart';
import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/features/auth/domain/repositories/user_repository.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/schedule_draft.dart';
import 'package:zamaan/main.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';

/// Test-local preferences, independent of OS storage.
class _Storage implements FlutterSecureStorageWrapper {
  /// Recorded values for this fixture.
  final values = <String, String>{};

  /// Reads a fixture value.
  @override
  Future<String?> read(String key) async => values[key];

  /// Updates a fixture value.
  @override
  Future<void> write({required String key, required String value}) async {
    values[key] = value;
  }
}

/// Output path for opt-in Flutter widget captures.
const _output = String.fromEnvironment('ZAMAAN_TASK_FORM_CAPTURES');

/// Exercises the routed editor with synthetic task and child records.
void main() {
  testWidgets(
    'saved task and child deadlines use separate bilingual controls',
    (tester) async {
      final db = ZamaanDatabase(NativeDatabase.memory());
      await init(
        database: db,
        preferenceStorage: _Storage(),
        clock: () => DateTime(2030, 1, 3),
      );
      final profile = UserEntity.createLocal(displayName: 'Deadline tester');
      await sl<UserRepository>().createLocalUser(profile);
      try {
        await db.customStatement(
          "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES('task',?,'Parent',0,1,'medium','pending',0)",
          [profile.id],
        );
        await db.customStatement(
          "INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms) VALUES('child',?,'task','Child','medium','pending',0)",
          [profile.id],
        );
        final router = sl<GoRouter>();
        final surface = GlobalKey();
        router.go(RoutePaths.taskFormEdit('task'));
        await tester.binding.setSurfaceSize(const Size(1440, 1000));
        await tester.pumpWidget(_app(router, surface));
        await tester.pumpAndSettle();

        /// Scrolls to actual hit surfaces; neither deadline command saves the draft.
        Future<void> tap(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          expect(finder.hitTestable(), findsOneWidget);
          await tester.tap(finder.hitTestable());
          await tester.pumpAndSettle();
        }

        final task = WorkTarget.task('task');
        final child = WorkTarget.subtask('child');
        await tester.enterText(
          find.byKey(const ValueKey('task-title')),
          'Unsaved parent',
        );
        await tap(find.byKey(ValueKey(('deadline-edit', task))));
        await tester.ensureVisible(
          find.byKey(ValueKey(('deadline-date', task))),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(ValueKey(('deadline-date', task))),
          '2030-01-02',
        );
        await tap(find.byKey(ValueKey(('deadline-save', task))));
        expect(
          find.descendant(
            of: find.byKey(ValueKey(('deadline', task))),
            matching: find.text('Overdue'),
          ),
          findsOneWidget,
        );
        await _revealPlanning(tester, child);
        await tap(find.byKey(ValueKey(('deadline-edit', child))));
        await tap(find.byKey(ValueKey(('deadline-calendar', child))));
        await tap(find.text('Jalali').last);
        await tester.ensureVisible(
          find.byKey(ValueKey(('deadline-date', child))),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(ValueKey(('deadline-date', child))),
          '1408-10-12',
        );
        await tap(find.byKey(ValueKey(('deadline-timed', child))));
        await tester.ensureVisible(
          find.byKey(ValueKey(('deadline-time', child))),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(ValueKey(('deadline-time', child))),
          '08:00',
        );
        await tester.ensureVisible(
          find.byKey(ValueKey(('deadline-zone', child))),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(ValueKey(('deadline-zone', child))),
          'UTC',
        );
        // Disclosure changes are presentation-only. Reopening retains the
        // uncommitted deadline fields on this exact child.
        await tap(find.text('Subtask planning'));
        expect(find.byKey(ValueKey(('deadline-save', child))), findsNothing);
        await tap(find.text('Subtask planning'));
        expect(
          tester
              .widget<EditableText>(
                find.descendant(
                  of: find.byKey(ValueKey(('deadline-time', child))),
                  matching: find.byType(EditableText),
                ),
              )
              .controller
              .text,
          '08:00',
        );
        await tap(find.byKey(ValueKey(('deadline-save', child))));
        expect(
          (await db.customSelect('SELECT * FROM work_deadlines').get()).length,
          2,
        );
        expect(
          (await db.customSelect('SELECT title FROM tasks').getSingle())
              .data
              .values
              .single,
          'Parent',
        );
        await tester.pumpWidget(
          _app(router, surface, locale: const Locale('fa')),
        );
        await tester.pumpAndSettle();
        expect(find.text('مهلت گذشته'), findsWidgets);
        await tap(find.byKey(ValueKey(('deadline-remove', child))));
        await tap(find.text('حذف').last);
        expect(
          (await db.customSelect('SELECT id FROM work_deadlines').getSingle())
              .data
              .values
              .single,
          'task:task',
        );
        expect(tester.takeException(), isNull);
      } finally {
        await tester.binding.setSurfaceSize(null);
        await tester.pumpWidget(const SizedBox.shrink());
        final closed = tester.runAsync(sl.reset);
        await tester.pumpAndSettle();
        await tester.pump(Duration.zero);
        await closed;
      }
    },
  );

  // The actual production route commits only on Save; a child's completion
  // is independent of its parent, and a later reopen keeps child identity.
  testWidgets('task lifecycle actions save and reopen independent records', (
    tester,
  ) async {
    final db = ZamaanDatabase(NativeDatabase.memory());
    await init(database: db, preferenceStorage: _Storage());
    final profile = UserEntity.createLocal(displayName: 'Lifecycle tester');
    await sl<UserRepository>().createLocalUser(profile);
    try {
      await db.customStatement(
        "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Parent',0,1,'medium','pending',0)",
        [profile.id],
      );
      await db.customStatement(
        "INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms) VALUES ('child',?,'task','Child','medium','pending',0)",
        [profile.id],
      );
      final router = sl<GoRouter>();
      router.go(RoutePaths.tasks);
      await tester.binding.setSurfaceSize(const Size(1000, 900));
      await tester.pumpWidget(_app(router, GlobalKey()));
      await tester.pumpAndSettle();
      unawaited(router.push<void>(RoutePaths.taskFormEdit('task')));
      await tester.pumpAndSettle();
      // Create a reusable tag from the task editor. Its membership remains
      // part of the unsaved draft until checked Save commits the task.
      final inlineCreate = find.byKey(const ValueKey('create-task-assignment'));
      await tester.ensureVisible(inlineCreate);
      await tester.tap(inlineCreate);
      await tester.pumpAndSettle();
      await tester.tap(find.text('New tag'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('organization-title')),
        'Priority work',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      final tag = find.widgetWithText(FilterChip, 'Priority work');
      expect(tester.widget<FilterChip>(tag).selected, isTrue);
      expect(
        await db.customSelect('SELECT tag_id FROM task_tags').get(),
        isEmpty,
      );

      await sl<DisplayPreferences>().setMode(DisplayMode.advanced);
      await tester.pumpAndSettle();
      final notes = find.byKey(
        const ValueKey(('subtask-description', 'child')),
      );
      await tester.ensureVisible(notes);
      await tester.enterText(notes, 'Independent child notes');
      await tester.pumpAndSettle();

      final taskAction = find.descendant(
        of: find.byKey(const ValueKey('task-completion-draft')),
        matching: find.byType(TextButton),
      );
      final childAction = find.descendant(
        of: find.byKey(const ValueKey('subtask-completion-child')),
        matching: find.byType(TextButton),
      );
      // Return to the top after notes editing so the lazy list mounts the task action.
      final editorScroll = find
          .descendant(
            of: find.byKey(const PageStorageKey('task-editor-scroll')),
            matching: find.byType(Scrollable),
          )
          .first;
      tester.state<ScrollableState>(editorScroll).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.ensureVisible(taskAction);
      await tester.pumpAndSettle();
      expect(taskAction.hitTestable(), findsOneWidget);
      await tester.tap(taskAction.hitTestable());
      await tester.pumpAndSettle();
      expect(
        (await db
                .customSelect("SELECT status_code FROM tasks WHERE id='task'")
                .getSingle())
            .read<String>('status_code'),
        'pending',
      );
      await tester.scrollUntilVisible(
        childAction,
        180,
        scrollable: editorScroll,
      );
      await tester.pumpAndSettle();
      expect(childAction.hitTestable(), findsOneWidget);
      await tester.tap(childAction.hitTestable());
      await tester.pumpAndSettle();
      expect(
        (await db
                .customSelect(
                  "SELECT status_code FROM subtasks WHERE id='child'",
                )
                .getSingle())
            .read<String>('status_code'),
        'pending',
      );
      await tester.tap(find.text('Save task').hitTestable());
      await tester.pumpAndSettle();
      expect(
        (await db
                .customSelect("SELECT status_code FROM tasks WHERE id='task'")
                .getSingle())
            .read<String>('status_code'),
        'done',
      );
      expect(
        (await db
                .customSelect(
                  "SELECT status_code FROM subtasks WHERE id='child'",
                )
                .getSingle())
            .read<String>('status_code'),
        'done',
      );
      expect(
        (await db.customSelect('SELECT tag_id FROM task_tags').get()).length,
        1,
      );
      expect(
        (await db
                .customSelect(
                  "SELECT description FROM subtasks WHERE id='child'",
                )
                .getSingle())
            .read<String>('description'),
        'Independent child notes',
      );
      unawaited(router.push<void>(RoutePaths.taskFormEdit('task')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(taskAction);
      await tester.pumpAndSettle();
      await tester.tap(taskAction.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save task').hitTestable());
      await tester.pumpAndSettle();
      expect(
        (await db
                .customSelect("SELECT status_code FROM tasks WHERE id='task'")
                .getSingle())
            .read<String>('status_code'),
        'pending',
      );
      expect(
        (await db
                .customSelect(
                  "SELECT status_code FROM subtasks WHERE id='child'",
                )
                .getSingle())
            .read<String>('status_code'),
        'done',
      );
      expect(tester.takeException(), isNull);
    } finally {
      await tester.binding.setSurfaceSize(null);
      await tester.pumpWidget(const SizedBox.shrink());
      final closed = tester.runAsync(sl.reset);
      await tester.pumpAndSettle();
      await tester.pump(Duration.zero);
      await closed;
    }
  });

  testWidgets('task and subtask editor workspace', (tester) async {
    await _loadFonts(tester);
    final db = ZamaanDatabase(NativeDatabase.memory());
    await init(database: db, preferenceStorage: _Storage());
    final profile = UserEntity.createLocal(
      displayName: 'Task workspace tester',
    );
    await sl<UserRepository>().createLocalUser(profile);
    try {
      await db.customStatement(
        "INSERT INTO tasks(id,owner_id,title,description,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Plan the research brief','Review the notes and outline the next round.',0,1,'high','in_progress',0)",
        [profile.id],
      );
      for (final (id, name, status) in [
        ('child', 'Review the interview notes', 'done'),
        ('outline', 'Draft the research outline', 'pending'),
      ]) {
        await db.customStatement(
          "INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms) VALUES (?,?,'task',?,'medium',?,0)",
          [id, profile.id, name, status],
        );
      }
      final surface = GlobalKey();
      final router = sl<GoRouter>();
      router.go(RoutePaths.taskFormEdit('task'));
      final scroll = find
          .descendant(
            of: find.byKey(const PageStorageKey('task-editor-scroll')),
            matching: find.byType(Scrollable),
          )
          .first;

      // A fling has a different destination after resizing the effort card.
      // Reset the actual editor viewport before revealing the next child action.
      void returnToTop() {
        final position = tester.state<ScrollableState>(scroll).position;
        position.jumpTo(position.minScrollExtent);
      }

      for (final (name, size) in [
        ('mobile', const Size(390, 844)),
        ('desktop', const Size(1440, 1000)),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(_app(router, surface));
        await tester.pumpAndSettle();
        await _capture(tester, surface, '$name-task');
        if (name == 'mobile') {
          expect(find.text('Task planning'), findsOneWidget);
        }
        final child = find.byKey(const ValueKey('schedule-subtask-child'));
        if (name == 'mobile') expect(child, findsNothing);
        await _revealPlanning(tester, WorkTarget.subtask('child'));
        await tester.scrollUntilVisible(
          child,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await _capture(tester, surface, '$name-subtask');
        returnToTop();
        await tester.pumpAndSettle();
      }

      // A short viewport recreates the conditions of the Windows report.
      // Reveal the actionable button itself, then compare it with the footer.
      await tester.binding.setSurfaceSize(const Size(800, 540));
      await tester.pumpAndSettle();
      final title = find.byKey(const ValueKey('task-title'));
      await tester.enterText(title, 'Unsaved parent draft');
      final add = find.byKey(
        ValueKey(('add-schedule', WorkTarget.subtask('child'))),
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      returnToTop();
      await tester.pumpAndSettle();
      await _revealPlanning(tester, WorkTarget.subtask('child'));
      await tester.scrollUntilVisible(add, 150, scrollable: scroll);
      await Scrollable.ensureVisible(tester.element(add), alignment: .5);
      await tester.pumpAndSettle();
      expect(add.hitTestable(), findsOneWidget);
      expect(
        tester.getRect(add).bottom,
        lessThan(tester.getRect(find.text('Save task')).top),
      );
      await tester.tap(add.hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Subtask schedule'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey(ScheduleField.date)),
        '2030-04-04',
      );
      await tester.tap(find.text('Save schedule').hitTestable());
      await tester.pumpAndSettle();

      // The child-only schedule becomes visible while the parent title remains
      // an unsaved draft, including after changing mode, locale and width.
      final schedule = find.byKey(const ValueKey('schedule-subtask-child'));
      await tester.scrollUntilVisible(schedule, 150, scrollable: scroll);
      expect(
        find.descendant(
          of: schedule,
          matching: find.textContaining('2030-04-04'),
        ),
        findsOneWidget,
      );
      await sl<DisplayPreferences>().setMode(DisplayMode.advanced);
      await tester.binding.setSurfaceSize(const Size(320, 670));
      await tester.pumpWidget(
        _app(router, surface, locale: const Locale('fa'), scale: 1.5),
      );
      await tester.pumpAndSettle();
      expect(find.text('ویرایش کار'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('ویرایش کار'))),
        TextDirection.rtl,
      );
      await tester.drag(scroll, const Offset(0, 2400));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<EditableText>(
              find.descendant(of: title, matching: find.byType(EditableText)),
            )
            .controller
            .text,
        'Unsaved parent draft',
      );
      // Persian IME Next moves to the description on the compact editor.
      // Sending the framework action exercises the same focus traversal
      // used by a software keyboard without an operating-system IME.
      await Scrollable.ensureVisible(tester.element(title), alignment: .2);
      await tester.pumpAndSettle();
      await tester.tap(title.hitTestable());
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      final description = find.descendant(
        of: find.widgetWithText(TextFormField, 'توضیحات'),
        matching: find.byType(EditableText),
      );
      final englishDraft = tester.widget<EditableText>(description);
      expect(englishDraft.focusNode.hasFocus, isTrue);
      expect(englishDraft.textDirection, TextDirection.ltr);
      // Changing only the draft switches direction without losing focus.
      // The leading digits do not determine the paragraph direction.
      await tester.enterText(description, '۲۰ یادداشت.');
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(description).textDirection,
        TextDirection.rtl,
      );
      expect(
        tester.widget<EditableText>(description).focusNode.hasFocus,
        isTrue,
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _capture(tester, surface, 'mobile-persian-advanced');

      // Removing a child with a committed schedule must roll back both the
      // removal and the parent edit in the same checked Save.
      await tester.binding.setSurfaceSize(const Size(1000, 900));
      await tester.pumpWidget(_app(router, surface));
      await tester.pumpAndSettle();
      final remove = find.byKey(const ValueKey(('remove-subtask', 'child')));
      await tester.scrollUntilVisible(remove, 180, scrollable: scroll);
      await Scrollable.ensureVisible(tester.element(remove), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(remove.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Save task').hitTestable(),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('still has a schedule'), findsOneWidget);
      expect(
        (await db
                .customSelect("SELECT title FROM tasks WHERE id='task'")
                .getSingle())
            .read<String>('title'),
        'Plan the research brief',
      );
      expect(
        (await db
                .customSelect("SELECT id FROM subtasks WHERE id='child'")
                .getSingle())
            .read<String>('id'),
        'child',
      );
    } finally {
      await tester.binding.setSurfaceSize(null);
      await tester.pumpWidget(const SizedBox.shrink());
      final closed = tester.runAsync(sl.reset);
      await tester.pumpAndSettle();
      await tester.pump(Duration.zero);
      await closed;
    }
  });
}

/// Reveals the exact target's planning disclosure before finding its controls.
Future<void> _revealPlanning(WidgetTester tester, WorkTarget target) async {
  final tile = find.byKey(PageStorageKey(('work-planning', target)));
  final scroll = find
      .descendant(
        of: find.byKey(const PageStorageKey('task-editor-scroll')),
        matching: find.byType(Scrollable),
      )
      .first;
  await tester.scrollUntilVisible(tile, 160, scrollable: scroll);
  final toggle = find
      .descendant(of: tile, matching: find.byType(ListTile))
      .first;
  final schedule = find.byKey(
    ValueKey('schedule-${target.kind.name}-${target.id}'),
  );
  if (schedule.evaluate().isNotEmpty) return;
  await tester.ensureVisible(toggle);
  await tester.pumpAndSettle();
  await tester.tap(toggle.hitTestable());
  await tester.pumpAndSettle();
  expect(schedule, findsOneWidget);
}

/// Hosts the production routes with the same theme and preference scope.
Widget _app(
  GoRouter router,
  GlobalKey key, {
  Locale locale = const Locale('en'),
  double scale = 1,
}) {
  final theme = ZamaanDesign.dark;
  return RepaintBoundary(
    key: key,
    child: MaterialApp.router(
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      theme: _output.isEmpty
          ? theme
          : theme.copyWith(
              textTheme: theme.textTheme.apply(fontFamily: 'Segoe UI'),
            ),
      locale: locale,
      supportedLocales: zamaanLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => DisplayModeScope(
        preferences: sl<DisplayPreferences>(),
        child: MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    ),
  );
}

/// Installs system and Material fonts for optional Windows captures.
Future<void> _loadFonts(WidgetTester tester) async {
  if (_output.isEmpty) return;
  await tester.runAsync(() async {
    final font = await File(
      "${Platform.environment['WINDIR']}/Fonts/segoeui.ttf",
    ).readAsBytes();
    await (FontLoader(
      'Segoe UI',
    )..addFont(Future.value(ByteData.sublistView(font)))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
}

/// Saves engine-rendered PNG pixels outside the repository.
Future<void> _capture(
  WidgetTester tester,
  GlobalKey surface,
  String name,
) async {
  if (_output.isEmpty) return;
  await tester.runAsync(() async {
    final boundary =
        surface.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    try {
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      await Directory(_output).create(recursive: true);
      await File('$_output/$name.png').writeAsBytes(png.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}
