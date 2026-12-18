part of 'calendar_workspace_test.dart';

/// Returns the real repository's current definition for an owned target.
Future<ScheduleDefinition> _seriesDefinition(
  WorkTarget target,
  String id,
) async {
  final values = (await sl<ScheduleRepository>().forTarget(target))
      .fold((failure) => throw failure, (definitions) => definitions);
  return values.singleWhere((definition) => definition.id == id);
}

/// Locates the sibling series action, not the primary occurrence InkWell.
Finder _seriesAction(String occurrenceId) =>
    find.byKey(ValueKey(('series', occurrenceId)));

/// Opens the actual agenda action and asserts the exact pinned route context.
Future<SeriesEditor> _openCalendarSeries(
  WidgetTester tester,
  ScheduleOccurrence row, {
  bool wholeOnly = false,
}) async {
  final action = _seriesAction(row.id);
  expect(action, findsOneWidget);
  await tester.ensureVisible(action);
  await tester.pumpAndSettle();
  await tester.tap(action.hitTestable());
  await tester.pumpAndSettle();
  final editor = tester.widget<SeriesEditor>(find.byType(SeriesEditor));
  expect(editor.occurrenceId, wholeOnly ? null : row.id);
  expect(editor.schedule.id, row.scheduleId);
  expect(editor.schedule.ownerId, sl<CurrentUserProvider>().userId);
  expect(identical(editor.edits, sl<ScheduleEdits>()), isTrue);
  expect(identical(editor.identity, sl<CurrentUserProvider>()), isTrue);
  return editor;
}

/// Changes one real input through Flutter's text pipeline and settles the form.
Future<void> _editSeriesField(
  WidgetTester tester,
  ScheduleField field,
  String value,
) async {
  final input = find.byKey(ValueKey(field));
  expect(input, findsOneWidget);
  await tester.ensureVisible(input);
  await tester.enterText(input, value);
  await tester.pumpAndSettle();
}

