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
ScheduleOccurrence _briefAt(CalendarCubit cubit, int day) =>
    (cubit.state as CalendarRows).rows.singleWhere(
      (row) => row.scheduleId == 'brief' && row.placement.civilDay == day,
    );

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

/// Unmounts the production activity graph and waits for actual GetIt disposal.
/// Drift cancellation can involve real event-loop work while widget observers
/// resume on the simulated clock. Yield to both clocks instead of awaiting
/// a pending cross-zone future without advancing either side. The bounded
/// loop fails the test if cleanup cannot finish; it never waives disposal.
Future<void> _closeOccurrenceActivityFixture(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
  var finished = false;
  Object? failure;
  StackTrace? failureStack;
  // Observe both outcomes immediately, avoiding an unhandled reset error.
  final reset = sl.reset().then<void>(
    (_) {
      finished = true;
    },
    onError: (Object error, StackTrace stack) {
      failure = error;
      failureStack = stack;
      finished = true;
    },
  );
  for (var turn = 0; turn < 300 && !finished; turn++) {
    // runAsync permits a real event-loop turn. Pump then delivers callbacks
    // queued in the widget test's simulated zone. Neither alone is sufficient
    // for the pending cancellations observed in R4.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 25));
  }
  if (!finished) {
    throw StateError('Occurrence activity fixture disposal did not complete.');
  }
  await reset;
  if (failure case final error?) {
    Error.throwWithStackTrace(error, failureStack ?? StackTrace.current);
  }
  await tester.pump(Duration.zero);
}

/// Reveals an actual control, including lazily built list children, and checks
/// its hit surface. A missing or obstructed control is a regression, not a
/// reason to invoke its callback directly.
Future<void> _r9Reveal(WidgetTester tester, Finder control) async {
  if (control.evaluate().isEmpty) {
    final dashboard = find.byKey(
      const PageStorageKey('tasks-dashboard-scroll'),
    );
    final scroll = find
        .descendant(
          of: dashboard.evaluate().isNotEmpty
              ? dashboard
              : find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      control,
      100,
      scrollable: scroll,
      maxScrolls: 30,
    );
  }
  expect(control, findsOneWidget);
  await tester.ensureVisible(control);
  await tester.pumpAndSettle();
  expect(control.hitTestable(), findsOneWidget);
}

/// Selects the editor entry even when the schedule preview repeats its title.
Finder _dashboardTaskTitle(String id, String title) => find.descendant(
  of: find.byKey(ValueKey(('dashboard-task', id))),
  matching: find.text(title),
);

