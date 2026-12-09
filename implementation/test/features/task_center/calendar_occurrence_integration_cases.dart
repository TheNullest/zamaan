part of 'calendar_workspace_test.dart';

/// Sets a wide deterministic viewport; the existing fixture tears down the
/// real in-memory SQLite database and the widget's asynchronous workers.
void _wideOccurrenceViewport(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1280, 1000);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

/// Returns a committed future floating row by its schedule and effective day.
/// The test never constructs an occurrence or assigns CalendarCubit state.
ScheduleOccurrence _briefAt(CalendarCubit cubit, int day) => (cubit.state as CalendarRows).rows
    .singleWhere((row) => row.scheduleId == 'brief' && row.placement.civilDay == day);

/// Reads the real repository's optimistic token for an existing row.
Future<OccurrenceEditState> _observeBrief(ScheduleOccurrence row) async {
  final repository = sl<ScheduleRepository>();
  final definition = (await repository.forTarget(WorkTarget.task('brief')))
      .fold((failure) => throw failure, (values) => values.single);
  return (await repository.occurrenceForEdit(
    definition,
    row.id,
  )).fold((failure) => throw failure, (value) => value);
}

/// Ensures an action in the scrollable editor is visible before activating it.
Future<void> _tapOccurrenceAction(WidgetTester tester, String label) async {
  final action = find.text(label);
  expect(action, findsOneWidget);
  await tester.ensureVisible(action);
  await tester.pumpAndSettle();
  await tester.tap(action.hitTestable());
  await tester.pumpAndSettle();
}

/// Enters through the actual lazy agenda row rather than constructing an editor.
Future<void> _openBrief(WidgetTester tester, ScheduleOccurrence row) async {
  final tile = find.byKey(ValueKey(row.id));
  expect(tile, findsOneWidget);
  final action = find.descendant(of: tile, matching: find.byType(InkWell));
  expect(action, findsOneWidget);
  await tester.ensureVisible(action);
  await tester.pumpAndSettle();
  await tester.tap(action.hitTestable());
  await tester.pumpAndSettle();
  final editor = tester.widget<OccurrenceEditor>(find.byType(OccurrenceEditor));
  expect(editor.occurrenceId, row.id);
  expect(editor.schedule.id, row.scheduleId);
  expect(editor.schedule.ownerId, sl<CurrentUserProvider>().userId);
}

