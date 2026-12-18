part of 'calendar_workspace_test.dart';

/// Stable test civil ordinal for the injected Jan 2 clock.
int get _recoveryToday =>
    CivilDate(2030, 1, 2).dayNumber(ScheduleCalendar.gregorian);

/// Independent UTC bounds for fixed-zone repository fixtures. Widget tests use
/// actual device-local bounds through the calendar's selected-day navigation.
MaterializationWindow _recoveryWindow(int day) {
  final date = ScheduleCalendar.gregorian.dateFromDayNumber(day);
  return MaterializationWindow(
    from: DateTime.utc(date.year, date.month, date.day),
    until: DateTime.utc(date.year, date.month, date.day + 1),
    civilFrom: day,
    civilUntil: day + 1,
  );
}

/// Materializes a single fixture's future slot without starting a calendar
/// worker. Throws on persistence failure instead of assuming successful setup.
Future<OccurrenceEditState> _seedRecoverySlot(
  WorkTarget target,
  int day,
) async {
  final repo = sl<ScheduleRepository>();
  final schedule = (await repo.forTarget(target))
      .fold((failure) => throw failure, (values) => values.single);
  final rows = (await repo.materialize(
    schedule,
    _recoveryWindow(day),
  )).fold((failure) => throw failure, (values) => values);
  final row = rows.singleWhere((value) => value.placement.civilDay == day);
  return (await repo.occurrenceForEdit(
    schedule,
    row.id,
  )).fold((failure) => throw failure, (value) => value);
}

/// Applies a real revision-aware command; no test mutates exception rows by hand.
Future<OccurrenceEditState> _recoveryCommand(
  OccurrenceEditState observed,
  OccurrenceEditAction action, {
  ScheduleDestination? destination,
}) async => (await sl<ScheduleRepository>().editOccurrence(
  observed,
  action,
  destination: destination,
  civilToday: _recoveryToday,
)).fold((failure) => throw failure, (value) => value);

/// Reads one real committed page from the repository. Used only in ordinary
/// async tests, where Drift's deferred stream cancellation is not fake-clock bound.
Future<SkippedOccurrencePage> _recoveryPage(
  int day, {
  int limit = SkippedOccurrencePage.maxPageSize,
  String? after,
  String? tag,
  String? project,
  String? category,
}) => sl<ScheduleRepository>()
    .watchSkippedPlacements(
      ownerId: sl<CurrentUserProvider>().userId,
      window: _recoveryWindow(day),
      afterId: after,
      limit: limit,
      tagId: tag,
      projectId: project,
      categoryId: category,
    )
    .first;

/// Enters the independent selected-day route from the actual agenda header.
Future<void> _openRecovery(WidgetTester tester) async {
  await _tapOccurrenceAction(tester, 'Skipped occurrences');
  expect(find.text('Skipped occurrences'), findsOneWidget);
}

