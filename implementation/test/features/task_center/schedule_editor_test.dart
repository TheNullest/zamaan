import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dartz/dartz.dart' show Left;
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart' show ByteData, FontLoader, rootBundle;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';
import 'package:zamaan/core/error/exceptions/local_exception.dart';
import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_schedule_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/work_record_access.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule_repository.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/recurrence_fields.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/schedule_draft.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/schedule_editor.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/schedule_editor_cubit.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/schedule_section.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';

/// Test-only preference storage, never accessing the user's platform store.
final class _MemoryPreferences implements FlutterSecureStorageWrapper {
  /// Retains values across notifier recreation to model local reopening.
  final values = <String, String>{};

  /// Optional write failure for recovery and committed-only display behavior.
  bool failWrites = false;

  /// Reads a stored value by the real production key.
  @override
  Future<String?> read(String key) async => values[key];

  /// Persists or fails without changing the last committed preference.
  @override
  Future<void> write({required String key, required String value}) async {
    if (failWrites) throw StateError('Test preference failure');
    values[key] = value;
  }
}

/// Minimal command stub for an explicitly held and failed schedule save.
final class _HeldScheduleWrite implements ScheduleRepository {
  /// Completes only when the test releases the simulated storage write.
  final pending = Completer<EResult<ScheduleDefinition>>();

  /// Counts attempted creates; a second Save must not call this again.
  int creations = 0;

  /// Holds the repository result so the route can be inspected while busy.
  @override
  EResultFuture<ScheduleDefinition> create({
    required String id,
    required WorkTarget target,
    required RecurrenceRule rule,
  }) {
    creations++;
    return pending.future;
  }

  /// Unused methods must fail the test rather than silently simulate behavior.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Fixed local day used to keep screenshots and fixtures deterministic.
final _today = DateTime(2030, 3, 5);

/// A target with a real, advanced rule: original wall anchor, overnight end,
/// fixed zone, weekly selectors and counted termination.
RecurrenceRule _configuredRule() => RecurrenceRule(
  calendar: ScheduleCalendar.gregorian,
  anchor: CivilDate(2030, 3, 5),
  time: ScheduleTime.range(
    minuteOfDay: 1320,
    endMinute: 360,
    endsNextDay: true,
    zoneMode: ScheduleZoneMode.fixed,
    timezoneId: 'Europe/Paris',
  ),
  frequency: RecurrenceFrequency.weekly,
  interval: 2,
  invalidDatePolicy: InvalidDatePolicy.clamp,
  weekdays: {2, 4},
  occurrenceLimit: 12,
);

/// Opt-in output for rendered evidence, never writing during regression runs.
const _captureDirectory = String.fromEnvironment('ZAMAAN_SCREENSHOT_DIR');

/// Uses a platform font instead of the test rendering font for PNG captures.
const _captureFont = 'Segoe UI';

/// Keeps the actual app theme and supplies its Windows font to the test engine
/// only when capturing screenshot evidence.
ThemeData _captureTheme(ThemeData theme) => _captureDirectory.isEmpty
    ? theme
    : theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: _captureFont),
      );

/// Matches the production route scope and banner setting. Capture runs also
/// register the app icon font and the normal Windows text font.
Widget _host(DisplayPreferences preferences, Widget child) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: _captureTheme(ZamaanDesign.light),
  darkTheme: _captureTheme(ZamaanDesign.dark),
  themeMode: ThemeMode.dark,
  builder: (context, navigator) =>
      DisplayModeScope(preferences: preferences, child: navigator!),
  home: child,
);