/// Activates a visible production control and verifies the resulting frame.
Future<void> _r9Tap(WidgetTester tester, Finder control) async {
  await _r9Reveal(tester, control);
  await tester.tap(control.hitTestable());
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

/// Creates a floating child slot independent of the existing timed fixture.
/// Both slots retain distinct identities even on the same civil day.
Future<void> _r9SeedChildSlot() async {
  final result = await sl<ScheduleRepository>().create(
    id: 'r9-child',
    target: WorkTarget.subtask('notes'),
    rule: RecurrenceRule.once(
      calendar: ScheduleCalendar.gregorian,
      anchor: CivilDate(2030, 1, 2),
      time: const ScheduleTime.date(),
    ),
  );
  expect(result.isRight(), isTrue);
}

/// Selects an exact committed slot from the picker, not from its title or
/// overlapping placement. [setDate] is false after a verified Jalali switch.
Future<String> _r9PickSlot(
  WidgetTester tester,
  String seriesId, {
  bool setDate = true,
}) async {
  expect(find.text('Select occurrence'), findsOneWidget);
  if (setDate) {
    final date = find.byKey(const ValueKey('activity-picker-date'));
    await _r9Reveal(tester, date);
    await tester.enterText(date, '2030-01-02');
  }
  await _r9Tap(tester, find.text('Find occurrences'));
  final day = CivilDate(2030, 1, 2).dayNumber(ScheduleCalendar.gregorian);
  final rows = await sl<ZamaanDatabase>()
      .customSelect(
        'SELECT id,schedule_id,civil_day FROM scheduled_occurrences WHERE retired=0',
      )
      .get();
  final id = rows
      .singleWhere(
        (row) =>
            row.read<String>('schedule_id') == seriesId &&
            row.readNullable<int>('civil_day') == day,
      )
      .read<String>('id');
  await _r9Tap(tester, find.byKey(ValueKey(('activity-picker-slot', id))));
  expect(find.widgetWithText(AppBar, 'Occurrence activity'), findsOneWidget);
  expect(find.textContaining('Series $seriesId'), findsOneWidget);
  return id;
}

/// Returns through exactly one production route and checks layout exceptions.
Future<void> _r9Back(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

/// Registers bounded integration cases using the production SQLite repository,
/// recurrence engine, calendar worker and exact E3-2A editor. No fake mutation
/// or manual calendar state replacement can make these assertions pass.
void _occurrenceIntegrationCases() {
  testWidgets('E3-2B move and restore update committed calendar membership', (
    tester,
  ) async {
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
      final editor = tester.widget<OccurrenceEditor>(
        find.byType(OccurrenceEditor),
      );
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
      await sl<DisplayPreferences>().setMode(DisplayMode.simple);
      await tester.pumpAndSettle();
      final movedSummary = find.byKey(ValueKey(moved.id));
      // Simple mode surfaces both execution state and the move on this card.
      expect(
        find.descendant(of: movedSummary, matching: find.text('Planned')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: movedSummary, matching: find.text('Moved')),
        findsOneWidget,
      );
      await sl<DisplayPreferences>().setMode(DisplayMode.advanced);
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

  testWidgets(
    'E3-2B cancel is read-only and skip disappears only after commit',
    (tester) async {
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
    },
  );

  // A past floating occurrence remains reachable through the real calendar
  // and selected-day skipped recovery route, with no placement-edit bypass.
  testWidgets(
    'missed occurrence can be skipped and restored through calendar',
    (tester) async {
      _wideOccurrenceViewport(tester);
      final cubit = await _setup(_Storage());
      try {
        final repo = sl<ScheduleRepository>();
        final series = (await repo.create(
          id: 'missed-brief',
          target: WorkTarget.task('brief'),
          rule: RecurrenceRule.once(
            calendar: ScheduleCalendar.gregorian,
            anchor: CivilDate(2030, 1, 1),
            time: const ScheduleTime.date(),
          ),
        )).fold((failure) => throw failure, (value) => value);
        await tester.pumpWidget(_host(cubit, GlobalKey()));
        await tester.pumpAndSettle();
        cubit.navigation.select(CivilDate(2030, 1, 1));
        await tester.pumpAndSettle();
        final row = (cubit.state as CalendarRows).rows.singleWhere(
          (value) => value.scheduleId == series.id,
        );
        await _openBrief(tester, row);
        expect(find.text('Execution status: missed'), findsOneWidget);
        expect(find.text('Move this occurrence'), findsNothing);
        await _tapOccurrenceAction(tester, 'Skip missed occurrence');
        await _tapOccurrenceAction(tester, 'Confirm historical change');
        await _tapOccurrenceAction(tester, 'Done');
        expect(find.byKey(ValueKey(row.id)), findsNothing);
        await _openRecovery(tester);
        await _tapOccurrenceAction(tester, 'View skipped occurrence');
        await _tapOccurrenceAction(tester, 'Restore stored occurrence');
        await _tapOccurrenceAction(tester, 'Confirm historical change');
        await _tapOccurrenceAction(tester, 'Done');
        await tester.pageBack();
        await tester.pumpAndSettle();
        final restored = (cubit.state as CalendarRows).rows.singleWhere(
          (value) => value.id == row.id,
        );
        expect(restored.placement, row.placement);
        expect(restored.state, ScheduledOccurrenceState.planned);
        expect(restored.protected, isTrue);
        expect(tester.takeException(), isNull);
      } finally {
        await _close(tester);
      }
    },
  );

  testWidgets(
    'completed occurrence can reopen while historical placement stays read-only',
    (tester) async {
      _wideOccurrenceViewport(tester);
      final cubit = await _setup(_Storage());
      try {
        await tester.pumpWidget(_host(cubit, GlobalKey()));
        await tester.pumpAndSettle();
        cubit.navigation.select(CivilDate(2030, 1, 4));
        await tester.pumpAndSettle();
        final row = _briefAt(cubit, cubit.navigation.day);
        // Use the actual production route and separate explicit confirmation,
        // not an out-of-band repository completion hidden from the user.
        await _openBrief(tester, row);
        final complete = find.text('Complete occurrence');
        await tester.ensureVisible(complete);
        await tester.tap(complete);
        await tester.pumpAndSettle();
        final confirm = find.text('Confirm completion');
        await tester.ensureVisible(confirm);
        await tester.tap(confirm);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Done'));
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        final historical = _briefAt(cubit, cubit.navigation.day);
        expect(historical.state, ScheduledOccurrenceState.completed);
        await _openBrief(tester, historical);
        expect(find.textContaining('read-only.'), findsOneWidget);
        expect(find.text('Move this occurrence'), findsNothing);
        expect(find.text('Skip this occurrence'), findsNothing);
        expect(find.text('Restore occurrence'), findsNothing);
        final reopen = find.text('Reopen occurrence');
        await tester.ensureVisible(reopen);
        await tester.tap(reopen);
        await tester.pumpAndSettle();
        final confirmReopen = find.text('Confirm reopening');
        await tester.ensureVisible(confirmReopen);
        await tester.tap(confirmReopen);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Done'));
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        final reopened = _briefAt(cubit, cubit.navigation.day);
        final observed = await _observeBrief(reopened);
        expect(observed.exception, isNull);
        expect(observed.occurrence.state, ScheduledOccurrenceState.planned);
        expect(observed.occurrence.id, historical.id);
        expect(observed.occurrence.placement, historical.placement);
        expect(observed.occurrence.protected, isTrue);
        expect(tester.takeException(), isNull);
      } finally {
        await _close(tester);
      }
    },
  );

  testWidgets(
    'E3-2B stale tile activation and profile revocation are isolated',
    (tester) async {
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
        expect(
          find.byType(OccurrenceEditor, skipOffstage: false),
          findsOneWidget,
        );
        await _tapOccurrenceAction(tester, 'Skip this occurrence');
        final confirm = tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Confirm change'),
            )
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
    },
  );

  // Exercise the new production route without changing earlier E3 assertions.
  testWidgets(
    '7.6-B production calendar opens exact scoped activity on wide and compact layouts',
    (tester) async {
      _wideOccurrenceViewport(tester);
      await _seedCalendar(_Storage());
      try {
        sl<GoRouter>().go(RoutePaths.calendar);
        await tester.pumpWidget(const MyApp());
        await tester.pumpAndSettle();
        final day = CivilDate(2030, 1, 2).dayNumber(ScheduleCalendar.gregorian);
        // The production calendar has already materialized the visible slot.
        // A finite SQLite read avoids awaiting a newly subscribed observation
        // stream while the widget test's simulated clock is not advancing.
        final selected = await sl<ZamaanDatabase>()
            .customSelect(
              "SELECT id FROM scheduled_occurrences WHERE schedule_id='brief' "
              "AND civil_day=$day AND shape='date' AND retired=0 AND status='planned'",
            )
            .getSingle();
        final occurrenceId = selected.read<String>('id');
        final action = find.byKey(
          ValueKey(('occurrence-activity', occurrenceId)),
        );
        expect(action, findsOneWidget);
        await tester.ensureVisible(action);
        await tester.tap(action.hitTestable());
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Plan the research brief · 2030-01-02'),
          findsOneWidget,
        );
        // Compact layout retains the same explicit identity and scrollable actions.
        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpAndSettle();
        final history = find.byKey(const ValueKey('occurrence-time-history'));
        await tester.ensureVisible(history);
        await tester.tap(history.hitTestable());
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Selected occurrence: Plan the research brief'),
          findsOneWidget,
        );
        await tester.tap(find.text('Add manual entry'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Occurrence: Plan the research brief'),
          findsOneWidget,
        );
        await tester.tap(find.text('Save time'));
        await tester.pumpAndSettle();
        final records = await sl<ZamaanDatabase>()
            .customSelect(
              'SELECT occurrence_id, task_id, subtask_id, source FROM time_sessions',
            )
            .get();
        final saved = records.single;
        expect(saved.read<String>('occurrence_id'), occurrenceId);
        expect(saved.read<String>('task_id'), 'brief');
        expect(saved.readNullable<String>('subtask_id'), isNull);
        expect(saved.read<String>('source'), 'manual');
        await tester.pageBack();
        await tester.pumpAndSettle();
        final quantity = find.byKey(
          const ValueKey('occurrence-quantity-activity'),
        );
        await tester.ensureVisible(quantity);
        await tester.tap(quantity.hitTestable());
        await tester.pumpAndSettle();
        expect(
          find.text(
            'No existing occurrence quantity goal for this task or subtask.',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        // Return through the production shell at the actual compact viewport.
        // The old fixture stopped before exercising the shared navigation bar.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(AppBar, 'Occurrence activity'),
          findsOneWidget,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(CalendarView), findsOneWidget);
        // Reopen the same slot from Persian Calendar. The activity header
        // must keep its civil date in year-month-day order with Persian digits.
        tester.view.physicalSize = const Size(1280, 960);
        await tester.pumpWidget(const MyApp(locale: Locale('fa')));
        await tester.pumpAndSettle();
        await Scrollable.ensureVisible(tester.element(action), alignment: .4);
        await tester.pumpAndSettle();
        await tester.tap(action.hitTestable());
        await tester.pumpAndSettle();
        final persianActivityBar = find.widgetWithText(AppBar, 'فعالیت رخداد');
        expect(persianActivityBar, findsOneWidget);
        expect(
          find.textContaining(
            'Plan the research brief · \u2066۲۰۳۰-۰۱-۰۲\u2069',
          ),
          findsOneWidget,
        );
        await tester.tap(
          find.descendant(
            of: persianActivityBar,
            matching: find.byType(BackButton),
          ),
        );
        await tester.pumpAndSettle();
        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpWidget(const MyApp(locale: Locale('en')));
        await tester.pumpAndSettle();
        final bar = find.byType(BottomAppBar);
        expect(bar, findsOneWidget);
        // Report a layout exception independently of the destination finder.
        expect(tester.takeException(), isNull, reason: 'Compact home shell');
        final barBounds = tester.getRect(bar);
        // A tooltip finder depends on widget implementation details. Use the
        // production route key, then verify the visible label and actual tap
        // surface separately. Neither translation nor ellipsis changes identity.
        for (final (path, label) in [
          (RoutePaths.tasks, 'Tasks'),
          (RoutePaths.projects, 'Organize'),
          (RoutePaths.calendar, 'Calendar'),
          (RoutePaths.history, 'History'),
          (RoutePaths.reports, 'Reports'),
        ]) {
          final destination = find.byKey(ValueKey(('home-nav', path)));
          expect(destination, findsOneWidget, reason: 'Destination $path');
          expect(
            find.ancestor(of: destination, matching: bar),
            findsOneWidget,
            reason: '$path belongs to the compact bottom bar',
          );
          expect(
            find.descendant(of: destination, matching: find.text(label)),
            findsOneWidget,
            reason: 'Label for $path',
          );
          final tapTarget = find.descendant(
            of: destination,
            matching: find.byType(InkWell),
          );
          expect(tapTarget, findsOneWidget, reason: 'Tap surface for $path');
          expect(
            tester.widget<InkWell>(tapTarget).onTap,
            isNotNull,
            reason: 'Enabled navigation for $path',
          );
          final bounds = tester.getRect(destination);
          expect(
            bounds.left,
            greaterThanOrEqualTo(barBounds.left),
            reason: '$path left edge',
          );
          expect(
            bounds.right,
            lessThanOrEqualTo(barBounds.right),
            reason: '$path right edge',
          );
          expect(
            bounds.top,
            greaterThanOrEqualTo(barBounds.top),
            reason: '$path top edge',
          );
          expect(
            bounds.bottom,
            lessThanOrEqualTo(barBounds.bottom),
            reason: '$path bottom edge',
          );
          expect(
            tapTarget.hitTestable(),
            findsOneWidget,
            reason: '$path is reachable',
          );
        }
        expect(tester.takeException(), isNull);
      } finally {
        await _closeOccurrenceActivityFixture(tester);
      }
    },
  );

  // Direct task entry must work without visiting Calendar. Two overlapping
  // series are deliberately identical in placement but distinct in identity.
  testWidgets(
    '7.6-B R7 target-first picker preserves exact association and global history label',
    (tester) async {
      _wideOccurrenceViewport(tester);
      tester.view.physicalSize = const Size(390, 844);
      await _seedCalendar(_Storage());
      try {
        final repo = sl<ScheduleRepository>();
        (await repo.create(
          id: 'brief-other',
          target: WorkTarget.task('brief'),
          rule: RecurrenceRule.once(
            calendar: ScheduleCalendar.gregorian,
            anchor: CivilDate(2030, 1, 2),
            time: const ScheduleTime.date(),
          ),
        )).fold((failure) => throw failure, (_) {});
        final router = sl<GoRouter>();
        router.go(RoutePaths.tasks);
        await tester.pumpWidget(const MyApp());
        await tester.pumpAndSettle();
        final entry = find.byKey(
          const ValueKey(('task-occurrence-activity', 'brief')),
        );
        await _r9Tap(tester, entry);
        expect(find.text('Select occurrence'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('activity-picker-target')),
          findsNothing,
        );
        final date = find.byKey(const ValueKey('activity-picker-date'));
        await tester.enterText(date, '2030-02-30');
        await tester.ensureVisible(find.text('Find occurrences'));
        await tester.tap(find.text('Find occurrences').hitTestable());
        await tester.pumpAndSettle();
        expect(find.text('Invalid Gregorian date.'), findsOneWidget);
        await tester.ensureVisible(date);
        await tester.enterText(date, '2030-01-02');
        await tester.ensureVisible(find.text('Find occurrences'));
        await tester.tap(find.text('Find occurrences').hitTestable());
        await tester.pumpAndSettle();
        final day = CivilDate(2030, 1, 2).dayNumber(ScheduleCalendar.gregorian);
        final committed = await sl<ZamaanDatabase>()
            .customSelect(
              "SELECT id,schedule_id FROM scheduled_occurrences WHERE schedule_id IN ('brief','brief-other') AND civil_day=$day AND retired=0",
            )
            .get();
        expect(committed, hasLength(2));
        final chosen = committed
            .singleWhere(
              (row) => row.read<String>('schedule_id') == 'brief-other',
            )
            .read<String>('id');
        final other = committed
            .singleWhere((row) => row.read<String>('schedule_id') == 'brief')
            .read<String>('id');
        final choice = find.byKey(ValueKey(('activity-picker-slot', chosen)));
        final alternate = find.byKey(ValueKey(('activity-picker-slot', other)));
        final scroll = find
            .descendant(
              of: find.byKey(const ValueKey('activity-picker-list')),
              matching: find.byType(Scrollable),
            )
            .first;
        // Both independently persisted identities must be offered; the list is lazy.
        await tester.scrollUntilVisible(alternate, 80, scrollable: scroll);
        expect(alternate, findsOneWidget);
        // Return to the top so the chosen row can precede or follow the first.
        await tester.drag(scroll, const Offset(0, 1000));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(choice, 80, scrollable: scroll);
        expect(choice, findsOneWidget);
        await tester.ensureVisible(choice);
        await tester.tap(choice.hitTestable());
        await tester.pumpAndSettle();
        expect(find.textContaining('Series brief-other'), findsOneWidget);
        final history = find.byKey(const ValueKey('occurrence-time-history'));
        await tester.ensureVisible(history);
        await tester.tap(history.hitTestable());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add manual entry'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save time'));
        await tester.pumpAndSettle();
        final saved = await sl<ZamaanDatabase>()
            .customSelect(
              'SELECT occurrence_id,task_id,subtask_id FROM time_sessions',
            )
            .getSingle();
        expect(saved.read<String>('occurrence_id'), chosen);
        expect(saved.read<String>('task_id'), 'brief');
        expect(saved.readNullable<String>('subtask_id'), isNull);
        // Explicit route return keeps the test's composition disposal bounded.
        for (var depth = 0; depth < 3; depth++) {
          await tester.pageBack();
          await tester.pumpAndSettle();
        }
        router.go(RoutePaths.history);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Occurrence: 2030-01-02 (Gregorian)'),
          findsOneWidget,
        );
        expect(find.textContaining('Series brief-other'), findsOneWidget);
        final global = find.byKey(const ValueKey('history-select-occurrence'));
        await tester.ensureVisible(global);
        await tester.tap(global.hitTestable());
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('activity-picker-target')),
          findsOneWidget,
        );
        final search = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Find occurrences'),
        );
        expect(
          search.onPressed,
          isNull,
          reason: 'No global target is inferred',
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      } finally {
        await _closeOccurrenceActivityFixture(tester);
      }
    },
  );

  // A plan alone is retained evidence for the exact saved slot. Use the
  // production editor, archive the child, then reopen its plan through the
  // historical picker without recording timer, manual time or quantity work.
  testWidgets('saved occurrence opens an effort-only plan for review', (
    tester,
  ) async {
    _wideOccurrenceViewport(tester);
    await _seedCalendar(_Storage());
    try {
      await _r9SeedChildSlot();
      sl<GoRouter>().go(RoutePaths.tasks);
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      Future<void> tap(String label) => _r9Tap(tester, find.text(label));
      await _r9Tap(tester, _dashboardTaskTitle('review', 'Design review'));
      await _r9Tap(tester, find.byTooltip('Subtask goals'));
      await tap('Select occurrence activity');
      final id = await _r9PickSlot(tester, 'r9-child');
      await tap('Edit planned minutes');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Total minutes'),
        '۳۵',
      );
      await tap('Save');
      expect(find.text('Planned effort · 35m 0s'), findsOneWidget);
      await _r9Back(tester);
      final lifecycle = sl<WorkLifecycleRepository>();
      final child = WorkTarget.subtask('notes');
      final review = (await lifecycle.review(child))
          .fold((f) => throw f, (v) => v);
      final archived = await lifecycle.change(
        child,
        WorkLifecycleAction.archive,
        review,
        current: () => true,
      );
      expect(archived.isRight(), isTrue);
      await tap('Saved occurrences');
      await _r9Tap(
        tester,
        find.byKey(ValueKey(('saved-activity-occurrence', id))),
      );
      expect(find.text('Planned effort · 35m 0s'), findsOneWidget);
      expect(find.text('Recorded time · 0m 0s'), findsOneWidget);
      expect(find.text('Edit planned minutes'), findsNothing);
      expect(tester.takeException(), isNull);
    } finally {
      await _closeOccurrenceActivityFixture(tester);
    }
  });

  // Create activity before defining a duration goal. Navigate back through
  // production DI, revise the definition and reconcile the earlier work by ID.
  testWidgets(
    '7.6-C saved child duration requires explicit historical review',
    (tester) async {
      _wideOccurrenceViewport(tester);
      await _seedCalendar(_Storage());
      try {
        await _r9SeedChildSlot();
        sl<GoRouter>().go(RoutePaths.tasks);
        await tester.pumpWidget(const MyApp());
        await tester.pumpAndSettle();
        Future<void> tap(String label) => _r9Tap(tester, find.text(label));
        await _r9Tap(tester, _dashboardTaskTitle('review', 'Design review'));
        await _r9Tap(tester, find.byTooltip('Subtask goals'));
        await tap('Select occurrence activity');
        final id = await _r9PickSlot(tester, 'r9-child');
        await tap('Add time / view time history');
        await tap('Add manual entry');
        await tap('Save time');
        for (var i = 0; i < 3; i++) {
          await _r9Back(tester);
        }
        await _r9Tap(tester, find.byKey(const ValueKey('duration-occurrence')));
        await tester.enterText(
          find.byKey(const ValueKey('duration-target')),
          '1',
        );
        await tap('Add duration goal');
        await tap('Target history & edit');
        await tester.enterText(find.byType(TextField).first, '120');
        await tap('Review revision');
        await tap('Confirm revision');
        expect(find.text('Duration target: 120m 0s'), findsOneWidget);
        await tap('Select occurrence activity');
        await tap('Saved occurrences');
        await _r9Tap(
          tester,
          find.byKey(ValueKey(('saved-activity-occurrence', id))),
        );
        expect(
          find.textContaining('New activity is unavailable'),
          findsOneWidget,
        );
        await _r9Tap(
          tester,
          find.byKey(const ValueKey('occurrence-quantity-activity')),
        );
        expect(find.textContaining('Attainment unknown'), findsOneWidget);
        await tap('Choose historical target');
        expect(find.text('Confirm assignment'), findsNothing);
        await tap('Revision 1 · 1m 0s');
        await tap('Cancel');
        final db = sl<ZamaanDatabase>();
        expect(
          await db.customSelect('SELECT * FROM occurrence_goal_bindings').get(),
          isEmpty,
        );
        await tap('Choose historical target');
        await tap('Revision 1 · 1m 0s');
        await tap('Confirm assignment');
        expect(find.text('Retained target revision 1'), findsOneWidget);
        expect(find.textContaining('Target reached'), findsOneWidget);
        expect(
          (await db
                  .customSelect(
                    'SELECT occurrence_id FROM occurrence_goal_bindings',
                  )
                  .getSingle())
              .read<String>('occurrence_id'),
          id,
        );
        for (var i = 0; i < 5; i++) {
          await _r9Back(tester);
        }
      } finally {
        await _closeOccurrenceActivityFixture(tester);
      }
    },
  );

  // A synthetic pre-binding entry in this fixture's memory database survives
  // a zero-net correction, failed assignment, retry and competing assignment.
  testWidgets('7.6-C cancelled quantity history permits reconciliation only', (
    tester,
  ) async {
    _wideOccurrenceViewport(tester);
    await _seedCalendar(_Storage());
    try {
      await _r9SeedChildSlot();
      final goals = sl<TaskGoalRepository>();
      final unit = QuantityUnit(id: 'pages', label: 'pages');
      expect((await goals.createUnit(unit)).isRight(), isTrue);
      final original = (await goals.create(
        id: 'c-pages',
        target: WorkTarget.subtask('notes'),
        scope: TaskGoalScope.occurrence,
        value: QuantityGoalTarget(minorUnits: 2, unitId: unit.id),
      )).fold((f) => throw f, (v) => v);
      final revised = (await goals.revise(
        original,
        QuantityGoalTarget(minorUnits: 4, unitId: unit.id),
      )).fold((f) => throw f, (v) => v);
      sl<GoRouter>().go(RoutePaths.tasks);
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      Future<void> tap(String label) => _r9Tap(tester, find.text(label));
      await _r9Tap(tester, _dashboardTaskTitle('review', 'Design review'));
      await _r9Tap(tester, find.byTooltip('Subtask goals'));
      await tap('Select occurrence activity');
      final id = await _r9PickSlot(tester, 'r9-child');
      await _r9Back(tester);
      final db = sl<ZamaanDatabase>();
      await db.customStatement(
        "INSERT INTO goal_progress VALUES ('old',?,?,1,?,3,NULL,0)",
        [original.ownerId, original.id, id],
      );
      await db.customStatement(
        "UPDATE scheduled_occurrences SET status='cancelled' WHERE id=?",
        [id],
      );
      await tap('Saved occurrences');
      await _r9Tap(
        tester,
        find.byKey(ValueKey(('saved-activity-occurrence', id))),
      );
      await _r9Tap(
        tester,
        find.byKey(const ValueKey('occurrence-quantity-activity')),
      );
      expect(find.text('Recorded: 3 pages'), findsOneWidget);
      final record = find.widgetWithText(
        FilledButton,
        'Record occurrence quantity',
      );
      expect(tester.widget<FilledButton>(record).onPressed, isNull);
      await tester.enterText(
        find.byKey(const ValueKey('occurrence-quantity-amount')),
        '3',
      );
      await tap('Subtract correction amount');
      expect(find.text('Recorded: 0 pages'), findsOneWidget);
      expect(find.textContaining('Attainment unknown'), findsOneWidget);
      await tap('Choose historical target');
      await tap('Revision 2 (current) · 4 pages');
      await db.customStatement(
        "CREATE TEMP TRIGGER fail_binding BEFORE INSERT ON occurrence_goal_bindings BEGIN SELECT RAISE(ABORT,'test'); END",
      );
      await tap('Confirm assignment');
      expect(find.byKey(const ValueKey('goal-error')), findsOneWidget);
      expect(
        await db.customSelect('SELECT * FROM occurrence_goal_bindings').get(),
        isEmpty,
      );
      await db.customStatement('DROP TRIGGER fail_binding');
      await tap('Confirm assignment');
      expect(find.text('Retained target revision 2'), findsOneWidget);
      expect(tester.widget<FilledButton>(record).onPressed, isNull);
      final authority = sl<OccurrenceGoalRepository>();
      expect(
        (await authority.assignHistoricalTarget(revised, id)).isRight(),
        isTrue,
      );
      expect(
        (await authority.assignHistoricalTarget(original, id)).isLeft(),
        isTrue,
      );
      final rows = (await goals.history(original.id))
          .fold((f) => throw f, (v) => v);
      expect(rows.length, 2);
      expect(
        rows.every((r) => r.goalRevision == 1 && r.occurrenceId == id),
        isTrue,
      );
      expect(
        (await db
                .customSelect(
                  "SELECT status FROM scheduled_occurrences WHERE schedule_id='r9-child'",
                )
                .getSingle())
            .read<String>('status'),
        'cancelled',
      );
      for (var i = 0; i < 5; i++) {
        await _r9Back(tester);
      }
    } finally {
      await _closeOccurrenceActivityFixture(tester);
    }
  });

  // Exercise the real saved-child timer dialog and its direct occurrence entry.
  // A sibling/parent or task-only association must never substitute for the
  // selected child slot, even through pause/resume and the return to its form.
  testWidgets('7.6-B R9 subtask timer retains exact selected occurrence', (
    tester,
  ) async {
    _wideOccurrenceViewport(tester);
    await _seedCalendar(_Storage());
    try {
      await _r9SeedChildSlot();
      sl<GoRouter>().go(RoutePaths.tasks);
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await _r9Tap(tester, _dashboardTaskTitle('review', 'Design review'));
      await _r9Tap(tester, find.byTooltip('Subtask timer'));
      final dialog = find.byType(AlertDialog);
      expect(dialog, findsOneWidget);
      await _r9Tap(
        tester,
        find.descendant(
          of: dialog,
          matching: find.text('Select occurrence activity'),
        ),
      );
      expect(
        find.byKey(const ValueKey('activity-picker-target')),
        findsNothing,
      );
      final id = await _r9PickSlot(tester, 'r9-child');
      await _r9Tap(tester, find.byKey(const ValueKey('start-subtask-notes')));
      final db = sl<ZamaanDatabase>();
      final saved = await db
          .customSelect(
            'SELECT id,occurrence_id,task_id,subtask_id,state FROM time_sessions',
          )
          .getSingle();
      expect(saved.read<String>('occurrence_id'), id);
      expect(saved.readNullable<String>('task_id'), isNull);
      expect(saved.read<String>('subtask_id'), 'notes');
      expect(saved.read<String>('state'), 'running');
      final sessionId = saved.read<String>('id');
      await _r9Tap(tester, find.byKey(ValueKey('pause-$sessionId')));
      final paused = await db
          .customSelect('SELECT state,occurrence_id FROM time_sessions')
          .getSingle();
      expect(paused.read<String>('state'), 'paused');
      expect(paused.read<String>('occurrence_id'), id);
      await _r9Tap(tester, find.byKey(ValueKey('resume-$sessionId')));
      await _r9Tap(tester, find.byKey(ValueKey('stop-$sessionId')));
      final stopped = await db
          .customSelect(
            'SELECT id,state,occurrence_id,subtask_id FROM time_sessions',
          )
          .getSingle();
      expect(stopped.read<String>('id'), sessionId);
      expect(stopped.read<String>('state'), 'stopped');
      expect(stopped.read<String>('occurrence_id'), id);
      expect(stopped.read<String>('subtask_id'), 'notes');
      expect(
        (await db
                .customSelect(
                  "SELECT status FROM scheduled_occurrences WHERE schedule_id='r9-child'",
                )
                .getSingle())
            .read<String>('status'),
        'planned',
      );
      expect(
        (await db
                .customSelect(
                  "SELECT status_code FROM subtasks WHERE id='notes'",
                )
                .getSingle())
            .read<String>('status_code'),
        'pending',
      );
      await _r9Back(tester); // activity -> picker
      await _r9Back(tester); // picker -> timer dialog
      await _r9Tap(tester, find.widgetWithText(TextButton, 'Close'));
      expect(find.text('Edit task'), findsOneWidget);
      await _r9Back(tester);
      // This fixture returns to Tasks at 1280 logical pixels. The adaptive
      // shell uses its labeled sidebar here, not the compact bottom bar.
      final sidebar = find.byKey(const ValueKey('home-sidebar'));
      expect(sidebar, findsOneWidget);
      expect(find.byType(BottomAppBar), findsNothing);
      expect(
        sl<GoRouter>().routeInformationProvider.value.uri.path,
        RoutePaths.tasks,
      );
      final tasks = find.byKey(const ValueKey(('home-nav', RoutePaths.tasks)));
      expect(tasks, findsOneWidget);
      expect(find.ancestor(of: tasks, matching: sidebar), findsOneWidget);
      final tapTarget = find.descendant(
        of: tasks,
        matching: find.byType(InkWell),
      );
      expect(tapTarget, findsOneWidget);
      expect(tester.widget<InkWell>(tapTarget).onTap, isNotNull);
      expect(tapTarget.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      await _closeOccurrenceActivityFixture(tester);
    }
  });

  // Seed the existing
  // repository contract, then exercise the user-facing quantity workflow and
  // check exact signed minor units, retained revisions and child isolation.
  testWidgets('7.6-B R9 subtask goals record and correct retained quantity', (
    tester,
  ) async {
    _wideOccurrenceViewport(tester);
    await _seedCalendar(_Storage());
    try {
      await _r9SeedChildSlot();
      final goals = sl<TaskGoalRepository>();
      final unit = QuantityUnit(
        id: 'r9-pages',
        label: 'R9 pages',
        decimalPlaces: 2,
      );
      expect((await goals.createUnit(unit)).isRight(), isTrue);
      final child = (await goals.create(
        id: 'r9-child-goal',
        target: WorkTarget.subtask('notes'),
        scope: TaskGoalScope.occurrence,
        value: QuantityGoalTarget(minorUnits: 100, unitId: unit.id),
      )).fold((failure) => throw failure, (value) => value);
      final parent = (await goals.create(
        id: 'r9-parent-goal',
        target: WorkTarget.task('review'),
        scope: TaskGoalScope.occurrence,
        value: QuantityGoalTarget(minorUnits: 900, unitId: unit.id),
      )).fold((failure) => throw failure, (value) => value);
      sl<GoRouter>().go(RoutePaths.tasks);
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await _r9Tap(tester, _dashboardTaskTitle('review', 'Design review'));
      await _r9Tap(tester, find.byTooltip('Subtask goals'));
      expect(find.text('Quantity target: 1.00 R9 pages'), findsOneWidget);
      expect(find.text('Quantity target: 9.00 R9 pages'), findsNothing);
      await _r9Tap(
        tester,
        find.byKey(const ValueKey('goals-select-occurrence')),
      );
      final id = await _r9PickSlot(tester, 'r9-child');
      await _r9Tap(
        tester,
        find.byKey(const ValueKey('occurrence-quantity-activity')),
      );
      final amount = find.byKey(const ValueKey('occurrence-quantity-amount'));
      await _r9Reveal(tester, amount);
      expect(find.text('Preview target revision 1'), findsOneWidget);
      await tester.enterText(amount, '1.25');
      await _r9Tap(tester, find.text('Record occurrence quantity'));
      final occurrenceGoals = sl<OccurrenceGoalRepository>();
      var snapshot = (await occurrenceGoals.occurrenceProgress(
        child.id,
        id,
      )).fold((failure) => throw failure, (value) => value);
      expect(snapshot.target!.revision, 1);
      expect((snapshot.progress as QuantityProgress).minorUnits, 125);
      expect(find.text('Target reached · 125%'), findsOneWidget);
      final first = (await goals.history(child.id))
          .fold((failure) => throw failure, (value) => value.single);
      expect(first.occurrenceId, id);
      expect(first.goalRevision, 1);
      expect(first.delta, 125);
      // Revision two is current but the occurrence's first binding is immutable.
      expect(
        (await goals.revise(
          child,
          QuantityGoalTarget(minorUnits: 300, unitId: unit.id),
        )).isRight(),
        isTrue,
      );
      await tester.pumpAndSettle();
      expect(find.text('Retained target revision 1'), findsOneWidget);
      await _r9Reveal(tester, amount);
      await tester.enterText(amount, '1.25');
      await _r9Tap(tester, find.text('Subtract correction amount'));
      snapshot = (await occurrenceGoals.occurrenceProgress(
        child.id,
        id,
      )).fold((failure) => throw failure, (value) => value);
      expect(snapshot.target!.revision, 1);
      expect((snapshot.progress as QuantityProgress).minorUnits, 0);
      await _r9Reveal(tester, amount);
      await tester.enterText(amount, '0.75');
      await _r9Tap(tester, find.text('Record occurrence quantity'));
      final records = (await goals.history(child.id))
          .fold((failure) => throw failure, (value) => value);
      expect(records, hasLength(3));
      expect(
        records.every((row) => row.occurrenceId == id && row.goalRevision == 1),
        isTrue,
      );
      final correction = records.singleWhere((row) => row.correctionOf != null);
      expect(correction.correctionOf, first.id);
      expect(correction.delta, -125);
      expect(
        records
            .where((row) => row.correctionOf == null)
            .map((row) => row.delta),
        unorderedEquals([125, 75]),
      );
      snapshot = (await occurrenceGoals.occurrenceProgress(
        child.id,
        id,
      )).fold((failure) => throw failure, (value) => value);
      expect(snapshot.target!.revision, 1);
      expect((snapshot.progress as QuantityProgress).minorUnits, 75);
      expect(
        (await goals.history(parent.id))
            .fold((failure) => throw failure, (value) => value),
        isEmpty,
      );
      final db = sl<ZamaanDatabase>();
      expect(
        (await db
                .customSelect(
                  "SELECT status FROM scheduled_occurrences WHERE schedule_id='r9-child'",
                )
                .getSingle())
            .read<String>('status'),
        'planned',
      );
      expect(
        (await db
                .customSelect(
                  "SELECT status_code FROM subtasks WHERE id='notes'",
                )
                .getSingle())
            .read<String>('status_code'),
        'pending',
      );
      expect(
        await db.customSelect('SELECT id FROM time_sessions').get(),
        isEmpty,
      );
      await _r9Back(tester); // quantity -> activity
      await _r9Back(tester); // activity -> picker
      await _r9Back(tester); // picker -> goals
      await _r9Reveal(tester, find.text('Quantity target: 3.00 R9 pages'));
      await _r9Back(tester); // goals -> form
      await _r9Back(tester); // form -> tasks
    } finally {
      await _closeOccurrenceActivityFixture(tester);
    }
  });

  // Use the real production router and its activity factories. The host
  // injects RTL/large text only; this does not assert Persian localization.
  // A global picker must require a target, retain the civil day on calendar
  // switch and preserve the chosen association across responsive resizing.
  testWidgets('7.6-B R9 global picker RTL large text and Jalali date', (
    tester,
  ) async {
    _wideOccurrenceViewport(tester);
    tester.view.physicalSize = const Size(390, 844);
    await _seedCalendar(_Storage());
    try {
      final router = sl<GoRouter>();
      router.go(RoutePaths.history);
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          theme: ZamaanDesign.light,
          builder: (context, child) => DisplayModeScope(
            preferences: sl<DisplayPreferences>(),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(1.5)),
                child: child!,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final bar = find.byType(BottomAppBar);
      final bounds = tester.getRect(bar);
      for (final path in [
        RoutePaths.tasks,
        RoutePaths.projects,
        RoutePaths.calendar,
        RoutePaths.history,
        RoutePaths.reports,
      ]) {
        final nav = find.byKey(ValueKey(('home-nav', path)));
        expect(nav, findsOneWidget);
        final rect = tester.getRect(nav);
        expect(rect.left, greaterThanOrEqualTo(bounds.left));
        expect(rect.right, lessThanOrEqualTo(bounds.right));
        expect(rect.top, greaterThanOrEqualTo(bounds.top));
        expect(rect.bottom, lessThanOrEqualTo(bounds.bottom));
        expect(
          find
              .descendant(of: nav, matching: find.byType(InkWell))
              .hitTestable(),
          findsOneWidget,
        );
      }
      await _r9Tap(
        tester,
        find.byKey(const ValueKey('history-select-occurrence')),
      );
      final search = find.widgetWithText(FilledButton, 'Find occurrences');
      expect(search, findsOneWidget);
      expect(tester.widget<FilledButton>(search).onPressed, isNull);
      final target = find.byKey(const ValueKey('activity-picker-target'));
      await _r9Reveal(tester, target);
      expect(Directionality.of(tester.element(target)), TextDirection.rtl);
      expect(MediaQuery.textScalerOf(tester.element(target)).scale(10), 15);
      await _r9Tap(tester, target);
      await _r9Tap(tester, find.text('Plan the research brief').last);
      final date = find.byKey(const ValueKey('activity-picker-date'));
      await _r9Reveal(tester, date);
      await tester.enterText(date, '2030-01-02');
      await _r9Tap(
        tester,
        find.byKey(const ValueKey('activity-picker-calendar')),
      );
      await _r9Tap(tester, find.text('Jalali').last);
      final day = CivilDate(2030, 1, 2).dayNumber(ScheduleCalendar.gregorian);
      final jalali = ScheduleCalendar.jalali.dateFromDayNumber(day).coordinate;
      expect(tester.widget<TextField>(date).controller!.text, jalali);
      final selected = await _r9PickSlot(tester, 'brief', setDate: false);
      expect(find.textContaining('$jalali (Jalali)'), findsOneWidget);
      // Resizing an open route must not reconstruct or replace its selection.
      tester.view.physicalSize = const Size(1280, 1000);
      await tester.pumpAndSettle();
      expect(find.textContaining('Series brief'), findsOneWidget);
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(find.textContaining('$jalali (Jalali)'), findsOneWidget);
      await _r9Tap(
        tester,
        find.byKey(const ValueKey('occurrence-time-history')),
      );
      expect(find.textContaining('Selected occurrence:'), findsOneWidget);
      await _r9Back(tester);
      await _r9Back(tester);
      await _r9Back(tester);
      final db = sl<ZamaanDatabase>();
      expect(
        (await db
                .customSelect(
                  "SELECT id FROM scheduled_occurrences WHERE schedule_id='brief' AND retired=0",
                )
                .get())
            .any((row) => row.read<String>('id') == selected),
        isTrue,
      );
      expect(
        await db.customSelect('SELECT id FROM time_sessions').get(),
        isEmpty,
      );
      expect(
        await db.customSelect('SELECT id FROM goal_progress').get(),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    } finally {
      await _closeOccurrenceActivityFixture(tester);
    }
  });

  testWidgets(
    'E3-2B production router composes the editor and returns to calendar',
    (tester) async {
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
        final editor = tester.widget<OccurrenceEditor>(
          find.byType(OccurrenceEditor),
        );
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
    },
  );
}