/// Registers recovery tests against synthetic SQLite data and production
/// widgets. Regular async persistence tests own their database disposal;
/// widget tests retain the existing fake-clock-aware unmount/cleanup fixture.
void _skippedOccurrenceIntegrationCases() {
  test(
    'E3-2C bounded pages, stored overlap and inherited organization filters',
    () async {
      await _seedCalendar(_Storage());
      try {
        final day = _recoveryToday + 2;
        final skipped = <OccurrenceEditState>[];
        for (final target in [
          WorkTarget.task('brief'),
          WorkTarget.subtask('notes'),
          WorkTarget.task('handover'),
        ]) {
          final row = await _seedRecoverySlot(target, day);
          skipped.add(await _recoveryCommand(row, OccurrenceEditAction.skip));
        }
        final db = sl<ZamaanDatabase>();
        final owner = sl<CurrentUserProvider>().userId;
        await db.customStatement(
          "INSERT INTO projects(id,owner_id,title,color_code,icon_code,created_at_ms) VALUES ('recovery-project',?,'Recovery project',0,1,0)",
          [owner],
        );
        await db.customStatement(
          "INSERT INTO categories(id,owner_id,title,color_code,icon_code,created_at_ms) VALUES ('recovery-category',?,'Recovery category',0,1,0)",
          [owner],
        );
        await db.customStatement(
          "UPDATE tasks SET project_id='recovery-project',category_id='recovery-category' WHERE id='review' AND owner_id=?",
          [owner],
        );
        await db.customStatement(
          "INSERT INTO task_tags(task_id,tag_id,owner_id) VALUES ('review','quiet',?)",
          [owner],
        );
        final ids = skipped.map((value) => value.occurrence.id).toList()
          ..sort();
        final returned = <String>[];
        String? cursor;
        // Deliberately use a one-row limit: each cursor is exclusive and no
        // page materializes new slots or returns a duplicate identity.
        for (var index = 0; index < ids.length; index++) {
          final page = await _recoveryPage(day, limit: 1, after: cursor);
          expect(page.entries, hasLength(1));
          final entry = page.entries.single;
          expect(entry.schedule.ownerId, owner);
          expect(entry.schedule.id, entry.occurrence.scheduleId);
          returned.add(entry.occurrence.id);
          cursor = page.nextAfterId;
          expect(cursor, index < ids.length - 1 ? entry.occurrence.id : isNull);
        }
        expect(returned, ids);
        final filtered = await _recoveryPage(
          day,
          tag: 'quiet',
          project: 'recovery-project',
          category: 'recovery-category',
        );
        expect(
          filtered.entries.single.schedule.target,
          WorkTarget.subtask('notes'),
        );
        expect(filtered.entries.single.title, 'Review interview notes');
        expect((await _recoveryPage(day, tag: 'missing')).entries, isEmpty);
        expect(
          (await _recoveryPage(day + 1)).entries.single.schedule.id,
          'handover',
        );
        final normal = await sl<ScheduleRepository>()
            .watchPlacements(
              _recoveryWindow(day).from,
              _recoveryWindow(day).until,
              civilFrom: day,
              civilUntil: day + 1,
            )
            .first;
        expect(normal.where((row) => ids.contains(row.id)), isEmpty);
        expect((await _recoveryPage(day, after: ids.last)).entries, isEmpty);
        final repo = sl<ScheduleRepository>();
        await expectLater(
          repo.watchSkippedPlacements(
            ownerId: owner,
            window: _recoveryWindow(day),
            limit: 101,
          ),
          emitsError(isA<ArgumentError>()),
        );
        await expectLater(
          repo.watchSkippedPlacements(
            ownerId: 'foreign-profile',
            window: _recoveryWindow(day),
          ),
          emitsError(isA<StateError>()),
        );
        expect(
          (await _recoveryPage(day)).entries
              .map((entry) => entry.occurrence.id),
          ids,
        );
      } finally {
        await sl.reset();
      }
    },
  );

  test('E3-2C moved then skipped rediscovered after database reopen and restored to base', () async {
    final directory = await Directory.systemTemp.createTemp('zamaan-skipped-');
    final file = File('${directory.path}/recovery.sqlite');
    final storage = _Storage();
    try {
      await _seedCalendar(
        storage,
        database: ZamaanDatabase(NativeDatabase(file)),
      );
      final day = _recoveryToday + 2;
      final before = await _seedRecoverySlot(WorkTarget.task('brief'), day);
      final moved = await _recoveryCommand(
        before,
        OccurrenceEditAction.move,
        destination: ScheduleDestination(
          calendar: ScheduleCalendar.gregorian,
          date: CivilDate(2030, 1, 5),
          time: const ScheduleTime.date(),
        ),
      );
      final skipped = await _recoveryCommand(moved, OccurrenceEditAction.skip);
      expect((await _recoveryPage(day)).entries, isEmpty);
      expect(
        (await _recoveryPage(day + 1)).entries.single.occurrence.id,
        before.occurrence.id,
      );
      final owner = sl<CurrentUserProvider>().userId;
      // Close all old connections before reopening the same temporary file.
      await sl.reset();
      await init(
        database: ZamaanDatabase(NativeDatabase(file)),
        clock: () => DateTime(2030, 1, 2),
        preferenceStorage: storage,
      );
      expect(sl<CurrentUserProvider>().userId, owner);
      final entry = (await _recoveryPage(day + 1)).entries.single;
      expect(entry.occurrence.id, before.occurrence.id);
      expect(entry.occurrence.nominalKey, before.occurrence.nominalKey);
      expect(entry.occurrence.placement.civilDay, day + 1);
      final observed = (await sl<ScheduleRepository>().occurrenceForEdit(
        entry.schedule,
        entry.occurrence.id,
      )).fold((failure) => throw failure, (value) => value);
      expect(observed.exception?.destination, isNull);
      expect(observed.exception, isNotNull);
      expect(observed.version, skipped.version);
      final restored = await _recoveryCommand(
        observed,
        OccurrenceEditAction.restore,
      );
      expect(restored.exception, isNull);
      expect(restored.version, skipped.version + 1);
      expect(restored.occurrence.id, before.occurrence.id);
      expect(restored.occurrence.nominalKey, before.occurrence.nominalKey);
      expect(restored.occurrence.placement.civilDay, day);
      expect((await _recoveryPage(day + 1)).entries, isEmpty);
    } finally {
      await sl.reset();
      await directory.delete(recursive: true);
    }
  });

  // Skip a date-only slot in the isolated store, inspect its stored placement
  // in recovery, then restore it and verify the live calendar updates.
  testWidgets(
    'E3-2C skip discovery and restoration update normal agenda without navigation loss',
    (tester) async {
      _wideOccurrenceViewport(tester);
      final cubit = await _setup(_Storage());
      try {
        await tester.pumpWidget(_host(cubit, GlobalKey()));
        await tester.pumpAndSettle();
        final nav = cubit.navigation;
        nav.select(CivilDate(2030, 1, 4));
        await tester.pumpAndSettle();
        final day = nav.day;
        final row = _briefAt(cubit, day);
        final count = (cubit.state as CalendarRows).rows.length;
        await _openBrief(tester, row);
        await _tapOccurrenceAction(tester, 'Skip this occurrence');
        await _tapOccurrenceAction(tester, 'Confirm change');
        await _tapOccurrenceAction(tester, 'Done');
        expect((cubit.state as CalendarRows).rows.length, count - 1);
        expect(find.byKey(ValueKey(row.id)), findsNothing);
        await _openRecovery(tester);
        expect(find.text('2030-01-04 (Gregorian) · Date only'), findsOneWidget);
        final action = find.byKey(ValueKey('skipped-${row.id}'));
        expect(action, findsOneWidget);
        await tester.ensureVisible(action);
        await tester.tap(action.hitTestable());
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<OccurrenceEditor>(find.byType(OccurrenceEditor))
              .restoreOnly,
          isTrue,
        );
        expect(find.text('Move this occurrence'), findsNothing);
        expect(find.text('Skip this occurrence'), findsNothing);
        await _tapOccurrenceAction(tester, 'Restore occurrence');
        await _tapOccurrenceAction(tester, 'Cancel change');
        expect((await _observeBrief(row)).exception, isNotNull);
        await _tapOccurrenceAction(tester, 'Restore occurrence');
        await _tapOccurrenceAction(tester, 'Confirm change');
        await _tapOccurrenceAction(tester, 'Done');
        expect(action, findsNothing);
        expect(
          find.text('No skipped occurrences on this page'),
          findsOneWidget,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(nav.day, day);
        expect(_briefAt(cubit, day).id, row.id);
        expect((cubit.state as CalendarRows).rows.length, count);
        expect(tester.takeException(), isNull);
      } finally {
        await _close(tester);
      }
    },
  );

  testWidgets(
    'E3-2C recovery scope respects advanced filters and revokes on profile loss',
    (tester) async {
      _wideOccurrenceViewport(tester);
      await _seedCalendar(_Storage());
      final skipped = await _recoveryCommand(
        await _seedRecoverySlot(WorkTarget.task('brief'), _recoveryToday + 2),
        OccurrenceEditAction.skip,
      );
      final cubit = sl<CalendarCubit>();
      try {
        final prefs = sl<DisplayPreferences>();
        await prefs.setMode(DisplayMode.advanced);
        final nav = cubit.navigation;
        await tester.pumpWidget(_host(cubit, GlobalKey()));
        await tester.pumpAndSettle();
        nav.select(CivilDate(2030, 1, 4));
        nav.filter((project: null, category: null, tag: 'quiet'));
        await tester.pumpAndSettle();
        await _openRecovery(tester);
        expect(
          find.text('Calendar organization filters applied.'),
          findsOneWidget,
        );
        expect(
          find.text('No skipped occurrences on this page'),
          findsOneWidget,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
        await prefs.setMode(DisplayMode.simple);
        await tester.pumpAndSettle();
        await _openRecovery(tester);
        final action = find.byKey(ValueKey('skipped-${skipped.occurrence.id}'));
        final callback = tester.widget<OutlinedButton>(action).onPressed!;
        final identity = sl<CurrentUserProvider>();
        final owner = identity.currentUser!;

        // Open while authorized, then revoke the profile before Flutter builds
        // the pushed route. Its fallback must expose only localized guidance.
        callback();
        await identity.setCurrentUser(null);
        await tester.pumpAndSettle();
        expect(
          find.text('Profile changed. Close this editor.'),
          findsOneWidget,
        );
        expect(find.byType(OccurrenceEditor), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();

        // A callback retained from the old page cannot open that row again.
        callback();
        await tester.pumpAndSettle();
        expect(find.textContaining('Profile changed.'), findsOneWidget);
        expect(find.text('Plan the research brief'), findsNothing);
        expect(find.byType(OccurrenceEditor), findsNothing);
        await identity.setCurrentUser(owner);
        await tester.pumpAndSettle();
        expect(find.textContaining('Profile changed.'), findsOneWidget);
        expect(action, findsNothing);
        expect(tester.takeException(), isNull);
      } finally {
        await _close(tester);
      }
    },
  );

  testWidgets(
    'E3-2C open recovery page reacts to committed external restoration',
    (tester) async {
      _wideOccurrenceViewport(tester);
      await _seedCalendar(_Storage());
      final skipped = await _recoveryCommand(
        await _seedRecoverySlot(WorkTarget.task('brief'), _recoveryToday + 2),
        OccurrenceEditAction.skip,
      );
      final cubit = sl<CalendarCubit>();
      try {
        await tester.pumpWidget(_host(cubit, GlobalKey()));
        await tester.pumpAndSettle();
        cubit.navigation.select(CivilDate(2030, 1, 4));
        await tester.pumpAndSettle();
        await _openRecovery(tester);
        final action = find.byKey(ValueKey('skipped-${skipped.occurrence.id}'));
        expect(action, findsOneWidget);
        // Commit outside the route. No route pop or manual refresh is allowed
        // to make the disappearance assertion pass.
        final repo = sl<ScheduleRepository>();
        final observed = (await repo.occurrenceForEdit(
          skipped.schedule,
          skipped.occurrence.id,
        )).fold((failure) => throw failure, (value) => value);
        await _recoveryCommand(observed, OccurrenceEditAction.restore);
        await tester.pumpAndSettle();
        expect(action, findsNothing);
        expect(
          find.text('No skipped occurrences on this page'),
          findsOneWidget,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(_briefAt(cubit, cubit.navigation.day).id, skipped.occurrence.id);
        expect(tester.takeException(), isNull);
      } finally {
        await _close(tester);
      }
    },
  );

  testWidgets(
    'E3-2C restore-only entry cannot edit an already restored record',
    (tester) async {
      _wideOccurrenceViewport(tester);
      await _seedCalendar(_Storage());
      try {
        final skipped = await _recoveryCommand(
          await _seedRecoverySlot(WorkTarget.task('brief'), _recoveryToday + 2),
          OccurrenceEditAction.skip,
        );
        await _recoveryCommand(skipped, OccurrenceEditAction.restore);
        // Reproduce a race between a recovery-page snapshot and the editor's
        // independent observation. The stale entry cannot authorize move/skip.
        await tester.pumpWidget(
          MaterialApp(
            theme: ZamaanDesign.dark,
            home: OccurrenceEditor(
              edits: sl<ScheduleEdits>(),
              schedule: skipped.schedule,
              occurrenceId: skipped.occurrence.id,
              title: 'Plan the research brief',
              identity: sl<CurrentUserProvider>(),
              clock: () => DateTime(2030, 1, 2),
              restoreOnly: true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('This occurrence is no longer skipped.'),
          findsOneWidget,
        );
        expect(find.text('Move this occurrence'), findsNothing);
        expect(find.text('Skip this occurrence'), findsNothing);
        expect(find.text('Restore occurrence'), findsNothing);
        expect(tester.takeException(), isNull);
      } finally {
        await _close(tester);
      }
    },
  );

  testWidgets(
    'E3-2C recovery remains available when the normal calendar fails',
    (tester) async {
      _wideOccurrenceViewport(tester);
      await _seedCalendar(_Storage(), dense: true);
      final skipped = await _recoveryCommand(
        await _seedRecoverySlot(WorkTarget.task('brief'), _recoveryToday + 2),
        OccurrenceEditAction.skip,
      );
      final cubit = sl<CalendarCubit>();
      try {
        await tester.pumpWidget(_host(cubit, GlobalKey()));
        await tester.pumpAndSettle();
        expect(cubit.state, isA<CalendarFailure>());
        cubit.navigation.select(CivilDate(2030, 1, 4));
        await tester.pumpAndSettle();
        await _openRecovery(tester);
        expect(
          find.byKey(ValueKey('skipped-${skipped.occurrence.id}')),
          findsOneWidget,
        );
        expect(find.text('Calendar unavailable'), findsNothing);
        expect(tester.takeException(), isNull);
      } finally {
        await _close(tester);
      }
    },
  );
}