/// Registers bounded integration cases using the production SQLite repository,
/// recurrence engine, calendar worker and exact E3-2A editor. No fake mutation
/// or manual calendar state replacement can make these assertions pass.
void _occurrenceIntegrationCases() {
  testWidgets('E3-2B move and restore update committed calendar membership', (tester) async {
    _wideOccurrenceViewport(tester);
    final cubit = await _setup(_Storage());
    try {
      final nav = cubit.navigation;
      await sl<DisplayPreferences>().setMode(DisplayMode.advanced);
      await tester.pumpWidget(_host(cubit, GlobalKey()));
      await tester.pumpAndSettle();
      nav.select(CivilDate(2030, 1, 4));
      await tester.pumpAndSettle();
      final day = nav.day;
      final row = _briefAt(cubit, day);
      final before = await _observeBrief(row);
      final beforeCount = (cubit.state as CalendarRows).rows.length;
      await _openBrief(tester, row);
      final editor = tester.widget<OccurrenceEditor>(find.byType(OccurrenceEditor));
      expect(editor.schedule, before.schedule);
      expect(identical(editor.clock, nav.clock), isTrue);
      await _tapOccurrenceAction(tester, 'Move this occurrence');
      final date = find.byKey(const ValueKey(ScheduleField.date));
      await tester.ensureVisible(date);
      await tester.enterText(date, '2030-01-05');
      await tester.pumpAndSettle();
      await _tapOccurrenceAction(tester, 'Review move');
      // Preparing the form must not write an exception.
      expect((await _observeBrief(row)).version, before.version);
      await _tapOccurrenceAction(tester, 'Confirm change');
      await _tapOccurrenceAction(tester, 'Done');
      expect(nav.day, day);
      expect(nav.advanced, isTrue);
      expect(nav.visiblePage, CalendarPage.calendar);
      expect(find.byKey(ValueKey(row.id)), findsNothing);
      final moved = _briefAt(cubit, day + 1);
      expect(moved.id, row.id);
      expect(moved.nominalKey, row.nominalKey);
      expect(moved.moved, isTrue);
      expect((cubit.state as CalendarRows).rows.length, beforeCount);
      final edited = await _observeBrief(row);
      expect(edited.version, before.version + 1);
      expect(edited.exception?.destination?.date, CivilDate(2030, 1, 5));

      // The moved occurrence opens through its new placement, but restoration
      // must use the original slot, not the selected destination day.
      nav.select(CivilDate(2030, 1, 5));
      await tester.pumpAndSettle();
      await _openBrief(tester, moved);
      await _tapOccurrenceAction(tester, 'Restore occurrence');
      await _tapOccurrenceAction(tester, 'Confirm change');
      await _tapOccurrenceAction(tester, 'Done');
      expect(nav.day, day + 1);
      expect(find.byKey(ValueKey(row.id)), findsNothing);
      final restored = _briefAt(cubit, day);
      expect(restored.id, row.id);
      expect(restored.nominalKey, row.nominalKey);
      expect(restored.moved, isFalse);
      final after = await _observeBrief(row);
      expect(after.exception, isNull);
      expect(after.version, before.version + 2);
      expect(after.occurrence.state, before.occurrence.state);
      expect((cubit.state as CalendarRows).rows.length, beforeCount);
      expect(tester.takeException(), isNull);
    } finally {
      await _close(tester);
    }
  });

  testWidgets('E3-2B cancel is read-only and skip disappears only after commit', (tester) async {
    _wideOccurrenceViewport(tester);
    final cubit = await _setup(_Storage());
    try {
      final nav = cubit.navigation;
      await tester.pumpWidget(_host(cubit, GlobalKey()));
      await tester.pumpAndSettle();
      nav.select(CivilDate(2030, 1, 4));
      await tester.pumpAndSettle();
      final day = nav.day;
      final row = _briefAt(cubit, day);
      final before = await _observeBrief(row);
      final count = (cubit.state as CalendarRows).rows.length;
      await _openBrief(tester, row);
      await _tapOccurrenceAction(tester, 'Skip this occurrence');
      await _tapOccurrenceAction(tester, 'Cancel change');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(nav.day, day);
      expect(find.byKey(ValueKey(row.id)), findsOneWidget);
      expect((await _observeBrief(row)).version, before.version);
      await _openBrief(tester, row);
      await _tapOccurrenceAction(tester, 'Skip this occurrence');
      await _tapOccurrenceAction(tester, 'Confirm change');
      // Dismiss by back, not Done. The persisted stream must still remove it.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(nav.day, day);
      expect(nav.advanced, isFalse);
      expect(find.byKey(ValueKey(row.id)), findsNothing);
      expect((cubit.state as CalendarRows).rows.length, count - 1);
      final skipped = await _observeBrief(row);
      expect(skipped.exception, isNotNull);
      expect(skipped.exception!.destination, isNull);
      expect(skipped.version, before.version + 1);
      expect(skipped.occurrence.nominalKey, row.nominalKey);
      expect(skipped.occurrence.state, before.occurrence.state);
      expect(tester.takeException(), isNull);
    } finally {
      await _close(tester);
    }
  });

  testWidgets('E3-2B completed occurrence opens details without edit controls', (tester) async {
    _wideOccurrenceViewport(tester);
    final cubit = await _setup(_Storage());
    try {
      await tester.pumpWidget(_host(cubit, GlobalKey()));
      await tester.pumpAndSettle();
      cubit.navigation.select(CivilDate(2030, 1, 4));
      await tester.pumpAndSettle();
      final row = _briefAt(cubit, cubit.navigation.day);
      (await sl<ScheduleRepository>().completeOccurrence(row.id))
          .fold((failure) => throw failure, (_) {});
      await tester.pumpAndSettle();
      final historical = _briefAt(cubit, cubit.navigation.day);
      expect(historical.state, ScheduledOccurrenceState.completed);
      await _openBrief(tester, historical);
      expect(find.textContaining('read-only.'), findsOneWidget);
      expect(find.text('Move this occurrence'), findsNothing);
      expect(find.text('Skip this occurrence'), findsNothing);
      expect(find.text('Restore occurrence'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      final observed = await _observeBrief(historical);
      expect(observed.exception, isNull);
      expect(observed.occurrence.state, ScheduledOccurrenceState.completed);
      expect(tester.takeException(), isNull);
    } finally {
      await _close(tester);
    }
  });

  testWidgets('E3-2B stale tile activation and profile revocation are isolated', (tester) async {
    _wideOccurrenceViewport(tester);
    final cubit = await _setup(_Storage());
    try {
      await tester.pumpWidget(_host(cubit, GlobalKey()));
      await tester.pumpAndSettle();
      final nav = cubit.navigation;
      nav.select(CivilDate(2030, 1, 4));
      await tester.pumpAndSettle();
      final row = _briefAt(cubit, nav.day);
      final action = find.descendant(
        of: find.byKey(ValueKey(row.id)),
        matching: find.byType(InkWell),
      );
      final activate = tester.widget<InkWell>(action).onTap!;
      // The calendar retains a month snapshot while switching selected day.
      // Even if the old callback is retained, it may not open the old day.
      nav.navigate(1);
      activate();
      await tester.pumpAndSettle();
      expect(find.byType(OccurrenceEditor), findsNothing);
      nav.navigate(-1);
      await tester.pumpAndSettle();
      await _openBrief(tester, row);
      // A second activation must not stack a second editor route.
      activate();
      await tester.pumpAndSettle();
      expect(find.byType(OccurrenceEditor, skipOffstage: false), findsOneWidget);
      await _tapOccurrenceAction(tester, 'Skip this occurrence');
      final confirm = tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Confirm change'))
          .onPressed!;
      final identity = sl<CurrentUserProvider>();
      final owner = identity.currentUser!;
      await identity.setCurrentUser(null);
      confirm(); // Previously captured callback must not write after revocation.
      await tester.pumpAndSettle();
      expect(find.textContaining('Profile changed.'), findsOneWidget);
      expect(find.text('Plan the research brief'), findsNothing);
      expect(find.text('Confirm change'), findsNothing);
      await identity.setCurrentUser(owner);
      await tester.pumpAndSettle();
      expect(find.textContaining('Profile changed.'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect((await _observeBrief(row)).exception, isNull);
      expect((await _observeBrief(row)).version, 0);
      expect(tester.takeException(), isNull);
    } finally {
      await _close(tester);
    }
  });

  testWidgets('E3-2B production router composes the editor and returns to calendar', (
    tester,
  ) async {
    _wideOccurrenceViewport(tester);

    // Seed persistence without creating a redundant worker.
    // The production router owns the calendar worker's lifecycle.
    await _seedCalendar(_Storage());

    try {
      expect(
        sl.isRegistered<ZamaanDatabase>(),
        isTrue,
        reason: 'Database initialization must complete.',
      );

      expect(
        sl.isRegistered<CurrentUserProvider>(),
        isTrue,
        reason: 'Local identity must be registered.',
      );

      expect(
        sl.isRegistered<GoRouter>(),
        isTrue,
        reason: 'Production router initialization must complete.',
      );
      final router = sl<GoRouter>();
      router.go(RoutePaths.calendar);
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      final title = find.text('Plan the research brief');
      expect(title, findsOneWidget);
      await tester.ensureVisible(title);
      await tester.tap(title.hitTestable());
      await tester.pumpAndSettle();
      final editor = tester.widget<OccurrenceEditor>(find.byType(OccurrenceEditor));
      expect(editor.schedule.id, 'brief');
      expect(identical(editor.identity, sl<CurrentUserProvider>()), isTrue);
      expect(identical(editor.edits, sl<ScheduleEdits>()), isTrue);
      expect(editor.clock(), DateTime(2030, 1, 2));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(OccurrenceEditor), findsNothing);
      expect(find.text('Plan the research brief'), findsOneWidget);
      expect(find.text('2030-01-02'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      await _close(tester);
    }
  });
}