/// Exercises production navigation and real SQLite commits. The calendar state
/// is never replaced by a fixture after a command; all observations are from
/// normal committed input and placement streams.
void _seriesIntegrationCases() {
  testWidgets('E3-3C3 suffix commit uses original cut and calendar stream', (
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
      final filters = nav.filters;
      final row = _briefAt(cubit, day);
      final target = WorkTarget.task('brief');
      final before = await _seriesDefinition(target, 'brief');
      final editor = await _openCalendarSeries(tester, row);
      expect(editor.schedule, before);
      expect(identical(editor.clock, nav.clock), isTrue);
      expect(find.byType(OccurrenceEditor, skipOffstage: false), findsNothing);
      // Preview inherited ending first, then shorten the suffix to two slots
      // without changing its anchor or original occurrence identity.
      await _tapOccurrenceAction(tester, 'Preview changes');
      expect(
        find.textContaining(
          'Original slot: ${row.original!.date.coordinate} (Gregorian)',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('Remaining suffix occurrences: 4'),
        findsOneWidget,
      );
      expect(await _seriesDefinition(target, 'brief'), before);
      await _tapOccurrenceAction(tester, 'Cancel preview');
      await _tapOccurrenceAction(tester, 'Inherit remaining ending');
      await _tapOccurrenceAction(tester, 'No end');
      await tester.tap(find.text('After a count').last);
      await tester.pumpAndSettle();
      await _editSeriesField(tester, ScheduleField.count, '2');
      await _tapOccurrenceAction(tester, 'Preview changes');
      expect(
        find.textContaining('Remaining suffix occurrences: 2'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Stored anchor-relative count: 3'),
        findsOneWidget,
      );
      expect(await _seriesDefinition(target, 'brief'), before);
      await _tapOccurrenceAction(tester, 'Confirm changes');
      expect(find.text('Series changes saved.'), findsOneWidget);
      final committed = await _seriesDefinition(target, 'brief');
      expect(committed.revision, before.revision + 1);
      expect(committed.rule.occurrenceLimit, 3);
      final afterCommit = cubit.state as CalendarRows;
      expect(afterCommit.sources['brief']!.definition, committed);
      await _tapOccurrenceAction(tester, 'Done');
      expect(identical(cubit.state, afterCommit), isTrue);
      expect(find.byType(SeriesEditor, skipOffstage: false), findsNothing);
      expect(nav.day, day);
      expect(nav.filters, filters);
      expect(nav.visiblePage, CalendarPage.calendar);
      expect(nav.advanced, isTrue);
      final state = cubit.state as CalendarRows;
      expect(state.sources['brief']!.definition, committed);
      expect(_briefAt(cubit, day).nominalKey, row.nominalKey);
      expect(
        state.rows.where((value) => value.scheduleId == 'brief').length,
        3,
      );
      expect(tester.takeException(), isNull);
    } finally {
      await _close(tester);
    }
  });

  testWidgets('E3-3C3 whole-only once series commits through calendar stream', (
    tester,
  ) async {
    _wideOccurrenceViewport(tester);
    // Use a separate once-only schedule on an existing owned task. Do not
    // revise the other fixture's recurrence or manufacture a calendar row.
    final cubit = await _setup(_Storage());
    try {
      final nav = cubit.navigation;
      final target = WorkTarget.task('brief');
      final rule = RecurrenceRule.once(
        calendar: ScheduleCalendar.gregorian,
        anchor: CivilDate(2030, 1, 5),
        time: const ScheduleTime.date(),
      );
      final before = (await sl<ScheduleRepository>().create(
        id: 'once-series',
        target: target,
        rule: rule,
      )).fold((failure) => throw failure, (value) => value);
      await tester.pumpWidget(_host(cubit, GlobalKey()));
      await tester.pumpAndSettle();
      nav.select(CivilDate(2030, 1, 5));
      await tester.pumpAndSettle();
      final selected = nav.day;
      final row = (cubit.state as CalendarRows).rows.singleWhere(
        (value) => value.scheduleId == 'once-series',
      );
      await _openCalendarSeries(tester, row, wholeOnly: true);
      expect(find.text('This and future occurrences'), findsNothing);
      expect(find.text('Entire series'), findsOneWidget);
      await _editSeriesField(tester, ScheduleField.date, '2030-01-07');
      await _tapOccurrenceAction(tester, 'Preview changes');
      expect(find.textContaining('Stored rows:'), findsOneWidget);
      expect(await _seriesDefinition(target, 'once-series'), before);
      await _tapOccurrenceAction(tester, 'Confirm changes');
      final committed = await _seriesDefinition(target, 'once-series');
      expect(committed.revision, before.revision + 1);
      expect(committed.rule.anchor, CivilDate(2030, 1, 7));
      await _tapOccurrenceAction(tester, 'Done');
      expect(nav.day, selected);
      expect(find.byKey(ValueKey(row.id)), findsNothing);
      final state = cubit.state as CalendarRows;
      expect(state.sources['once-series']!.definition, committed);
      expect(
        state.rows
            .singleWhere((value) => value.scheduleId == 'once-series')
            .placement
            .civilDay,
        selected + 2,
      );
      expect(tester.takeException(), isNull);
    } finally {
      await _close(tester);
    }
  });

  testWidgets('E3-3C3 moved cut and duplicate activation retain one route', (
    tester,
  ) async {
    _wideOccurrenceViewport(tester);
    final cubit = await _setup(_Storage());
    try {
      final nav = cubit.navigation;
      await tester.pumpWidget(_host(cubit, GlobalKey()));
      await tester.pumpAndSettle();
      nav.select(CivilDate(2030, 1, 4));
      await tester.pumpAndSettle();
      final row = _briefAt(cubit, nav.day);
      await _openBrief(tester, row);
      await _tapOccurrenceAction(tester, 'Move this occurrence');
      await _editSeriesField(tester, ScheduleField.date, '2030-01-05');
      await _tapOccurrenceAction(tester, 'Review move');
      await _tapOccurrenceAction(tester, 'Confirm change');
      await _tapOccurrenceAction(tester, 'Done');
      nav.select(CivilDate(2030, 1, 5));
      await tester.pumpAndSettle();
      final moved = _briefAt(cubit, nav.day);
      expect(moved.id, row.id);
      expect(moved.original, row.original);
      expect(moved.moved, isTrue);
      final snapshot = cubit.state;
      final action = tester.widget<TextButton>(_seriesAction(row.id));
      final activate = action.onPressed!;
      final primary = tester
          .widget<InkWell>(
            find.descendant(
              of: find.byKey(ValueKey(row.id)),
              matching: find.byType(InkWell),
            ),
          )
          .onTap!;
      // Both callbacks race while the first action is awaiting the segment
      // read. A second series or occurrence route must never be stacked.
      activate();
      activate();
      primary();
      await tester.pumpAndSettle();
      expect(find.byType(SeriesEditor, skipOffstage: false), findsOneWidget);
      expect(find.byType(OccurrenceEditor, skipOffstage: false), findsNothing);
      final editor = tester.widget<SeriesEditor>(find.byType(SeriesEditor));
      expect(editor.occurrenceId, row.id);
      await _tapOccurrenceAction(tester, 'Preview changes');
      expect(
        find.textContaining(
          'Original slot: ${row.original!.date.coordinate} (Gregorian)',
        ),
        findsOneWidget,
      );
      await _tapOccurrenceAction(tester, 'Cancel preview');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(SeriesEditor, skipOffstage: false), findsNothing);
      expect(_briefAt(cubit, nav.day).id, row.id);
      expect(identical(cubit.state, snapshot), isTrue);
      // An obsolete row callback must not open after civil selection changes.
      nav.navigate(1);
      activate();
      await tester.pumpAndSettle();
      expect(find.byType(SeriesEditor), findsNothing);
      expect(tester.takeException(), isNull);
    } finally {
      await _close(tester);
    }
  });

  testWidgets(
    'E3-3C3 stale whole preview requires reload without extra write',
    (tester) async {
      _wideOccurrenceViewport(tester);
      final cubit = await _setup(_Storage());
      try {
        final nav = cubit.navigation;
        await tester.pumpWidget(_host(cubit, GlobalKey()));
        await tester.pumpAndSettle();
        nav.select(CivilDate(2030, 1, 4));
        await tester.pumpAndSettle();
        final row = _briefAt(cubit, nav.day);
        final target = WorkTarget.task('brief');
        final before = await _seriesDefinition(target, 'brief');
        await _openCalendarSeries(tester, row);
        await _tapOccurrenceAction(tester, 'Entire series');
        await _tapOccurrenceAction(tester, 'Show details');
        await _editSeriesField(tester, ScheduleField.count, '4');
        await _tapOccurrenceAction(tester, 'Preview changes');
        expect(await _seriesDefinition(target, 'brief'), before);
        // A second legitimate repository command advances the revision while
        // this editor holds its immutable preview. The editor must not rebase.
        final external = (await sl<ScheduleRepository>().revise(
          before,
          before.rule.withTermination(count: 6),
          civilToday: CivilDate(
            2030,
            1,
            2,
          ).dayNumber(ScheduleCalendar.gregorian),
        )).fold((failure) => throw failure, (value) => value);
        expect(external.revision, before.revision + 1);
        await tester.pumpAndSettle();
        await _tapOccurrenceAction(tester, 'Confirm changes');
        expect(
          find.text('The series changed. Reload and preview again.'),
          findsOneWidget,
        );
        expect(find.text('Confirm changes'), findsNothing);
        expect(await _seriesDefinition(target, 'brief'), external);
        await _tapOccurrenceAction(tester, 'Reload');
        final input = tester.widget<TextField>(
          find.byKey(const ValueKey(ScheduleField.count)),
        );
        expect(input.controller!.text, '4');
        expect(find.text('Confirm changes'), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(
          (cubit.state as CalendarRows).sources['brief']!.definition,
          external,
        );
        expect(tester.takeException(), isNull);
      } finally {
        await _close(tester);
      }
    },
  );

  testWidgets('E3-3C3 subtask route is revoked on profile change', (
    tester,
  ) async {
    _wideOccurrenceViewport(tester);
    final cubit = await _setup(_Storage());
    try {
      await tester.pumpWidget(_host(cubit, GlobalKey()));
      await tester.pumpAndSettle();
      cubit.navigation.select(CivilDate(2030, 1, 4));
      await tester.pumpAndSettle();
      final row = (cubit.state as CalendarRows).rows.firstWhere(
        (value) =>
            value.scheduleId == 'notes' &&
            _seriesAction(value.id).evaluate().isNotEmpty,
      );
      final editor = await _openCalendarSeries(tester, row);
      expect(editor.schedule.target, WorkTarget.subtask('notes'));
      final identity = sl<CurrentUserProvider>();
      final owner = identity.currentUser!;
      final before = await _seriesDefinition(
        WorkTarget.subtask('notes'),
        'notes',
      );
      await _tapOccurrenceAction(tester, 'Entire series');
      await _tapOccurrenceAction(tester, 'Preview changes');
      final confirm = tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Confirm changes'),
          )
          .onPressed!;
      await identity.setCurrentUser(null);
      confirm();
      await tester.pumpAndSettle();
      expect(find.text('Confirm changes'), findsNothing);
      await identity.setCurrentUser(owner);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('unavailable for the selected profile'),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        await _seriesDefinition(WorkTarget.subtask('notes'), 'notes'),
        before,
      );
      expect(tester.takeException(), isNull);
    } finally {
      await _close(tester);
    }
  });

  testWidgets('E3-3C3 production router opens the sibling editor and returns', (
    tester,
  ) async {
    _wideOccurrenceViewport(tester);
    await _seedCalendar(_Storage());
    try {
      final router = sl<GoRouter>();
      router.go(RoutePaths.calendar);
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      final title = find.text('Plan the research brief');
      expect(title, findsOneWidget);
      // Locate the real row from its public key without constructing a route.
      final row = find.ancestor(
        of: title,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget.key is ValueKey<(String, String)> &&
              (widget.key! as ValueKey<(String, String)>).value.$1 ==
                  'calendar-row',
        ),
      );
      final key = tester.widget(row).key! as ValueKey<(String, String)>;
      final action = _seriesAction(key.value.$2);
      await tester.ensureVisible(action);
      await tester.tap(action.hitTestable());
      await tester.pumpAndSettle();
      final editor = tester.widget<SeriesEditor>(find.byType(SeriesEditor));
      expect(editor.schedule.target, WorkTarget.task('brief'));
      expect(editor.occurrenceId, key.value.$2);
      expect(identical(editor.identity, sl<CurrentUserProvider>()), isTrue);
      expect(identical(editor.edits, sl<ScheduleEdits>()), isTrue);
      expect(editor.clock(), DateTime(2030, 1, 2));
      expect(find.byType(OccurrenceEditor, skipOffstage: false), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(SeriesEditor), findsNothing);
      expect(title, findsOneWidget);
      expect(find.text('2030-01-02'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      await _close(tester);
    }
  });
}
