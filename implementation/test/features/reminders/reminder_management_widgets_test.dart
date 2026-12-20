// Exercises the real schedule and calendar routes on synthetic SQLite data.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';
import 'package:zamaan/core/di/init_dependencies.dart';
import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/auth/domain/repositories/user_repository.dart';
import 'package:zamaan/features/reminders/application/reminder_contracts.dart';
import 'package:zamaan/features/reminders/application/reminder_cubit.dart';
import 'package:zamaan/features/reminders/domain/reminder_intent.dart';
import 'package:zamaan/features/reminders/presentation/reminder_text.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_edit.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule_repository.dart';
import 'package:zamaan/main.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';

/// Synthetic key/value preferences with no platform or live storage calls.
final class _Preferences implements FlutterSecureStorageWrapper {
  /// Stores profile-local operations for the lifetime of a single test.
  final _values = <String, String>{};

  /// Reads one profile-local presentation preference.
  @override
  Future<String?> read(String key) async => _values[key];

  /// Persists one preference in the test fixture.
  @override
  Future<void> write({required String key, required String value}) async =>
      _values[key] = value;
}

/// Records explicit permission actions during widget tests without native UI.
final class _Device implements ReminderGateway, ReminderSettingsGateway {
  /// Current capability sampled by the application worker and status display.
  ReminderCapability current = ReminderCapability.unsupported;

  /// A test can model a failing platform operation without losing intent.
  bool rejectSchedule = false;

  /// Platform requests accepted by this fake over its lifetime.
  final _pending = <int, String>{};

  /// User-initiated actions, kept separate from passive capability reads.
  final actions = <String>[];

  /// Returns the current mock capability without prompting.
  @override
  Future<ReminderCapability> capability() async => current;

  /// Models the ordinary permission being granted by the user.
  @override
  Future<void> requestNotifications() async {
    actions.add('notifications');
    current = ReminderCapability.approximate;
  }

  /// Models exact permissions becoming available.
  @override
  Future<void> requestExactAlarms() async {
    actions.add('exact');
    current = ReminderCapability.exact;
  }

  /// Records a user-requested system settings launch without changing permissions.
  @override
  Future<void> openNotificationSettings() async => actions.add('settings');

  /// Returns a copy of the pending OS-request cache.
  @override
  Future<Map<int, String>> pending() async => Map.of(_pending);

  /// Acknowledges an installation or simulates a platform exception.
  @override
  Future<void> schedule(
    int id,
    DateTime instant,
    ReminderPrecision precision,
    String fingerprint,
  ) async {
    if (rejectSchedule) throw StateError('Mock scheduling failure.');
    _pending[id] = fingerprint;
  }

  /// Discards an acknowledged request from the mock pending cache.
  @override
  Future<void> cancel(int id) async => _pending.remove(id);
}

/// Stable synthetic target shared by the composed routes in each case.
final _target = WorkTarget.task('task');

/// Device civil context of the seeded schedule and all runtime previews.
final _now = DateTime.utc(2030, 1, 2, 8);

/// Fails immediately if a fixture write or committed command returns Left.
T _right<T>(EResult<T> result) =>
    result.fold((failure) => throw failure, (value) => value);

/// Starts the actual composition root with a fresh database and mock device.
Future<void> _seed(_Device device) async {
  // Deferred stream eviction would otherwise outlive the widget test clock.
  final database = ZamaanDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
  await init(
    database: database,
    clock: () => _now,
    preferenceStorage: _Preferences(),
    reminderGateway: device,
  );
  addTearDown(() => sl.reset());
  _right(
    await sl<UserRepository>().createLocalUser(
      UserEntity.createLocal(displayName: 'Reminder profile'),
    ),
  );
  await database.customStatement(
    """INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms)
       VALUES ('task',?,'Read and review',0,1,'medium','pending',0)""",
    [sl<CurrentUserProvider>().userId],
  );
}

/// Installs a synthetic Gregorian range before opening the calendar.
Future<ScheduleDefinition> _seedRange() async {
  final schedules = sl<ScheduleRepository>();
  final schedule = _right(
    await schedules.create(
      id: 'range',
      target: _target,
      rule: RecurrenceRule.once(
        calendar: ScheduleCalendar.gregorian,
        anchor: CivilDate(2030, 1, 2),
        time: ScheduleTime.range(
          minuteOfDay: 540,
          endMinute: 600,
          endsNextDay: false,
          zoneMode: ScheduleZoneMode.fixed,
          timezoneId: 'UTC',
        ),
      ),
    ),
  );
  _right(
    await sl<ReminderRepository>().replaceDefaults(schedule, [
      ReminderDefinition(ReminderTrigger.atEnd),
    ], expected: const []),
  );
  return schedule;
}

