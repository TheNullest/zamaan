import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';
import 'package:zamaan/core/di/init_dependencies.dart';
import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/features/auth/domain/repositories/user_repository.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/materialization_window.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_edit.dart';
import 'package:zamaan/features/task_center/domain/usecases/schedule/schedule_edits.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule_repository.dart';
import 'package:zamaan/features/task_center/presentation/calendar/calendar_cubit.dart';
import 'package:zamaan/features/task_center/presentation/calendar/calendar_navigation.dart';
import 'package:zamaan/features/task_center/presentation/calendar/views/calendar_view.dart';
import 'package:zamaan/features/task_center/presentation/organization/organization_cubit.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/occurrence_editor.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/schedule_draft.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/series_editor.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/main.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';

part 'calendar_occurrence_integration_cases.dart';
part 'calendar_series_integration_cases.dart';
part 'skipped_occurrence_integration_cases.dart';

/// Fresh map per profile fixture; read failures are injectable without OS access.
class _Storage implements FlutterSecureStorageWrapper {
  /// Namespaced values stay within this test.
  final values = <String, String>{};

  /// Simulates inaccessible platform preferences until retry.
  bool fail = false;

  /// Reads one profile key or raises the injected platform failure.
  @override
  Future<String?> read(String key) async {
    if (fail) throw StateError('unavailable');
    return values[key];
  }

  /// Records a successful, isolated preference update.
  @override
  Future<void> write({required String key, required String value}) async {
    values[key] = value;
  }
}

/// Optional out-of-tree evidence directory; regular tests produce no files.
const _output = String.fromEnvironment('ZAMAAN_E2_SCREENSHOTS');