/// Changes the preference through the actual editor menu.
Future<void> _mode(
  WidgetTester tester,
  DisplayMode current,
  DisplayMode next,
) async {
  await tester.ensureVisible(find.text(current.label));
  await tester.tap(find.text(current.label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(next.label));
  await tester.pumpAndSettle();
}

/// Selects a dropdown option by its visible selected text.
Future<void> _choose(WidgetTester tester, String current, String option) async {
  final dropdown = find
      .descendant(
        of: find.byWidgetPredicate(
          (widget) =>
              widget is DropdownButton &&
              widget.items?.any(
                    (item) =>
                        item.value == widget.value &&
                        item.child is Text &&
                        (item.child as Text).data == current,
                  ) ==
                  true,
        ),
        matching: find.text(current),
      )
      .last;
  await tester.ensureVisible(dropdown);
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

/// Saves actual Flutter renderings only when the caller provides an output
/// directory. Ordinary regression runs do not create screenshot files.
Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  if (_captureDirectory.isEmpty) return;
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.5);
    try {
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      final output = await Directory(_captureDirectory).create(recursive: true);
      await File('${output.path}/$name.png')
          .writeAsBytes(png.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

/// Runs isolated rule, preference and UI behavior scenarios; persistence uses
/// a fresh in-memory SQLite connection per scenario, not the live database.
void main() {
  testWidgets('reselecting Weekly only notifies when it seeds a weekday', (
    tester,
  ) async {
    // Isolate an incomplete weekly selection with a valid Monday anchor.
    final draft = ScheduleDraft(DateTime(2030, 3, 4))
      ..frequency = RecurrenceFrequency.weekly;
    final controllers = {
      for (final entry in draft.text.entries)
        entry.key: TextEditingController(text: entry.value),
    };
    for (final controller in controllers.values) {
      addTearDown(controller.dispose);
    }
    var editable = false;
    final notifications = <Set<int>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecurrenceFields.essentials(
            draft: draft,
            controllers: controllers,
            errors: const {},
            enabled: true,
            canMutate: () => editable,
            onDraftChanged: () => notifications.add({...draft.days}),
            advancedVisible: false,
            onPickGregorianDate: null,
          ),
        ),
      ),
    );
    final weekly = recurrenceLabel(RecurrenceFrequency.weekly);
    // A denied weekly reselection must not even seed the default day.
    await _choose(tester, weekly, weekly);
    expect(notifications, isEmpty);
    expect(draft.days, isEmpty);
    editable = true;
    await _choose(tester, weekly, weekly);
    expect(notifications, [
      {1},
    ]);
    await _choose(tester, weekly, weekly);
    expect(notifications, [
      {1},
    ]);
  });

  testWidgets(
    'shared controls report raw edits but not disclosure or focus changes',
    (tester) async {
      // Supply real route-style controllers but no repository or Cubit.
      final draft = ScheduleDraft(_today);
      final controllers = {
        for (final entry in draft.text.entries)
          entry.key: TextEditingController(text: entry.value),
      };
      final details = ValueNotifier(false);
      addTearDown(details.dispose);
      for (final controller in controllers.values) {
        addTearDown(controller.dispose);
      }
      final observedDates = <String?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: details,
              builder: (context, visible, _) => StatefulBuilder(
                builder: (context, rebuild) {
                  // Observe the draft inside the callback: it must already
                  // contain the new raw input, even when it cannot validate.
                  void onEdited() => rebuild(() {
                    observedDates.add(draft.text[ScheduleField.date]);
                  });

                  return SingleChildScrollView(
                    child: Column(
                      children: [
                        RecurrenceFields.essentials(
                          draft: draft,
                          controllers: controllers,
                          errors: const {},
                          enabled: true,
                          advancedVisible: visible,
                          canMutate: () => true,
                          onDraftChanged: onEdited,
                          onPickGregorianDate: null,
                        ),
                        if (visible)
                          RecurrenceFields.details(
                            draft: draft,
                            controllers: controllers,
                            errors: const {},
                            enabled: true,
                            canMutate: () => true,
                            onDraftChanged: onEdited,
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      final date = find.byKey(const ValueKey(ScheduleField.date));
      await tester.tap(date);
      await tester.pump();
      expect(observedDates, isEmpty);
      await tester.enterText(date, '2030-');
      expect(observedDates, hasLength(1));
      expect(observedDates.single, '2030-');
      await _choose(
        tester,
        recurrenceLabel(null),
        recurrenceLabel(RecurrenceFrequency.weekly),
      );
      expect(draft.days, isEmpty); // An invalid anchor must not seed a weekday.
      expect(observedDates, hasLength(2));
      details.value = true;
      await tester.pumpAndSettle();
      expect(observedDates, hasLength(2));

      final monday = find.widgetWithText(FilterChip, 'Mon');
      await tester.ensureVisible(monday);
      await tester.tap(monday);
      await tester.pumpAndSettle();
      expect(draft.days, {1});
      await _choose(tester, 'No end', 'After a count');
      final count = find.byKey(const ValueKey(ScheduleField.count));
      await tester.ensureVisible(count);
      await tester.enterText(count, 'bad');
      expect(observedDates, hasLength(5));
      await _choose(tester, 'After a count', 'On a date');
      expect(count, findsNothing);
      await _choose(tester, 'On a date', 'After a count');
      details.value = false;
      await tester.pumpAndSettle();
      details.value = true;
      await tester.pumpAndSettle();
      expect(observedDates, hasLength(7));
      expect(
        tester.widget<TextField>(count).controller,
        same(controllers[ScheduleField.count]),
      );
      expect(tester.widget<TextField>(count).controller!.text, 'bad');
      expect(draft.text[ScheduleField.date], '2030-');
      expect(draft.days, {1});
      await tester.pumpWidget(const SizedBox.shrink());
      expect(observedDates, hasLength(7));
    },
  );

  test(
    'validates civil timing, explicit overnight and counted Jalali rules',
    () {
      final draft = ScheduleDraft(_today)
        ..calendar = ScheduleCalendar.jalali
        ..shape = ScheduleShape.range
        ..frequency = RecurrenceFrequency.interval
        ..unit = RecurrenceStepUnit.months
        ..termination = ScheduleTermination.count;
      draft.text.addAll({
        ScheduleField.date: '۱۴۰۳-۱۲-۳۰',
        ScheduleField.start: '۲۳:۱۵',
        ScheduleField.end: '٠١:٠٠',
        ScheduleField.step: '۱',
        ScheduleField.count: '٣',
      });

      // Persian and Arabic-Indic numerals parse without normalizing the raw
      // draft. The same overnight and missing-date policies still apply.
      expect(draft.validate().fields[ScheduleField.end], contains('Next day'));
      expect(draft.validate().message, contains('missing from a month'));
      draft
        ..overnight = true
        ..invalidDates = InvalidDatePolicy.clamp;
      final rule = draft.validate().rule!;
      expect(rule.anchor, CivilDate(1403, 12, 30));
      expect(rule.occurrenceLimit, 3);
      expect(rule.interval, 1);
      expect(rule.time.minuteOfDay, 23 * 60 + 15);
      expect(rule.time.endMinute, 60);
      expect(draft.text[ScheduleField.date], '۱۴۰۳-۱۲-۳۰');
      expect(rule.intervalUnit, RecurrenceStepUnit.months);
      expect(rule.time.endsNextDay, isTrue);
      // A Jalali rule does not seed the Gregorian picker. A Gregorian picker
      // does accept localized digits, but rejects dates that would roll over.
      expect(draft.gregorianPickerDate(), isNull);
      final gregorian = ScheduleDraft(_today);
      gregorian.text[ScheduleField.date] = '۲۰۳۰-۲-۲۸';
      expect(gregorian.gregorianPickerDate(), DateTime(2030, 2, 28));
      gregorian.text[ScheduleField.date] = '۲۰۳۰-۲-۳۱';
      expect(gregorian.gregorianPickerDate(), isNull);

      draft.text[ScheduleField.date] = '1402-12-30';
      expect(draft.validate().fields, contains(ScheduleField.date));
      draft
        ..shape = ScheduleShape.date
        ..unit = RecurrenceStepUnit.hours;
      expect(draft.validate().rule, isNull);
      expect(draft.validate().message, contains('days or longer'));
    },
  );

  group('local schedule workspace', () {
    late ZamaanDatabase database;
    late DriftLocalIdentity identity;
    late DriftScheduleRepository repository;
    late _MemoryPreferences storage;
    late DisplayPreferences preferences;

    /// Creates a new selected profile and two separately owned work targets.
    setUp(() async {
      database = ZamaanDatabase(NativeDatabase.memory());
      await database.initialize();
      final sql = SqlStore(database);
      identity = DriftLocalIdentity(sql);
      await identity.setCurrentUser(
        UserEntity.createLocal(displayName: 'Editor test'),
      );
      repository = DriftScheduleRepository(WorkRecordAccess(sql, identity));
      await database.customStatement(
        "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Read',0,1,'medium','pending',0)",
        [identity.userId],
      );
      await database.customStatement(
        "INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms) VALUES ('child',?,'task','Chapter','medium','pending',0)",
        [identity.userId],
      );
      storage = _MemoryPreferences();
      preferences = DisplayPreferences(storage, identity);
      await Future<void>.delayed(Duration.zero);
    });

    /// Disposes the preference before its profile stream and test connection.
    tearDown(() async {
      preferences.dispose();
      await identity.dispose();
      await database.close();
    });

    // At a narrow viewport and enlarged text, the editor uses the icon-only
    // preference control. Its tooltip and menu must remain usable in RTL.
    testWidgets('Persian compact mode menu is localized at large text', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 670);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fa'),
          supportedLocales: const [Locale('en'), Locale('fa')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: DisplayModeScope(
            preferences: preferences,
            child: Scaffold(
              appBar: AppBar(actions: const [DisplayModePicker(compact: true)]),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final menu = find.byTooltip('حالت نمایش: حالت ساده');
      expect(menu.hitTestable(), findsOneWidget);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      expect(find.text('حالت ساده'), findsOneWidget);
      await tester.tap(find.text('حالت پیشرفته'));
      await tester.pumpAndSettle();
      expect(preferences.mode, DisplayMode.advanced);
      expect(find.byTooltip('حالت نمایش: حالت پیشرفته'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test(
      'preference reload is profile-scoped and failed writes retain mode',
      () async {
        expect(preferences.mode, DisplayMode.simple);
        final original = identity.currentUser!;
        await preferences.setMode(DisplayMode.advanced);
        storage.failWrites = true;
        await preferences.setMode(DisplayMode.simple);
        expect(preferences.mode, DisplayMode.advanced);
        expect(preferences.error, contains('Could not save'));
        final reopened = DisplayPreferences(storage, identity);
        try {
          await Future<void>.delayed(Duration.zero);
          expect(reopened.mode, DisplayMode.advanced);
          await identity.setCurrentUser(null);
          await identity.setCurrentUser(
            UserEntity.createLocal(displayName: 'Other profile'),
          );
          await Future<void>.delayed(Duration.zero);
          expect(reopened.mode, DisplayMode.simple);
          await identity.setCurrentUser(null);
          await identity.setCurrentUser(original);
          await Future<void>.delayed(Duration.zero);
          expect(reopened.mode, DisplayMode.advanced);
        } finally {
          reopened.dispose();
        }
      },
    );

    testWidgets(
      'creates and revises exact targets; committed schedule summaries update reactively',
      (tester) async {
        final task = WorkTarget.task('task');
        final child = WorkTarget.subtask('child');
        await tester.pumpWidget(
          _host(
            preferences,
            Scaffold(
              body: ListView(
                children: [
                  ScheduleSection(repository: repository, target: task),
                  ScheduleSection(repository: repository, target: child),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('No schedules yet'), findsNWidgets(2));
        await tester.tap(find.text('Add schedule').last);
        await tester.pumpAndSettle();
        expect(find.text('Subtask schedule'), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey(ScheduleField.date)),
          '2030-03-05',
        );
        await tester.tap(find.text('Save schedule'));
        await tester.pumpAndSettle();
        expect(find.text('Revision 1'), findsOneWidget);
        expect(find.text('No schedules yet'), findsOneWidget);
        expect(
          (await repository.forTarget(task)).getOrElse(() => []).length,
          0,
        );
        final saved = (await repository.forTarget(child))
            .getOrElse(() => [])
            .single;

        await tester.tap(find.byTooltip('Edit schedule'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey(ScheduleField.date)),
          '2030-03-06',
        );
        await tester.tap(find.text('Save schedule'));
        await tester.pumpAndSettle();
        expect(find.text('Revision 2'), findsOneWidget);
        final changed = (await repository.forTarget(child))
            .getOrElse(() => [])
            .single;
        expect(changed.id, saved.id);
        expect(changed.rule.anchor, CivilDate(2030, 3, 6));
        expect(
          await database
              .customSelect('SELECT * FROM scheduled_occurrences')
              .get(),
          isEmpty,
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 1));
      },
    );

    testWidgets(
      'Gregorian picker updates the draft, while cancel leaves SQLite untouched',
      (tester) async {
        final target = WorkTarget.task('task');
        await tester.pumpWidget(
          _host(
            preferences,
            Scaffold(
              body: ScheduleSection(repository: repository, target: target),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add schedule'));
        await tester.pumpAndSettle();
        final date = find.byKey(const ValueKey(ScheduleField.date));
        await tester.enterText(date, '2030-03-05');
        await tester.tap(find.byTooltip('Choose Gregorian date'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(DatePickerDialog),
            matching: find.text('6'),
          ),
        );
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(date).controller!.text, '2030-03-06');
        expect(find.textContaining('2030-03-06'), findsWidgets);

        // Cancel the host route after a semantic picker edit, not just the
        // picker. Its definition command must never reach the test database.
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(ScheduleEditor), findsNothing);
        expect(
          (await repository.forTarget(target)).getOrElse(() => []),
          isEmpty,
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 1));
      },
    );

    testWidgets(
      'Simple preserves hidden settings; switching preserves partial input',
      (tester) async {
        final target = WorkTarget.task('task');
        final rule = _configuredRule();
        final original = (await repository.create(
          id: 'advanced',
          target: target,
          rule: rule,
        )).fold((failure) => throw failure, (value) => value);
        await tester.pumpWidget(
          _host(
            preferences,
            Scaffold(
              body: ScheduleSection(repository: repository, target: target),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Edit schedule'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Additional configuration'), findsOneWidget);
        await _mode(tester, DisplayMode.simple, DisplayMode.advanced);
        final count = find.byKey(const ValueKey(ScheduleField.count));
        await tester.ensureVisible(count);
        await tester.enterText(count, 'bad');
        await _mode(tester, DisplayMode.advanced, DisplayMode.simple);
        expect(find.byKey(const ValueKey(ScheduleField.count)), findsNothing);
        await _mode(tester, DisplayMode.simple, DisplayMode.advanced);
        expect(tester.widget<TextField>(count).controller!.text, 'bad');
        expect((await repository.forTarget(target)).getOrElse(() => []), [
          original,
        ]);
        await tester.ensureVisible(count);
        await tester.enterText(count, '12');
        await _mode(tester, DisplayMode.advanced, DisplayMode.simple);
        await tester.enterText(
          find.byKey(const ValueKey(ScheduleField.date)),
          '2030-03-12',
        );
        await tester.tap(find.text('Save schedule'));
        await tester.pumpAndSettle();
        final revised = (await repository.forTarget(target))
            .getOrElse(() => [])
            .single;
        expect(revised.revision, original.revision + 1);
        expect(revised.rule.time, rule.time);
        expect(revised.rule.occurrenceLimit, rule.occurrenceLimit);
        expect(revised.rule.invalidDatePolicy, rule.invalidDatePolicy);
        expect(revised.rule.weekdays, rule.weekdays);
        expect(revised.rule.interval, rule.interval);
        expect(revised.rule.anchor, CivilDate(2030, 3, 12));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 1));
      },
    );

    testWidgets(
      'invalid overnight input is visible; a failed write preserves draft and prevents doubles',
      (tester) async {
        final held = _HeldScheduleWrite();
        await tester.pumpWidget(
          _host(
            preferences,
            BlocProvider(
              create: (_) => ScheduleEditorCubit(
                repository: held,
                target: WorkTarget.task('task'),
                clock: () => _today,
              ),
              child: ScheduleEditor(today: _today),
            ),
          ),
        );
        await _choose(tester, 'Date only', 'Time range');
        final start = find.byKey(const ValueKey(ScheduleField.start));
        await tester.enterText(start, '23:00');
        await tester.tap(find.text('Save schedule'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Select Next day'), findsOneWidget);
        expect(held.creations, 0);
        await _choose(tester, 'Same day', 'Next day');
        final submit = find.text('Save schedule');
        await tester.tap(submit);
        await tester.tap(submit, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(held.creations, 1);
        held.pending.complete(
          Left(
            LocalException(
              message: 'Schedule write blocked.',
              stackTrace: StackTrace.current,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Schedule write blocked.'), findsOneWidget);
        expect(tester.widget<TextField>(start).controller!.text, '23:00');
        expect(find.text('Next day'), findsOneWidget);
        expect(find.text('Save schedule'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 1));
      },
    );

    testWidgets(
      'protected history rejects an ambiguous date change without replacing the draft',
      (tester) async {
        final target = WorkTarget.task('task');
        const calendar = ScheduleCalendar.gregorian;
        final date = CivilDate(2030, 3, 5);
        final stored = (await repository.create(
          id: 'protected',
          target: target,
          rule: RecurrenceRule.once(
            calendar: calendar,
            anchor: date,
            time: const ScheduleTime.date(),
          ),
        )).getOrElse(() => throw StateError('Schedule seed failed'));
        // A known test fixture models already materialized history; the editor
        // itself must never create projections to enable edits.
        expect(
          (await repository.saveOccurrence(
            ScheduleOccurrence(
              id: 'completed-slot',
              scheduleId: stored.id,
              scheduleRevision: stored.revision,
              original: OriginalScheduleSlot(
                originRevision: stored.revision,
                calendar: calendar,
                date: date,
              ),
              placement: SchedulePlacement.date(date.dayNumber(calendar)),
            ),
          )).isRight(),
          isTrue,
        );
        expect(
          (await repository.completeOccurrence('completed-slot')).isRight(),
          isTrue,
        );

        await tester.pumpWidget(
          _host(
            preferences,
            Scaffold(
              body: ScheduleSection(repository: repository, target: target),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Edit schedule'));
        await tester.pumpAndSettle();
        final input = find.byKey(const ValueKey(ScheduleField.date));
        await tester.enterText(input, '2030-03-08');
        await tester.tap(find.text('Save schedule'));
        await tester.pumpAndSettle();
        expect(find.textContaining('completed-slot'), findsOneWidget);
        expect(tester.widget<TextField>(input).controller!.text, '2030-03-08');
        expect(
          (await repository.forTarget(target)).getOrElse(() => []).single,
          stored,
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 1));
      },
    );

    testWidgets(
      'actual editors render without overflow at mobile and desktop widths',
      (tester) async {
        final target = WorkTarget.task('task');
        final definition = (await repository.create(
          id: 'size-test',
          target: target,
          rule: _configuredRule(),
        )).fold((failure) => throw failure, (value) => value);
        if (_captureDirectory.isNotEmpty) {
          await tester.runAsync(() async {
            final system = Platform.environment['WINDIR'] ?? 'C:/Windows';
            final bytes = await File('$system/Fonts/segoeui.ttf').readAsBytes();
            await (FontLoader(
              _captureFont,
            )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
            // The test engine does not load manifest fonts for an offscreen
            // capture. Register the bundled glyphs Flutter uses in the app.
            await (FontLoader('MaterialIcons')
                  ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
                .load();
          });
        }
        final surface = GlobalKey();
        // Logical viewport sizes are explicit; the same real editor uses
        // desktop columns, mobile scrolling and inherited RTL at large type.
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpWidget(
          RepaintBoundary(
            key: surface,
            child: _host(
              preferences,
              BlocProvider(
                create: (_) => ScheduleEditorCubit(
                  repository: repository,
                  target: target,
                  original: definition,
                  clock: () => _today,
                ),
                child: ScheduleEditor(today: _today),
              ),
            ),
          ),
        );
        for (final (label, size) in [
          ('mobile', const Size(390, 844)),
          ('desktop', const Size(1440, 1060)),
        ]) {
          tester.view.physicalSize = size;
          for (final mode in DisplayMode.values) {
            await preferences.setMode(mode);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(find.text('Save schedule'), findsOneWidget);
            if (_captureDirectory.isNotEmpty &&
                label == 'mobile' &&
                mode == DisplayMode.advanced) {
              // Show advanced controls in the captured mobile scroll position;
              // the mode switch and primary actions remain visible.
              await tester.ensureVisible(find.text('Advanced configuration'));
              await tester.pumpAndSettle();
            }
            await _capture(tester, surface, '$label-${mode.name}');
          }
        }
        tester.view.physicalSize = const Size(320, 640);
        await tester.pumpWidget(
          _host(
            preferences,
            BlocProvider(
              create: (_) => ScheduleEditorCubit(
                repository: repository,
                target: target,
                original: definition,
                clock: () => _today,
              ),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Builder(
                  builder: (context) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: TextScaler.linear(1.6)),
                    child: ScheduleEditor(today: _today),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Save schedule'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 1));
      },
    );
  });
}