/// Runs actual localized widgets at a representative width. [withStartup]
/// exercises the production outer navigator around the initialized workspace.
Future<GlobalKey> _open(
  WidgetTester tester,
  String route,
  Size size,
  Locale locale, {
  bool withStartup = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.binding.platformDispatcher.localesTestValue = [locale];
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
  final capture = Platform.environment['ZAMAAN_REMINDER_UI_EVIDENCE'] != null;
  final textFont = capture
      ? Platform.environment['ZAMAAN_REMINDER_EVIDENCE_TEXT_FONT']
      : null;
  if (capture) {
    await tester.runAsync(() async {
      for (final (family, key) in [
        ('EvidenceText', 'ZAMAAN_REMINDER_EVIDENCE_TEXT_FONT'),
        ('MaterialIcons', 'ZAMAAN_REMINDER_EVIDENCE_ICON_FONT'),
      ]) {
        if (Platform.environment[key] case final path?) {
          final bytes = await File(path).readAsBytes();
          final loader = FontLoader(family)
            ..addFont(Future.value(ByteData.sublistView(bytes)));
          await loader.load();
        }
      }
    });
  }
  sl<GoRouter>().go(route);
  sl<ReminderCubit>().start();
  final frame = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: frame,
      child: withStartup
          ? ZamaanStartup(initialize: () async {}, locale: locale)
          : textFont == null
          ? const MyApp()
          : Builder(
              builder: (context) {
                // Reuse the production router and inherited scopes. The only capture
                // substitution is a readable font in place of the test engine's Ahem.
                final app = const MyApp().build(context) as MaterialApp;
                final theme = app.theme!;
                return MaterialApp.router(
                  debugShowCheckedModeBanner: false,
                  routerConfig: app.routerConfig,
                  builder: app.builder,
                  supportedLocales: app.supportedLocales,
                  localizationsDelegates: app.localizationsDelegates,
                  theme: theme.copyWith(
                    textTheme: theme.textTheme.apply(
                      fontFamily: 'EvidenceText',
                    ),
                    primaryTextTheme: theme.primaryTextTheme.apply(
                      fontFamily: 'EvidenceText',
                    ),
                  ),
                );
              },
            ),
    ),
  );
  await tester.pumpAndSettle();
  return frame;
}

