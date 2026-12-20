import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';

import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';
import 'package:zamaan/core/di/init_dependencies.dart';
import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/features/auth/domain/repositories/user_repository.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';
import 'package:zamaan/main.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';

/// Isolated preferences for the dashboard profile.
class _Storage implements FlutterSecureStorageWrapper {
  /// In-memory strings owned by the test.
  final values = <String, String>{};

  /// Reads a stored preference.
  @override
  Future<String?> read(String key) async => values[key];

  /// Updates the preference without using platform storage.
  @override
  Future<void> write({required String key, required String value}) async {
    values[key] = value;
  }
}

/// Optional directory outside the repository for rendered evidence.
const _output = String.fromEnvironment('ZAMAAN_DASHBOARD_SCREENSHOTS');

/// Exercises the production route with isolated task, schedule and time data.
void main() {
  testWidgets(
    'dashboard previews committed data and keeps routes usable across layouts',
    (tester) async {
      await _loadCaptureFonts(tester);
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.dark;
      addTearDown(
        tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
      );
      final database = ZamaanDatabase(NativeDatabase.memory());
      final storage = _Storage();
      final start = DateTime(2030, 1, 2, 9);
      var now = start;
      await init(
        database: database,
        clock: () => now,
        monotonicClock: () => now.difference(start),
        preferenceStorage: storage,
      );
      final profile = UserEntity.createLocal(displayName: 'Dashboard tester');
      await sl<UserRepository>().createLocalUser(profile);
      for (final (id, title, status) in [
        ('brief', 'Prepare research brief', 'in_progress'),
        ('review', 'Review design proposals', 'pending'),
        ('notes', 'Organize meeting notes', 'done'),
        ('plan', 'Plan next sprint', 'scheduled'),
      ]) {
        await database.customStatement(
          "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES (?,?,?,0,1,'medium',?,0)",
          [id, profile.id, title, status],
        );
      }
      await database.customStatement(
        "INSERT INTO projects(id,owner_id,title,color_code,icon_code,created_at_ms) VALUES ('research',?,'Research',0,1,0)",
        [profile.id],
      );
      await database.customStatement(
        "INSERT INTO tags(id,owner_id,title,color_code,icon_code,created_at_ms) VALUES ('focus',?,'Focus',0,1,0)",
        [profile.id],
      );
      await database.customStatement(
        "UPDATE tasks SET project_id='research' WHERE id IN ('brief','notes')",
      );
      await database.customStatement(
        "INSERT INTO task_tags(task_id,tag_id,owner_id) VALUES ('brief','focus',?),('review','focus',?)",
        [profile.id, profile.id],
      );
      // Fill the upcoming preview with synthetic placements and leave one
      // additional occurrence reachable through the overflow action.
      for (final (id, day) in [
        ('review', 2),
        ('plan', 4),
        ('notes', 5),
        ('notes', 6),
        ('notes', 7),
        ('brief', 9),
      ]) {
        (await sl<ScheduleRepository>().create(
          id: 'schedule-$id-$day',
          target: WorkTarget.task(id),
          rule: RecurrenceRule(
            calendar: ScheduleCalendar.gregorian,
            anchor: CivilDate(2030, 1, day),
            time: const ScheduleTime.date(),
            frequency: RecurrenceFrequency.daily,
            interval: 1,
            occurrenceLimit: 1,
            invalidDatePolicy: InvalidDatePolicy.skip,
          ),
        )).fold((failure) => throw StateError(failure.message), (_) {});
      }
      final preferences = sl<DisplayPreferences>();
      final router = sl<GoRouter>();
      final key = GlobalKey();
      try {
        router.go(RoutePaths.tasks);

        /// Mounts the production router with the requested viewport, locale,
        /// text scale and theme. Only evidence captures require host fonts.
        Future<void> show(
          double width,
          double height,
          Locale locale, {
          double scale = 1,
          bool dark = true,
        }) async {
          await tester.binding.setSurfaceSize(Size(width, height));
          final theme = dark ? ZamaanDesign.dark : ZamaanDesign.light;
          await tester.pumpWidget(
            RepaintBoundary(
              key: key,
              child: MaterialApp.router(
                routerConfig: router,
                debugShowCheckedModeBanner: false,
                theme: _output.isEmpty
                    ? theme
                    : theme.copyWith(
                        textTheme: theme.textTheme.apply(
                          fontFamily: 'Segoe UI',
                        ),
                      ),
                locale: locale,
                supportedLocales: zamaanLocales,
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                builder: (context, child) => DisplayModeScope(
                  preferences: preferences,
                  child: MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: TextScaler.linear(scale)),
                    child: child!,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        // Confirm counts and both placements on the wide dashboard before
        // navigating or switching to the single-column layout.
        await show(1440, 900, const Locale('en'));
        expect(find.text('Dashboard'), findsOneWidget);
        expect(find.text('Open tasks'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        expect(
          tester
              .widget<LinearProgressIndicator>(
                find.byWidgetPredicate(
                  (widget) =>
                      widget is LinearProgressIndicator &&
                      widget.semanticsLabel == '1 of 4 tasks',
                ),
              )
              .value,
          .25,
        );
        final today = find.text('Today');
        final upcoming = find.text('Upcoming · next 6 days');
        final agendaReview = find.descendant(
          of: find.byType(ListTile),
          matching: find.text('Review design proposals'),
        );
        final agendaSprint = find.descendant(
          of: find.byType(ListTile),
          matching: find.text('Plan next sprint'),
        );
        expect(
          tester.getTopLeft(agendaReview).dy,
          greaterThan(tester.getTopLeft(today).dy),
        );
        expect(
          tester.getTopLeft(agendaReview).dy,
          lessThan(tester.getTopLeft(upcoming).dy),
        );
        expect(
          tester.getTopLeft(agendaSprint).dy,
          greaterThan(tester.getTopLeft(upcoming).dy),
        );
        final more = find.widgetWithText(TextButton, 'View more in Calendar');
        expect(more.hitTestable(), findsOneWidget);
        await tester.tap(more);
        await tester.pumpAndSettle();
        expect(
          router.routeInformationProvider.value.uri.path,
          RoutePaths.calendar,
        );
        router.go(RoutePaths.tasks);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(ListTile),
            matching: find.text('Prepare research brief'),
          ),
          findsNothing,
        );
        await _capture(tester, key, 'desktop');

        await show(390, 844, const Locale('en'));
        expect(today.hitTestable(), findsOneWidget);
        await _capture(tester, key, 'mobile');
        await show(390, 844, const Locale('fa'));
        expect(find.text('داشبورد'), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.text('داشبورد'))),
          TextDirection.rtl,
        );
        expect(find.text('امروز').hitTestable(), findsOneWidget);
        await _capture(tester, key, 'persian-mobile');

        // Exercise large text, narrow constraints, and Advanced disclosure.
        await preferences.setMode(DisplayMode.advanced);
        await show(320, 800, const Locale('fa'), scale: 1.8);
        final task = find.byKey(const ValueKey(('dashboard-task', 'brief')));
        await tester.scrollUntilVisible(
          task,
          240,
          scrollable: find
              .descendant(
                of: find.byKey(const PageStorageKey('tasks-dashboard-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(
          find.descendant(of: task, matching: find.textContaining('میانی')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // Saved task time updates the dashboard through its existing task stream.
        await show(1440, 900, const Locale('en'), dark: false);
        (await sl<TimeTrackingRepository>().recordManual(
          sessionId: 'dashboard-manual',
          target: WorkTarget.task('brief'),
          from: DateTime(2030, 1, 2, 7),
          until: DateTime(2030, 1, 2, 8, 15),
        )).fold((failure) => throw StateError(failure.message), (_) {});
        await tester.pumpAndSettle();
        expect(find.text('1h 15m').hitTestable(), findsOneWidget);
        expect(
          Theme.of(tester.element(find.text('Dashboard'))).brightness,
          Brightness.light,
        );

        // Verify retained timer controls using the same workflow as the task
        // editor. The saved-time metric remains separate from the live counter.
        await show(1440, 900, const Locale('en'));
        await tester.tap(
          find.descendant(of: task, matching: find.byTooltip('Start timer')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Timer running'), findsOneWidget);
        expect(
          find.byTooltip('Pause saved timer').hitTestable(),
          findsOneWidget,
        );
        expect(find.text('1h 15m').hitTestable(), findsOneWidget);
        now = now.add(const Duration(seconds: 43));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('00:00:43').hitTestable(), findsOneWidget);
        await _capture(tester, key, 'desktop-active-timer');
        // A paused timer needs a visible status even with no live counter.
        await tester.tap(find.byTooltip('Pause saved timer').hitTestable());
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: task, matching: find.text('Timer paused')),
          findsOneWidget,
        );
        await tester.tap(find.byTooltip('Stop saved timer').hitTestable());
        await tester.pumpAndSettle();
        expect(find.text('Timer running'), findsNothing);

        // Search narrows the lazy task list while the dashboard totals remain.
        final search = find.byKey(const ValueKey('task-search'));
        await tester.ensureVisible(search);
        await tester.enterText(search, 'RESEARCH brief');
        await tester.pumpAndSettle();
        expect(task, findsOneWidget);
        expect(
          find.byKey(const ValueKey(('dashboard-task', 'notes'))),
          findsNothing,
        );

        // A concurrent metadata change defeats the confirmation's snapshot.
        final action = find.byKey(
          const ValueKey(('task-status-action', 'brief')),
        );
        await tester.ensureVisible(action);
        await tester.tap(action);
        await tester.pumpAndSettle();
        await database.customStatement(
          "UPDATE tasks SET description='Newer notes' WHERE id='brief'",
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Complete'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(
          (await database
                  .customSelect(
                    "SELECT status_code FROM tasks WHERE id='brief'",
                  )
                  .getSingle())
              .read<String>('status_code'),
          'in_progress',
        );
        await tester.tap(find.widgetWithText(TextButton, 'Close'));
        await tester.pumpAndSettle();

        // Restore the fixture metadata so its original stream row is current.
        await database.customStatement(
          "UPDATE tasks SET description=NULL WHERE id='brief'",
        );
        for (final (label, persisted) in [
          ('Complete', 'done'),
          ('Reopen', 'pending'),
        ]) {
          await tester.ensureVisible(action);
          await tester.tap(action);
          await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(FilledButton, label));
          await tester.pumpAndSettle();
          expect(
            (await database
                    .customSelect(
                      "SELECT status_code FROM tasks WHERE id='brief'",
                    )
                    .getSingle())
                .read<String>('status_code'),
            persisted,
          );
        }
        expect(find.text('Task reopened.'), findsOneWidget);
        expect(find.text('Task completed.'), findsNothing);
        await _capture(tester, key, 'desktop-filtered-tasks');
        final reset = find.widgetWithText(TextButton, 'Reset view');
        await tester.ensureVisible(reset);
        await tester.tap(reset);
        await tester.pumpAndSettle();

        // Project and tag filters intersect on stable IDs. The schedule
        // preview still shows the upcoming task from outside the list filter.
        final organization = find.text('Organization filters');
        await tester.ensureVisible(organization);
        await tester.tap(organization);
        await tester.pumpAndSettle();
        for (final (facet, label) in [
          ('project', 'Research'),
          ('tag', 'Focus'),
        ]) {
          final picker = find.byKey(ValueKey('task-filter-$facet'));
          await tester.ensureVisible(picker);
          await tester.tap(picker);
          await tester.pumpAndSettle();
          await tester.tap(find.text(label).last);
          await tester.pumpAndSettle();
        }
        expect(task, findsOneWidget);
        expect(
          find.byKey(const ValueKey(('dashboard-task', 'notes'))),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey(('dashboard-task', 'review'))),
          findsNothing,
        );
        expect(agendaSprint.hitTestable(), findsOneWidget);
        await tester.ensureVisible(reset);
        await tester.tap(reset);
        await tester.tap(organization);
        await tester.pumpAndSettle();

        // Shortcuts stay on the original persistent branches.
        await tester.tap(find.byTooltip('Open calendar').hitTestable());
        await tester.pumpAndSettle();
        expect(router.state.uri.path, RoutePaths.calendar);
        await tester.tap(
          find.byKey(const ValueKey(('home-nav', RoutePaths.tasks))),
        );
        await tester.pumpAndSettle();
        expect(agendaReview.hitTestable(), findsOneWidget);
        await tester.tap(find.text('Time history').hitTestable());
        await tester.pumpAndSettle();
        expect(router.state.uri.path, RoutePaths.history);

        // Render the live bilingual lifecycle review at a short large-text
        // width. The test only dismisses this review; the durable write is
        // covered by the default routed task smoke and SQLite regressions.
        router.go(RoutePaths.tasks);
        await show(390, 844, const Locale('fa'), scale: 1.55);
        final lifecycle = find.byKey(
          ValueKey(('work-lifecycle', WorkTarget.task('review'))),
        );
        final dashboard = find.byKey(
          const PageStorageKey('tasks-dashboard-scroll'),
        );
        final scroll = find
            .descendant(of: dashboard, matching: find.byType(Scrollable))
            .first;
        await tester.scrollUntilVisible(lifecycle, 160, scrollable: scroll);
        await Scrollable.ensureVisible(
          tester.element(lifecycle),
          alignment: .5,
        );
        await tester.pumpAndSettle();
        await tester.tap(lifecycle.hitTestable());
        await tester.pumpAndSettle();
        await tester.tap(find.text('لغو کار'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text('لغو کار'), findsNWidgets(2));
        expect(tester.takeException(), isNull);
        await _capture(tester, key, 'persian-lifecycle-review');
        await tester.tap(find.widgetWithText(TextButton, 'بستن').hitTestable());
        await tester.pumpAndSettle();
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
}

/// Installs readable glyphs for optional Windows evidence captures.
Future<void> _loadCaptureFonts(WidgetTester tester) async {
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

/// Exports actual mounted pixels to the opt-in evidence directory.
Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  if (_output.isEmpty) return;
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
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