/// Loads real glyphs for captures instead of the widget-test square font.
Future<void> _fonts(WidgetTester tester) async {
  if (_output.isEmpty) return;
  await tester.runAsync(() async {
    final bytes = await File(
      "${Platform.environment['WINDIR']}/Fonts/segoeui.ttf",
    ).readAsBytes();
    await (FontLoader(
      'Segoe UI',
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
}

/// Writes the mounted widget's actual pixels, releasing the engine image after encoding.
Future<void> _capture(
  WidgetTester tester,
  GlobalKey surface,
  String name,
) async {
  if (_output.isEmpty) return;
  await tester.runAsync(() async {
    final image =
        await (surface.currentContext!.findRenderObject()!
                as RenderRepaintBoundary)
            .toImage();
    try {
      final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      await Directory(_output).create(recursive: true);
      await File('$_output/$name.png').writeAsBytes(bytes.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

/// Creates an isolated database, local profile and schedule definitions.
/// Leaves calendar worker creation to the caller or production router.
Future<void> _seedCalendar(
  _Storage storage, {
  bool dense = false,
  ZamaanDatabase? database,
}) async {
  // File-backed recovery tests supply a suite-owned temporary database;
  // all existing calendar tests still use independent in-memory storage.
  final db = database ?? ZamaanDatabase(NativeDatabase.memory());
  await init(
    database: db,
    clock: () => DateTime(2030, 1, 2),
    preferenceStorage: storage,
  );
  final user = UserEntity.createLocal(displayName: 'Calendar tester');
  await sl<UserRepository>().createLocalUser(user);
  final repo = sl<ScheduleRepository>();
  for (final (id, title) in [
    ('brief', 'Plan the research brief'),
    ('review', 'Design review'),
    ('handover', 'Night shift handover'),
  ]) {
    await db.customStatement(
      "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES (?,?,?,0,1,'medium','pending',0)",
      [id, user.id, title],
    );
  }
  await db.customStatement(
    "INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms) VALUES ('notes',?,'review','Review interview notes','medium','pending',0)",
    [user.id],
  );
  await db.customStatement(
    "INSERT INTO tags(id,owner_id,title,color_code,icon_code,created_at_ms) VALUES ('quiet',?,'Quiet work',0,1,0)",
    [user.id],
  );
  final anchor = CivilDate(2030, 1, 2);
  const cal = ScheduleCalendar.gregorian;
  for (final (id, target, time) in [
    ('brief', WorkTarget.task('brief'), const ScheduleTime.date()),
    (
      'notes',
      WorkTarget.subtask('notes'),
      ScheduleTime.point(600, ScheduleZoneMode.fixed, timezoneId: 'Etc/UTC'),
    ),
    (
      'review',
      WorkTarget.task('review'),
      ScheduleTime.range(
        minuteOfDay: 570,
        endMinute: 660,
        endsNextDay: false,
        zoneMode: ScheduleZoneMode.fixed,
        timezoneId: 'Etc/UTC',
      ),
    ),
    (
      'handover',
      WorkTarget.task('handover'),
      ScheduleTime.range(
        minuteOfDay: 1080,
        endMinute: 360,
        endsNextDay: true,
        zoneMode: ScheduleZoneMode.fixed,
        timezoneId: 'Etc/UTC',
      ),
    ),
  ]) {
    final rule = dense && id == 'notes'
        ? RecurrenceRule(
            calendar: cal,
            anchor: anchor,
            time: time,
            frequency: RecurrenceFrequency.interval,
            interval: 1,
            intervalUnit: RecurrenceStepUnit.minutes,
            invalidDatePolicy: InvalidDatePolicy.skip,
          )
        : RecurrenceRule(
            calendar: cal,
            anchor: anchor,
            time: time,
            frequency: RecurrenceFrequency.daily,
            interval: 2,
            occurrenceLimit: 5,
            invalidDatePolicy: InvalidDatePolicy.skip,
          );
    (await repo.create(
      id: id,
      target: target,
      rule: rule,
    )).fold((f) => throw StateError(f.message), (_) {});
  }
}

/// Seeds the database before creating the standalone calendar worker.
/// The production router instead creates its own route-owned worker.
Future<CalendarCubit> _setup(_Storage storage, {bool dense = false}) async {
  await _seedCalendar(storage, dense: dense);
  return sl<CalendarCubit>();
}

/// Unmount before closing SQLite and drain Drift's deferred widget-clock cleanup.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  final closed = sl.reset();
  await tester.pumpAndSettle();
  await tester.pump(Duration.zero);
  await closed;
}

/// Renders the real branch without a debug banner; only viewport, scale and
/// brightness vary. The same worker survives every rebuild in the scenario.
Widget _host(
  CalendarCubit cubit,
  GlobalKey key, {
  bool light = false,
  double scale = 1,
  bool rtl = false,
}) {
  final theme = light ? ZamaanDesign.light : ZamaanDesign.dark;
  return RepaintBoundary(
    key: key,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: _output.isEmpty
          ? theme
          : theme.copyWith(
              textTheme: theme.textTheme.apply(fontFamily: 'Segoe UI'),
            ),
      builder: (context, child) => DisplayModeScope(
        preferences: sl<DisplayPreferences>(),
        child: Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
        ),
      ),
      home: CalendarView(
        createCubit: () => cubit,
        createOrganizations: () => sl<OrganizationCubit>(),
        edits: sl<ScheduleEdits>(),
        identity: sl<CurrentUserProvider>(),
      ),
    ),
  );
}

/// Exercises the actual calendar, editor and worker through public controls.
void main() {
  _occurrenceIntegrationCases();
  _seriesIntegrationCases();
  _skippedOccurrenceIntegrationCases();
  testWidgets(
    'Responsive calendar retains selection, labels and committed overlapping rows',
    (tester) async {
      final cubit = await _setup(_Storage());
      final nav = cubit.navigation;
      final prefs = sl<DisplayPreferences>();
      final surface = GlobalKey();
      await _fonts(tester);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      try {
        for (final (device, size) in [
          ('desktop', const Size(1280, 900)),
          ('tablet', const Size(760, 960)),
          ('mobile', const Size(390, 900)),
        ]) {
          tester.view.physicalSize = size;
          for (final mode in DisplayMode.values) {
            await prefs.setMode(mode);
            await tester.pumpWidget(_host(cubit, surface));
            await tester.pumpAndSettle();
            expect(find.text('Plan the research brief'), findsOneWidget);
            expect(
              find.text('month'),
              mode == DisplayMode.advanced ? findsOneWidget : findsNothing,
            );
            expect(tester.takeException(), isNull);
            await _capture(tester, surface, '$device-${mode.name}-dark');
          }
        }
        tester.view.physicalSize = const Size(1280, 900);
        final ordinal = nav.day;
        final snapshot = cubit.state;
        nav.navigate(1);
        expect(identical(cubit.state, snapshot), isTrue);
        nav.today();
        await tester.pumpAndSettle();
        expect(find.text('Review interview notes'), findsOneWidget);
        expect(find.text('All day'), findsOneWidget);
        expect(find.textContaining('2030-01-03'), findsWidgets);
        expect(
          find.bySemanticsLabel('2030-01-02, 4 occurrences'),
          findsOneWidget,
        );
        await tester.tap(find.byTooltip('Sort descending'));
        await tester.pumpAndSettle();
        expect(identical(cubit.state, snapshot), isTrue);
        expect(
          tester.getTopLeft(find.text('Night shift handover')).dy,
          lessThan(tester.getTopLeft(find.text('Plan the research brief')).dy),
        );
        await tester.tap(find.byTooltip('Organization filters'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('All tags').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Quiet work').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Apply filters'));
        await tester.pumpAndSettle();
        expect(find.text('No matching occurrences'), findsOneWidget);
        await tester.tap(find.text('Clear filters'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Next month'));
        await tester.pumpAndSettle();
        expect(nav.selected.coordinate, '2030-02-02');
        await tester.tap(find.text('Today'));
        await tester.pumpAndSettle();
        await nav.display(ScheduleCalendar.jalali, CalendarPage.calendar);
        await tester.pumpWidget(_host(cubit, surface, light: true));
        await tester.pumpAndSettle();
        expect(nav.day, ordinal);
        await _capture(tester, surface, 'desktop-advanced-jalali-light');
        final old = nav.selected;
        await tester.tap(find.byTooltip('Next month'));
        await tester.pumpAndSettle();
        expect(nav.selected.day, old.day);
        expect(nav.selected.month, old.month + 1);
        nav.today();
        for (final p in [
          CalendarPage.day,
          CalendarPage.week,
          CalendarPage.agenda,
        ]) {
          await tester.tap(find.text(p.name));
          await tester.pumpAndSettle();
          expect(nav.visiblePage, p);
          expect(nav.day, ordinal);
          await _capture(tester, surface, 'desktop-${p.name}-jalali-light');
          await tester.tap(find.byTooltip('Next ${p.name}'));
          await tester.pumpAndSettle();
          expect(nav.day, ordinal + (p == CalendarPage.day ? 1 : 7));
          nav.today();
          await tester.pumpAndSettle();
        }
        await prefs.setMode(DisplayMode.simple);
        tester.view.physicalSize = const Size(390, 900);
        await tester.pumpAndSettle();
        expect(nav.day, ordinal);
        expect(nav.visiblePage, CalendarPage.calendar);
        await _capture(tester, surface, 'mobile-simple-jalali-light');
        tester.view.physicalSize = const Size(320, 640);
        await tester.pumpWidget(_host(cubit, surface, scale: 1.8, rtl: true));
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(FocusManager.instance.primaryFocus?.context, isNotNull);
        expect(tester.takeException(), isNull);
      } finally {
        await _close(tester);
      }
    },
  );

  testWidgets('Dense month fails explicitly and recovers a complete lazy day', (
    tester,
  ) async {
    final storage = _Storage()..fail = true;
    final cubit = await _setup(storage, dense: true);
    try {
      await tester.pumpWidget(_host(cubit, GlobalKey()));

      // Explicitly restart the request so the synchronous
      // loading transition can be verified independently
      // of the initial widget mounting and query timing.
      cubit.refresh();

      expect(cubit.state, isA<CalendarLoading>());

      await tester.pumpAndSettle();

      // Verify that the dense month exceeds the existing
      // materialization budget rather than failing for
      // an unrelated repository or persistence error.
      expect(
        cubit.state,
        isA<CalendarFailure>().having(
          (failure) => failure.message,
          'message',
          contains('budget exceeded'),
        ),
      );

      expect(find.text('Calendar unavailable'), findsOneWidget);
      expect(find.text('No occurrences'), findsNothing);
      storage.fail = false;
      await tester.tap(find.text('Reload calendar preference'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reload display mode'));
      await tester.pumpAndSettle();
      expect(cubit.navigation.preferenceError, isNull);
      expect(cubit.navigation.preferences!.error, isNull);

      // Locate the recovery action inside the scrollable calendar workspace.
      final loadSelectedDay = find.text('Load selected day');

      expect(loadSelectedDay, findsOneWidget);

      // Scroll to the action and allow the resulting layout and scroll
      // position to settle before attempting to interact with it.
      await tester.ensureVisible(loadSelectedDay);
      await tester.pumpAndSettle();

      // Verify that the recovery action is genuinely reachable.
      expect(
        loadSelectedDay.hitTestable(),
        findsOneWidget,
        reason: 'The recovery action must be visible and tappable.',
      );

      await tester.tap(loadSelectedDay.hitTestable());
      await tester.pumpAndSettle();

      // Verify successful recovery before accessing committed occurrences.
      // This also produces a meaningful diagnostic if materialization fails.
      final recoveredState = cubit.state;

      expect(
        recoveredState,
        isA<CalendarRows>(),
        reason: recoveredState is CalendarFailure
            ? recoveredState.message
            : 'The selected day must load successfully.',
      );

      final rows = (recoveredState as CalendarRows).rows;

      expect(rows.length, greaterThan(256));
      expect(rows.map((r) => r.id).toSet().length, rows.length);
      expect(
        find.text('Review interview notes').evaluate().length,
        lessThan(30),
      );
      expect(find.text('Calendar unavailable'), findsNothing);
    } finally {
      await _close(tester);
    }
  });
}