/// Optionally writes rendered widget evidence to an explicitly supplied,
/// disposable directory outside the source tree.
Future<void> _capture(WidgetTester tester, GlobalKey frame, String name) async {
  final directory = Platform.environment['ZAMAAN_REMINDER_UI_EVIDENCE'];
  if (directory == null) return;
  await tester.runAsync(() async {
    final boundary =
        frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory(directory).create(recursive: true);
      await File('$directory/$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

/// Taps a rendered control after positioning it within the scrolling editor.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder.hitTestable());
  await tester.pumpAndSettle();
}

/// Unmounts consumers before the real-zone teardown closes the Drift graph.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
}

/// Covers real editor entry points, committed configuration and capability UX.
void main() {
  testWidgets(
    'English mobile schedule adds, edits and removes a zoned reminder',
    (tester) async {
      final device = _Device();
      await _seed(device);
      try {
        final frame = await _open(
          tester,
          RoutePaths.taskFormEdit('task'),
          const Size(390, 844),
          const Locale('en'),
        );
        // The compact Simple editor opens planning on demand. Reminder
        // configuration remains reachable through the exact task's schedule.
        expect(find.text('Add schedule'), findsNothing);
        final planning = find.text('Task planning');
        await tester.scrollUntilVisible(
          planning,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        await _tap(tester, planning);
        await _tap(tester, find.text('Add schedule'));
        await _tap(tester, find.text(ReminderText.add.english));
        await _tap(tester, find.text(ReminderText.apply.english));
        expect(find.text(ReminderText.invalidZone.english), findsOneWidget);
        await _tap(tester, find.text(ReminderText.chooseTime.english));
        await _tap(tester, find.text('OK'));
        await tester.enterText(
          find.widgetWithText(TextField, ReminderText.timezone.english),
          'Asia/Tehran',
        );
        await _tap(tester, find.text(ReminderText.apply.english));
        expect(find.textContaining('Asia/Tehran'), findsOneWidget);
        expect(
          Directionality.of(
            tester.element(find.text(ReminderText.reminders.english)),
          ),
          TextDirection.ltr,
        );
        await _capture(tester, frame, 'schedule-reminders-en-mobile');
        await _tap(tester, find.text('Save schedule'));
        final schedule = _right(
          await sl<ScheduleRepository>().forTarget(_target),
        ).single;
        final repository = sl<ReminderRepository>();
        expect(
          _right(await repository.defaults(schedule)).single.zone,
          'Asia/Tehran',
        );

        await _tap(tester, find.byTooltip('Edit schedule'));
        await _tap(tester, find.byTooltip(ReminderText.edit.english));
        await tester.enterText(
          find.widgetWithText(TextField, ReminderText.timezone.english),
          'UTC',
        );
        await _tap(tester, find.text(ReminderText.apply.english));
        await _tap(tester, find.text(ReminderText.add.english));
        await _tap(tester, find.text(ReminderText.chooseTime.english));
        await _tap(tester, find.text('OK'));
        await tester.enterText(
          find.widgetWithText(TextField, ReminderText.timezone.english),
          'UTC',
        );
        await _tap(tester, find.text(ReminderText.apply.english));
        expect(find.text(ReminderText.duplicate.english), findsOneWidget);
        // Correct the duplicate in the same form and persist both definitions.
        await tester.enterText(
          find.widgetWithText(TextField, ReminderText.timezone.english),
          'Asia/Tehran',
        );
        await _tap(tester, find.text(ReminderText.apply.english));
        await _tap(tester, find.text('Save schedule'));
        expect(
          _right(await repository.defaults(schedule)).map((item) => item.zone),
          unorderedEquals(['UTC', 'Asia/Tehran']),
        );

        await _tap(tester, find.byTooltip('Edit schedule'));
        final remove = find.byTooltip(ReminderText.remove.english);
        expect(
          tester.getSize(remove.first).shortestSide,
          greaterThanOrEqualTo(48),
        );
        await _tap(tester, remove.first);
        await _tap(tester, remove);
        await _tap(tester, find.text('Save schedule'));
        expect(_right(await repository.defaults(schedule)), isEmpty);
        expect(device.actions, isEmpty);
        expect(tester.takeException(), isNull);
      } finally {
        await _close(tester);
      }
    },
  );

  testWidgets(
    'Persian desktop calendar shows inherited, disabled and custom Jalali previews',
    (tester) async {
      final device = _Device()..current = ReminderCapability.permissionBlocked;
      await _seed(device);
      try {
        final schedule = await _seedRange();
        await sl<DisplayPreferences>().setMode(DisplayMode.advanced);
        final frame = await _open(
          tester,
          RoutePaths.calendar,
          const Size(1280, 900),
          const Locale('fa'),
          withStartup: true,
        );
        // The redesigned toolbar uses the interface locale, independently
        // of the calendar selected for the displayed civil date.
        await _tap(tester, find.byTooltip('نوع تقویم'));
        await _tap(
          tester,
          find.widgetWithText(PopupMenuItem<ScheduleCalendar>, 'جلالی'),
        );
        final inherited = find.text(ReminderText.inherited.persian);
        expect(inherited, findsOneWidget);
        expect(Directionality.of(tester.element(inherited)), TextDirection.rtl);
        await _tap(tester, inherited);
        final calculated = find.textContaining(ReminderText.calculated.persian);
        expect(calculated, findsOneWidget);
        // The visible Jalali date is localized. The rule and trigger retain UTC authority.
        final jalali = ScheduleCalendar.jalali
            .dateFromDayNumber(
              CivilDate(2030, 1, 2).dayNumber(ScheduleCalendar.gregorian),
            )
            .coordinate
            .replaceAllMapped(
              RegExp(r'[0-9]'),
              (m) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)],
            );
        final preview = tester.widget<Text>(calculated).data!;
        expect(preview, contains(jalali));
        expect(preview, contains('UTC'));
        expect(find.text(ReminderText.refresh.persian), findsOneWidget);
        expect(find.text(ReminderText.blocked.persian), findsOneWidget);
        await tester.ensureVisible(
          find.textContaining(ReminderText.effectiveDate.persian),
        );
        await tester.pumpAndSettle();
        await _capture(tester, frame, 'occurrence-reminders-fa-desktop');
        expect(device.actions, isEmpty);

        await _tap(tester, find.text(ReminderText.inherit.persian));
        await _tap(tester, find.text(ReminderText.disable.persian).last);
        await _tap(tester, find.text(ReminderText.save.persian));
        expect(find.text(ReminderText.saved.persian), findsOneWidget);
        expect(calculated, findsNothing);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await _tap(tester, find.text(ReminderText.disabled.persian));

        await _tap(tester, find.text(ReminderText.disable.persian));
        await _tap(tester, find.text(ReminderText.replace.persian).last);
        expect(
          find.text(ReminderText.needsReplacement.persian),
          findsOneWidget,
        );
        await _tap(tester, find.text(ReminderText.add.persian));
        await _tap(tester, find.text(ReminderText.atStart.persian));
        await _tap(tester, find.text(ReminderText.beforeEnd.persian).last);
        await tester.enterText(
          find.widgetWithText(TextField, ReminderText.minutes.persian),
          '۱۵',
        );
        await _tap(tester, find.text(ReminderText.apply.persian));
        await _tap(tester, find.text(ReminderText.save.persian));
        expect(calculated, findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text(ReminderText.customized.persian), findsOneWidget);

        // Move the persisted placement through scheduling, then reopen its
        // exact row to calculate the existing override from the new end.
        final schedules = sl<ScheduleRepository>();
        final row = await sl<ZamaanDatabase>()
            .customSelect(
              "SELECT id FROM scheduled_occurrences WHERE schedule_id='range' AND retired=0",
            )
            .getSingle();
        final observed = _right(
          await schedules.occurrenceForEdit(schedule, row.read<String>('id')),
        );
        final moved = _right(
          await schedules.editOccurrence(
            observed,
            OccurrenceEditAction.move,
            destination: ScheduleDestination(
              calendar: ScheduleCalendar.gregorian,
              date: CivilDate(2030, 1, 2),
              time: ScheduleTime.range(
                minuteOfDay: 690,
                endMinute: 750,
                endsNextDay: false,
                zoneMode: ScheduleZoneMode.fixed,
                timezoneId: 'UTC',
              ),
            ),
          ),
        );
        expect(moved.occurrence.id, observed.occurrence.id);
        await tester.pumpAndSettle();
        await _tap(tester, find.text(ReminderText.customized.persian));
        final context = tester.element(calculated);
        expect(
          tester.widget<Text>(calculated).data,
          contains(const TimeOfDay(hour: 12, minute: 15).format(context)),
        );
        await _tap(tester, find.text(ReminderText.replace.persian));
        await _tap(tester, find.text(ReminderText.inherit.persian).last);
        await _tap(tester, find.text(ReminderText.save.persian));
        expect(
          tester.widget<Text>(calculated).data,
          contains(
            const TimeOfDay(
              hour: 12,
              minute: 30,
            ).format(tester.element(calculated)),
          ),
        );
        expect(
          _right(await sl<ReminderRepository>().defaults(schedule))
              .single
              .trigger,
          ReminderTrigger.atEnd,
        );
        // Enlarged text and a compact resize keep the same RTL preview
        // available in the scrollable production route.
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpAndSettle();
        await tester.ensureVisible(calculated);
        await tester.pumpAndSettle();
        expect(calculated.hitTestable(), findsOneWidget);
        expect(device.actions, isEmpty);
        expect(tester.takeException(), isNull);
      } finally {
        await _close(tester);
      }
    },
  );

  testWidgets(
    'permission actions are explicit and failures leave committed intent',
    (tester) async {
      final device = _Device()..current = ReminderCapability.permissionBlocked;
      await _seed(device);
      try {
        final schedule = await _seedRange();
        await _open(
          tester,
          RoutePaths.calendar,
          const Size(1200, 940),
          const Locale('en'),
        );
        await _tap(tester, find.text(ReminderText.inherited.english));
        final worker = sl<ReminderCubit>();
        // Do not open the editor with permission side effects. Simulate explicit
        // platform operations after the user deliberately uses the status panel.
        expect(device.actions, isEmpty);
        await _tap(tester, find.text(ReminderText.settings.english));
        expect(device.actions, ['settings']);
        await _tap(tester, find.text(ReminderText.allow.english));
        expect(device.actions, ['settings', 'notifications']);
        expect(find.text(ReminderText.approximate.english), findsOneWidget);
        expect(
          find.textContaining(ReminderText.approximateRequests.english),
          findsOneWidget,
        );
        device.rejectSchedule = true;
        await _tap(tester, find.text(ReminderText.allowExact.english));
        expect(device.actions, ['settings', 'notifications', 'exact']);
        expect(find.text(ReminderText.exact.english), findsOneWidget);
        expect(find.text(ReminderText.failed.english), findsOneWidget);
        expect(
          _right(await sl<ReminderRepository>().defaults(schedule)),
          isNotEmpty,
        );
        device.rejectSchedule = false;
        await _tap(tester, find.text(ReminderText.retry.english));
        expect(
          find.textContaining(ReminderText.exactRequests.english),
          findsOneWidget,
        );
        expect(find.text(ReminderText.deviceEvidence.english), findsOneWidget);
        expect(worker.state.exact, 1);
        expect(tester.takeException(), isNull);
      } finally {
        await _close(tester);
      }
    },
  );
}
