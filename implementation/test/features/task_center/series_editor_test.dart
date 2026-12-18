/// Standalone route regressions using in-memory dependencies and held responses.
library;

import 'dart:async';

import 'package:dartz/dartz.dart' show Left, Right;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_edit.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule_repository.dart';
import 'package:zamaan/features/task_center/domain/usecases/schedule/schedule_edits.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/recurrence_fields.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/series_editor.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/schedule_draft.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';

/// Isolated selected-profile source; switching emits synchronously like the
/// production identity. No SQLite or workstation preference store is opened.
final class _Identity implements CurrentUserProvider {
  /// Initially selected profile, retained for the route lifetime.
  @override
  UserEntity? currentUser = UserEntity.createLocal(displayName: 'Owner');

  /// Broadcast notifications mimic post-commit selection changes.
  final changes = StreamController<UserEntity?>.broadcast(sync: true);

  /// Selected profile ID or no selection.
  @override
  String get userId => currentUser?.id ?? '';

  /// Local fixtures have no remote authentication.
  @override
  bool get isRegistered => false;

  /// Exposes selection changes to both the route and display preference.
  @override
  Stream<UserEntity?> get userChanges => changes.stream;

  /// No platform bootstrap is needed in this fixture.
  @override
  Future<void> load() async {}

  /// Publishes an explicitly selected test profile.
  @override
  Future<void> setCurrentUser(UserEntity? user) async {
    currentUser = user;
    changes.add(user);
  }
}

/// Profile-local, in-memory preference storage with no external side effects.
final class _Preferences implements FlutterSecureStorageWrapper {
  /// Keys retain values only within one test.
  final values = <String, String>{};

  /// Reads the requested preference key.
  @override
  Future<String?> read(String key) async => values[key];

  /// Commits the test preference without touching platform storage.
  @override
  Future<void> write({required String key, required String value}) async {
    values[key] = value;
  }
}

/// Creates either the old effective rule or a distinguishable newer revision.
ScheduleDefinition _series(String owner, int revision) => ScheduleDefinition(
  id: 'series',
  ownerId: owner,
  target: WorkTarget.task('task'),
  revision: revision,
  rule: RecurrenceRule(
    calendar: ScheduleCalendar.gregorian,
    frequency: RecurrenceFrequency.daily,
    interval: revision,
    anchor: CivilDate(2030, 1, revision),
    time: const ScheduleTime.date(),
    invalidDatePolicy: InvalidDatePolicy.skip,
    occurrenceLimit: 12,
  ),
);

/// Test boundary only: captures exact preview/write arguments. No projection,
/// definition command or SQLite access is implemented.
final class _Repository implements ScheduleRepository {
  /// Starts after a split, with an old nominal cut and a moved destination.
  _Repository(String owner)
    : schedule = _series(owner, 2),
      source = _series(owner, 1);

  /// Latest observed revision; tests advance it before explicit recovery.
  ScheduleDefinition schedule;

  /// Prior definition still effective at the original cut.
  ScheduleDefinition source;

  /// Optional suspended segment lookup for scope/disposal races.
  Completer<EResult<List<ScheduleSegment>>>? segments;

  /// Bracket reads may see a changed occurrence without a new series revision.
  int cutVersion = 1;

  /// Counts both initial and follow-up cut observations across route transitions.
  int cutReads = 0;

  /// Holds the second cut observation after a valid segment result.
  Completer<EResult<OccurrenceEditState>>? followUp;

  /// Omits the matching segment for fail-closed initialization.
  bool missing = false;

  /// Optional suspended read-only whole preview.
  Completer<EResult<ScheduleWholePreview>>? pending;

  /// Returns a typed rejection or success only when explicitly released.
  final writes = <Completer<EResult<ScheduleDefinition>>>[];

  /// Actual immutable plans received for confirmed writes.
  final submitted = <Object>[];

  /// Last adjusted suffix proposal, distinct from raw replacement intent.
  ScheduleSplitPreview? adjusted;

  /// Inputs captured at the facade boundary, independent of visible fields.
  final suffixRequests = <({String id, RecurrenceRule rule, bool inherit})>[];

  /// Actual whole previews (with the request's explicit historical context).
  final whole = <ScheduleWholePreview>[];

  /// Distinguish zero stored actions from zero recurrence in preview summaries.
  int retained = 0;

  /// Immutable fixture occurrence: moved day 20 must not replace original day 4.
  OccurrenceEditState get cut => OccurrenceEditState(
    schedule: schedule,
    version: cutVersion,
    exception: null,
    occurrence: ScheduleOccurrence(
      id: 'slot',
      scheduleId: schedule.id,
      scheduleRevision: 1,
      moved: true,
      original: OriginalScheduleSlot(
        originRevision: 1,
        calendar: source.rule.calendar,
        date: CivilDate(2030, 1, 4),
      ),
      placement: SchedulePlacement.date(
        CivilDate(2030, 1, 20).dayNumber(source.rule.calendar),
      ),
    ),
  );

  /// Only the pinned task is available to this route.
  @override
  EResultFuture<List<ScheduleDefinition>> forTarget(WorkTarget target) async =>
      Right([if (target == schedule.target) schedule]);

  /// Count observations, refuse substituted cut IDs and optionally hold the
  /// bracket's second read to exercise dismissal after the request was issued.
  @override
  EResultFuture<OccurrenceEditState> occurrenceForEdit(
    ScheduleDefinition observed,
    String id,
  ) async {
    if (id != 'slot' || observed != schedule) throw StateError('Wrong cut');
    cutReads++;
    if (followUp case final hold? when cutReads == 2) return hold.future;
    return Right(cut);
  }

  /// Return the bounded old prefix and the distinct later suffix.
  @override
  EResultFuture<List<ScheduleSegment>> segmentsFor(
    ScheduleDefinition observed,
  ) async {
    if (observed != schedule) throw StateError('Wrong segment request');
    if (segments case final hold?) return hold.future;
    return Right([
      if (!missing)
        ScheduleSegment(
          definition: source,
          originRevision: 1,
          upperSlot: '2030-01-10/date',
        ),
      ScheduleSegment(
        definition: schedule,
        originRevision: 2,
        lowerSlot: '2030-01-10/date',
      ),
    ]);
  }

  /// No writes: return deliberately different remaining and stored counts.
  @override
  EResultFuture<ScheduleSplitPreview> previewSplit(
    ScheduleDefinition observed,
    String id,
    RecurrenceRule replacement, {
    bool inheritTermination = true,
    int? civilToday,
  }) async {
    expect(observed, schedule);
    suffixRequests.add((
      id: id,
      rule: replacement,
      inherit: inheritTermination,
    ));
    return Right(
      adjusted = ScheduleSplitPreview(
        cut: cut,
        rule: replacement.withTermination(count: 9),
        suffixCount: 6,
        confirmationToken: 'suffix',
      ),
    );
  }

  /// Retains actual returned objects to assert identity across confirmation.
  @override
  EResultFuture<ScheduleWholePreview> previewAll(
    ScheduleDefinition observed,
    RecurrenceRule replacement, {
    int? civilToday,
    String? historicalDeviceZone,
  }) async {
    final plan = ScheduleWholePreview(
      schedule: observed,
      rule: replacement,
      civilToday: civilToday,
      historicalDeviceZone: historicalDeviceZone,
      liveDeviceZone: null,
      sampledAtMs: 1,
      retainedCount: retained,
      retiringCount: retained,
      updatingCount: retained,
      confirmationToken: 'whole',
    );
    whole.add(plan);
    if (pending case final hold?) return hold.future;
    return Right(plan);
  }

  /// Acknowledges the exact supplied suffix plan without simulating persistence.
  @override
  EResultFuture<ScheduleDefinition> editFuture(
    ScheduleSplitPreview preview, {
    int? civilToday,
  }) async {
    submitted.add(preview);
    return Right(schedule);
  }

  /// Holds the whole-series command until the test releases it.
  @override
  EResultFuture<ScheduleDefinition> editAllConfirmed(
    ScheduleWholePreview preview, {
    int? civilToday,
  }) {
    expect(civilToday, preview.civilToday);
    submitted.add(preview);
    writes.add(Completer());
    return writes.last.future;
  }

  /// Unexpected repository operations are observable failures, not stubs.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Widget-local harness pushes a real standalone route; counts its returns.
final class _Harness {
  /// One isolated identity, preferences store and repository per scenario.
  _Harness(this.tester);

  /// Drives the Material navigator, real form and async widgets.
  final WidgetTester tester;

  /// In-memory selected profile.
  final identity = _Identity();

  /// In-memory mode preference shared by navigator descendants.
  late final prefs = DisplayPreferences(_Preferences(), identity);

  /// Repository supplied through the real application facade.
  late final repo = _Repository(identity.userId);

  /// Counts clock reads so dismissal tests can detect late draft construction.
  int clockReads = 0;

  /// Actual results delivered to the launching route.
  final results = <bool?>[];

  /// Opens the route with a counting clock and waits for ready or a held seed.
  Future<void> open({bool suffix = false}) async {
    addTearDown(() async {
      prefs.dispose();
      await identity.changes.close();
    });
    await tester.pumpWidget(
      DisplayModeScope(
        preferences: prefs,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  final edits = ScheduleEdits(repo);
                  final opening = repo.schedule;
                  results.add(
                    await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => SeriesEditor(
                          schedule: opening,
                          occurrenceId: suffix ? 'slot' : null,
                          identity: identity,
                          edits: edits,
                          clock: () {
                            clockReads++;
                            return DateTime(2030, 1, 1);
                          },
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tap('Open');
  }

  /// Scrolls real buttons/labels into the viewport before selecting.
  Future<void> tap(String label) async {
    final f = find.text(label);
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  /// The common raw date input, regardless of scope or presentation mode.
  Finder get date => find.byKey(const ValueKey(ScheduleField.date));

  /// Observes the retained raw controller rather than normalized rule output.
  String get raw => tester.widget<TextField>(date).controller!.text;

  /// Edits partial or valid input through the real field.
  Future<void> edit(Finder f, String text) async {
    await tester.ensureVisible(f);
    await tester.enterText(f, text);
    await tester.pumpAndSettle();
  }

  /// Opens the actual platform-independent Material date picker.
  Future<void> pick() async {
    final f = find.byTooltip('Choose Gregorian date');
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }
}

/// Drives observable route behavior against controlled read/write completions.
void main() {
  // A real preview remains the exact same repository plan when only viewport
  // and display mode change. The panels must reflow without replacing the draft.
  testWidgets(
    'E3-4 responsive series retains exact preview across resize and mode',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final h = _Harness(tester);
      await h.open();
      await h.edit(h.date, '2030-01-15');
      await h.tap('Preview changes');
      final proposal = h.repo.whole.single;
      final controller = tester.widget<TextField>(h.date).controller;
      final layout = find.byKey(const ValueKey('series-responsive-layout'));
      expect(layout, findsOneWidget);
      final narrow = tester.widget<Wrap>(layout);
      final narrowForm = narrow.children.first as SizedBox;
      final narrowReview = narrow.children.last as SizedBox;
      expect(narrowForm.width, narrowReview.width);
      tester.view.physicalSize = const Size(1280, 900);
      await h.prefs.setMode(DisplayMode.advanced);
      await tester.pumpAndSettle();
      final wide = tester.widget<Wrap>(layout);
      final wideForm = wide.children.first as SizedBox;
      final wideReview = wide.children.last as SizedBox;
      expect(wideForm.width, greaterThan(wideReview.width!));
      expect(tester.widget<TextField>(h.date).controller, same(controller));
      expect(h.raw, '2030-01-15');
      expect(h.repo.whole, hasLength(1));
      expect(h.repo.submitted, isEmpty);
      await h.tap('Confirm changes');
      expect(h.repo.submitted.single, same(proposal));
      h.repo.writes.single.complete(Right(h.repo.schedule));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  // Reproduce the suffix panel's Material assertion at mobile and desktop
  // sizes, then confirm the same repository plan after a presentation change.
  testWidgets(
    'E3-4 R5 suffix inheritance remains usable across responsive modes',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final h = _Harness(tester);
      await h.open(suffix: true);
      final inheritance = find.byType(SwitchListTile);
      expect(tester.takeException(), isNull);
      expect(tester.widget<SwitchListTile>(inheritance).value, isTrue);
      await h.tap('Inherit remaining ending');
      expect(tester.widget<SwitchListTile>(inheritance).value, isFalse);
      await h.tap('Inherit remaining ending');
      expect(tester.widget<SwitchListTile>(inheritance).value, isTrue);
      await h.tap('Preview changes');
      final proposal = h.repo.adjusted;
      expect(proposal, isNotNull);
      expect(h.repo.suffixRequests.single.inherit, isTrue);
      expect(h.repo.submitted, isEmpty);
      tester.view.physicalSize = const Size(1280, 900);
      await h.prefs.setMode(DisplayMode.advanced);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.widget<SwitchListTile>(inheritance).value, isTrue);
      expect(h.repo.suffixRequests, hasLength(1));
      expect(h.repo.submitted, isEmpty);
      await h.tap('Confirm changes');
      expect(h.repo.submitted.single, same(proposal));
      expect(tester.takeException(), isNull);
    },
  );

  // Invoke actual callbacks from a removed generation, without simulating an
  // IME write to the controller. Inspect both raw storage and visible input.
  for (final boundary in ['reload', 'scope', 'submission']) {
    testWidgets('retained controls across $boundary', (tester) async {
      final h = _Harness(tester);
      final switched = boundary == 'scope';
      await h.open(suffix: switched);
      final fields = tester.widget<RecurrenceFields>(
        find.byType(RecurrenceFields).first,
      );
      final date = tester.widget<TextField>(h.date);
      final original = h.raw;
      final repeat = tester
          .widget<DropdownButton<String>>(
            find.byType(DropdownButton<String>).first,
          )
          .onChanged!;
      await h.tap('Preview changes');
      if (switched) {
        await h.tap('Entire series');
      } else if (boundary == 'reload') {
        await h.tap('Reload');
      } else {
        await h.tap('Confirm changes');
      }
      final writing = boundary == 'submission';
      if (!writing) await h.tap('Preview changes');
      final plan = h.repo.whole.last;
      repeat('weekly');
      date.onChanged!('obsolete');
      await tester.pumpAndSettle();
      expect(
        [
          fields.draft.frequency,
          fields.draft.text[ScheduleField.date],
          date.controller!.text,
          h.raw,
          find.text('Confirm changes').evaluate().length,
          h.repo.whole.length,
          h.repo.suffixRequests.length,
          h.repo.submitted.length,
        ],
        [
          RecurrenceFrequency.daily,
          original,
          original,
          '2030-01-02',
          writing ? 0 : 1,
          boundary == 'reload' ? 2 : 1,
          switched ? 1 : 0,
          writing ? 1 : 0,
        ],
      );
      if (switched) {
        expect(
          tester
              .widget<ChoiceChip>(
                find.widgetWithText(ChoiceChip, 'Entire series'),
              )
              .selected,
          isTrue,
        );
      }
      if (!writing) await h.tap('Confirm changes');
      expect(h.repo.submitted.single, same(plan));
      h.repo.writes.single.complete(Right(h.repo.schedule));
      await tester.pumpAndSettle();
    });
  }

  testWidgets('hidden detail callback cannot change live proposal', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.open();
    await h.tap('Show details');
    final interval = tester.widget<TextField>(
      find.byKey(const ValueKey(ScheduleField.step)),
    );
    final form = tester.widget<RecurrenceFields>(
      find.byType(RecurrenceFields).first,
    );
    await h.tap('Hide details');
    await h.tap('Preview changes');
    interval.onChanged!('invalid');
    await tester.pumpAndSettle();
    expect(form.draft.text[ScheduleField.step], '2');
    expect(interval.controller!.text, '2');
    await h.tap('Confirm changes');
    expect(h.repo.submitted.single, same(h.repo.whole.single));
    h.repo.writes.single.complete(Right(h.repo.schedule));
    await tester.pumpAndSettle();
  });

  // Replay the removed callback before a frame can replace its render token.
  testWidgets('same-frame Details hide preserves the exact proposal', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.open();
    await h.tap('Show details');
    await h.tap('Preview changes');
    final interval = tester.widget<TextField>(
      find.byKey(const ValueKey(ScheduleField.step)),
    );
    final form = tester.widget<RecurrenceFields>(
      find.byType(RecurrenceFields).first,
    );
    final hide = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Hide details'),
    );
    final plan = h.repo.whole.single;
    hide.onPressed!();
    interval.onChanged!('obsolete');
    await tester.pumpAndSettle();
    expect(
      (
        raw: form.draft.text[ScheduleField.step],
        controller: interval.controller!.text,
        confirmations: find.text('Confirm changes').evaluate().length,
        previews: h.repo.whole.length,
        writes: h.repo.submitted.length,
      ),
      (raw: '2', controller: '2', confirmations: 1, previews: 1, writes: 0),
    );
    await h.tap('Confirm changes');
    expect(h.repo.submitted.single, same(plan));
    h.repo.writes.single.complete(Right(h.repo.schedule));
    await tester.pumpAndSettle();
  });

  // Hold a valid segment result until pop has revoked route activity but the
  // reverse animation still keeps the editor mounted. Observe both the
  // follow-up read and draft/controller installation before final disposal.
  testWidgets('inactive mounted route does not initialize its seed', (
    tester,
  ) async {
    final h = _Harness(tester);
    final segments = Completer<EResult<List<ScheduleSegment>>>();
    h.repo.segments = segments;
    await h.open(suffix: true);
    final editor = tester.element(find.byType(SeriesEditor));
    final route = ModalRoute.of(editor)!;
    final clockReads = h.clockReads;
    expect(h.repo.cutReads, 1);
    expect(h.date, findsNothing);
    Navigator.of(editor).pop();
    await tester.pump();
    expect(route.isActive, isFalse);
    expect(editor.mounted, isTrue);

    segments.complete(
      Right([ScheduleSegment(definition: h.repo.source, originRevision: 1)]),
    );
    await tester.pump(const Duration(milliseconds: 16));
    expect(editor.mounted, isTrue);
    expect(
      (
        observations: h.repo.cutReads,
        clockReads: h.clockReads,
        forms: find
            .byType(RecurrenceFields, skipOffstage: false)
            .evaluate()
            .length,
      ),
      (observations: 1, clockReads: clockReads, forms: 0),
    );
    await tester.pumpAndSettle();
    expect(h.repo.suffixRequests, isEmpty);
    expect(h.repo.whole, isEmpty);
    expect(h.repo.submitted, isEmpty);
    expect(h.results, <bool?>[null]);
    expect(tester.takeException(), isNull);
  });

  // The second observation may already be in flight when the editor closes.
  // Allow it to complete, but reject its result without creating controllers.
  testWidgets('inactive route ignores an in-flight follow-up observation', (
    tester,
  ) async {
    final h = _Harness(tester);
    final followUp = Completer<EResult<OccurrenceEditState>>();
    h.repo.followUp = followUp;
    await h.open(suffix: true);
    final editor = tester.element(find.byType(SeriesEditor));
    final route = ModalRoute.of(editor)!;
    final clockReads = h.clockReads;
    expect(h.repo.cutReads, 2);
    Navigator.of(editor).pop();
    await tester.pump();
    expect(route.isActive, isFalse);
    followUp.complete(Right(h.repo.cut));
    await tester.pump(const Duration(milliseconds: 16));
    expect(editor.mounted, isTrue);
    expect(find.byType(RecurrenceFields, skipOffstage: false), findsNothing);
    expect(h.clockReads, clockReads);
    await tester.pumpAndSettle();
    expect(h.results, <bool?>[null]);
    expect(h.repo.suffixRequests, isEmpty);
    expect(h.repo.submitted, isEmpty);
  });

  // An active, non-current route may finish an in-flight suffix seed.
  testWidgets('suffix initialization completes under an active modal', (
    tester,
  ) async {
    final h = _Harness(tester);
    final segments = Completer<EResult<List<ScheduleSegment>>>();
    h.repo.segments = segments;
    await h.open(suffix: true);
    final editor = tester.element(find.byType(SeriesEditor));
    final route = ModalRoute.of(editor)!;
    final navigator = Navigator.of(editor);
    unawaited(
      navigator.push<void>(
        DialogRoute<void>(
          context: editor,
          builder: (_) => const AlertDialog(title: Text('Cover editor')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(route.isActive, isTrue);
    expect(route.isCurrent, isFalse);
    segments.complete(
      Right([ScheduleSegment(definition: h.repo.source, originRevision: 1)]),
    );
    await tester.pumpAndSettle();
    expect(h.repo.cutReads, 2);
    expect(find.byType(RecurrenceFields, skipOffstage: false), findsOneWidget);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(h.raw, '2030-01-01');
    expect(h.repo.suffixRequests, isEmpty);
    expect(h.repo.submitted, isEmpty);
    expect(h.results, isEmpty);
  });

  // Committing a new mode can remove controls before the next layout. A
  // Repeat change can remove the same field even when Details stays visible.
  for (final boundary in ['mode', 'repeat']) {
    testWidgets('same-frame $boundary change obsoletes the interval input', (
      tester,
    ) async {
      final h = _Harness(tester);
      await h.open();
      await h.prefs.setMode(DisplayMode.advanced);
      await tester.pumpAndSettle();
      final form = tester.widget<RecurrenceFields>(
        find.byType(RecurrenceFields).first,
      );
      final interval = tester.widget<TextField>(
        find.byKey(const ValueKey(ScheduleField.step)),
      );
      final repeat = tester.widget<DropdownButton<String>>(
        find.ancestor(
          of: find.text('Daily'),
          matching: find.byType(DropdownButton<String>),
        ),
      );
      if (boundary == 'mode') {
        await h.prefs.setMode(DisplayMode.simple);
      } else {
        repeat.onChanged!('once');
      }
      interval.onChanged!('obsolete');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey(ScheduleField.step)), findsNothing);
      expect(form.draft.text[ScheduleField.step], '2');
      expect(interval.controller!.text, '2');
      expect(h.repo.whole, isEmpty);
      expect(h.repo.submitted, isEmpty);
    });
  }

  // Send two framework text updates with no intervening rebuild, then an
  // ordinary third update after rebuilding; raw input and controller agree.
  testWidgets('consecutive input remains authorized before and after a frame', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.open();
    await h.tap('Preview changes');
    await tester.ensureVisible(h.date);
    await tester.showKeyboard(h.date);
    final form = tester.widget<RecurrenceFields>(
      find.byType(RecurrenceFields).first,
    );
    tester.testTextInput.enterText('2030-01-');
    expect(form.draft.text[ScheduleField.date], '2030-01-');
    tester.testTextInput.enterText('2030-01-1');
    expect(form.draft.text[ScheduleField.date], '2030-01-1');
    expect(h.raw, '2030-01-1');
    await tester.pumpAndSettle();
    expect(find.text('Confirm changes'), findsNothing);
    await h.edit(h.date, '2030-01-15');
    expect(form.draft.text[ScheduleField.date], '2030-01-15');
    expect(h.raw, '2030-01-15');
    expect(h.repo.whole, hasLength(1));
    expect(h.repo.submitted, isEmpty);
  });

  // Complete a real dropdown after its anchor rebuilds, then complete a
  // Gregorian picker after disclosure and mode changes in the same context.
  testWidgets('dropdown and picker survive presentation mode rebuilds', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.open();
    await h.tap('Daily');
    await h.prefs.setMode(DisplayMode.advanced);
    await tester.pumpAndSettle();
    await h.tap('Weekly');
    final form = tester.widget<RecurrenceFields>(
      find.byType(RecurrenceFields).first,
    );
    expect(form.draft.frequency, RecurrenceFrequency.weekly);

    await h.prefs.setMode(DisplayMode.simple);
    await tester.pumpAndSettle();
    await h.tap('Show details');
    await h.pick();
    final dialog = tester.element(find.byType(DatePickerDialog));
    tester
        .widget<TextButton>(find.widgetWithText(TextButton, 'Hide details'))
        .onPressed!();
    await h.prefs.setMode(DisplayMode.advanced);
    await tester.pumpAndSettle();
    Navigator.of(dialog).pop(DateTime(2030, 1, 15));
    await tester.pumpAndSettle();
    expect(form.draft.text[ScheduleField.date], '2030-01-15');
    expect(h.raw, '2030-01-15');
    expect(h.repo.whole, isEmpty);
    expect(h.repo.submitted, isEmpty);
  });

  // Use Flutter's popup route, not a retained onChanged callback: the menu
  // snapshots its entries but delivers the result to the rebuilt button.
  testWidgets('R3 obsolete menu selection preserves proposal', (tester) async {
    final h = _Harness(tester);
    await h.open();
    await h.prefs.setMode(DisplayMode.advanced);
    await tester.pumpAndSettle();
    await h.tap('Preview changes');
    final plan = h.repo.whole.single;
    await h.tap('Daily');
    expect(find.text('Custom interval'), findsWidgets);
    await h.prefs.setMode(DisplayMode.simple);
    await tester.pumpAndSettle();
    await h.tap('Custom interval');
    final form = tester.widget<RecurrenceFields>(
      find.byType(RecurrenceFields).first,
    );
    final repeat = tester.widget<DropdownButton<String>>(
      find.descendant(
        of: find.ancestor(
          of: find.text('Repeat'),
          matching: find.byType(InputDecorator),
        ),
        matching: find.byType(DropdownButton<String>),
      ),
    );
    expect(
      (
        form.draft.frequency,
        repeat.value,
        find.text('Confirm changes').evaluate().length,
        h.repo.whole.length,
        h.repo.submitted.length,
      ),
      (RecurrenceFrequency.daily, 'daily', 1, 1, 0),
    );
    await h.tap('Confirm changes');
    expect(h.repo.submitted.single, same(plan));
    h.repo.writes.single.complete(Right(h.repo.schedule));
    await tester.pumpAndSettle();
  });

  // Give the focused interval a real framework text client after preview
  // unfocuses it. Deliver a platform-style event before the hide rebuild.
  testWidgets('R3 rejected text preserves retained value and proposal', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.open();
    await h.tap('Show details');
    await h.tap('Preview changes');
    final plan = h.repo.whole.single;
    final interval = find.byKey(const ValueKey(ScheduleField.step));
    await tester.ensureVisible(interval);
    await tester.showKeyboard(interval);
    final controller = tester.widget<TextField>(interval).controller!;
    final form = tester.widget<RecurrenceFields>(
      find.byType(RecurrenceFields).first,
    );
    tester
        .widget<TextButton>(find.widgetWithText(TextButton, 'Hide details'))
        .onPressed!();
    tester.testTextInput.enterText('9');
    final immediatelyAfter = controller.text;
    await tester.pumpAndSettle();
    await h.tap('Show details');
    expect(
      (
        form.draft.text[ScheduleField.step],
        immediatelyAfter,
        tester.widget<TextField>(interval).controller!.text,
        find.text('Confirm changes').evaluate().length,
        h.repo.whole.length,
        h.repo.submitted.length,
      ),
      ('2', '2', '2', 1, 1, 0),
    );
    await h.tap('Confirm changes');
    expect(h.repo.submitted.single, same(plan));
    h.repo.writes.single.complete(Right(h.repo.schedule));
    await tester.pumpAndSettle();
  });

  testWidgets('suffix provenance retains source and both observations', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.open(suffix: true);
    expect(h.raw, '2030-01-01');
    await h.edit(h.date, '2030-02-05');
    h.repo.schedule = _series(h.identity.userId, 3);
    await h.tap('Reload');
    expect(
      find.text(
        'Draft retained from revision 1. Observed at initialization: 2. Current observed revision: 3.',
      ),
      findsOneWidget,
    );
    expect(h.raw, '2030-02-05');
    expect(h.repo.suffixRequests, isEmpty);
    expect(find.text('Confirm changes'), findsNothing);
    await h.tap('Preview changes');
    expect(h.repo.suffixRequests.single.rule.anchor, CivilDate(2030, 2, 5));
    expect(h.repo.submitted, isEmpty);
    await h.tap('Confirm changes');
    expect(h.repo.submitted.single, same(h.repo.adjusted));
  });

  for (final ambiguous in [false, true]) {
    testWidgets(
      'suffix bracket refuses inconsistent or duplicate match: $ambiguous',
      (tester) async {
        final h = _Harness(tester);
        final read = h.repo.segments = Completer();
        await h.open(suffix: true);
        final segment = ScheduleSegment(
          definition: h.repo.source,
          originRevision: 1,
        );
        // The first observation has completed; release the timeline only after
        // changing the cut, or return two segments containing the original slot.
        if (!ambiguous) h.repo.cutVersion++;
        read.complete(Right([segment, if (ambiguous) segment]));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            ambiguous ? 'cannot be matched safely' : 'series changed',
          ),
          findsOneWidget,
        );
        expect(h.date, findsNothing);
        expect(find.text('Preview changes'), findsNothing);
        expect(h.repo.suffixRequests, isEmpty);
        expect(h.repo.whole, isEmpty);
        expect(h.repo.submitted, isEmpty);
      },
    );
  }

  testWidgets('newer suffix read wins reverse completion after reload', (
    tester,
  ) async {
    final h = _Harness(tester);
    final older = h.repo.segments = Completer();
    await h.open(suffix: true);
    final newer = h.repo.segments = Completer();
    h.repo.schedule = _series(h.identity.userId, 3);
    await h.tap('Reload');
    newer.complete(
      Right([
        ScheduleSegment(
          definition: _series(h.identity.userId, 2),
          originRevision: 1,
        ),
      ]),
    );
    await tester.pumpAndSettle();
    expect(h.raw, '2030-01-02');
    await h.edit(h.date, 'partial');
    older.complete(
      Right([ScheduleSegment(definition: h.repo.source, originRevision: 1)]),
    );
    await tester.pumpAndSettle();
    expect(h.raw, 'partial');
    expect(
      find.text(
        'Draft retained from revision 2. Observed at initialization: 3. Current observed revision: 3.',
      ),
      findsOneWidget,
    );
    expect(h.repo.suffixRequests, isEmpty);
    expect(h.repo.submitted, isEmpty);
  });

  testWidgets('round-trip rejects host controls from first suffix visit', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.open(suffix: true);
    final suffixDate = tester.widget<TextField>(h.date).onChanged!;
    final inherit = tester
        .widget<SwitchListTile>(find.byType(SwitchListTile))
        .onChanged!;
    final reload = tester
        .widget<TextButton>(find.widgetWithText(TextButton, 'Reload'))
        .onPressed!;
    final preview = tester
        .widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Preview changes'),
        )
        .onPressed!;
    final whole = tester
        .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Entire series'))
        .onSelected!;
    await h.tap('Entire series');
    await h.edit(h.date, 'other');
    final inactive = tester.widget<RecurrenceFields>(
      find.byType(RecurrenceFields).first,
    );
    await h.tap('This and future occurrences');
    await h.tap('Preview changes');
    final plan = h.repo.adjusted;
    suffixDate('obsolete');
    inherit(false);
    preview();
    reload();
    whole(true);
    await tester.pumpAndSettle();
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );
    expect(h.raw, '2030-01-01');
    expect(inactive.draft.text[ScheduleField.date], 'other');
    expect(inactive.controllers[ScheduleField.date]!.text, 'other');
    expect(h.repo.whole, isEmpty);
    expect(h.repo.suffixRequests, hasLength(1));
    expect(h.repo.submitted, isEmpty);
    await h.tap('Confirm changes');
    expect(h.repo.submitted.single, same(plan));
  });

  for (final writing in [false, true]) {
    testWidgets('permanent revocation during pending command: write=$writing', (
      tester,
    ) async {
      final h = _Harness(tester);
      await h.open();
      final fields = tester.widget<RecurrenceFields>(
        find.byType(RecurrenceFields).first,
      );
      final dateEdit = tester.widget<TextField>(h.date).onChanged!;
      final preview = tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Preview changes'),
          )
          .onPressed!;
      if (!writing) h.repo.pending = Completer();
      await h.tap('Preview changes');
      if (writing) await h.tap('Confirm changes');
      final owner = h.identity.currentUser;
      await h.identity.setCurrentUser(null);
      await h.identity.setCurrentUser(owner);
      dateEdit('obsolete');
      preview();
      if (writing) {
        h.repo.writes.single.complete(Right(h.repo.schedule));
      } else {
        h.repo.pending!.complete(Right(h.repo.whole.single));
      }
      await tester.pumpAndSettle();
      expect(fields.draft.text[ScheduleField.date], '2030-01-02');
      expect(
        find.textContaining('unavailable for the selected profile'),
        findsOneWidget,
      );
      expect(find.text('Confirm changes'), findsNothing);
      expect(find.text('Done'), findsNothing);
      expect(h.results, isEmpty);
      expect(h.repo.whole, hasLength(1));
      expect(h.repo.submitted.length, writing ? 1 : 0);
    });
  }

  testWidgets(
    'width alone retains proposal; historical zone invalidates pending and live reviews',
    (tester) async {
      final h = _Harness(tester);
      await h.open();
      await h.tap('Preview changes');
      final exact = tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Confirm changes'),
          )
          .onPressed!;
      tester.view.physicalSize = const Size(540, 800);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpAndSettle();
      exact();
      await tester.pumpAndSettle();
      expect(h.repo.submitted.single, same(h.repo.whole.single));
      h.repo.writes.single.complete(
        Left(ScheduleEditFailure(ScheduleEditError.stale, 'stale')),
      );
      await tester.pumpAndSettle();
      await h.tap('Reload');
      final zone = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.labelText == 'Historical timezone (optional)',
      );
      for (final pending in [false, true]) {
        if (pending) h.repo.pending = Completer();
        await h.tap('Preview changes');
        await h.edit(zone, pending ? 'Etc/UTC' : 'Asia/Tehran');
        if (pending) h.repo.pending!.complete(Right(h.repo.whole.last));
        await tester.pumpAndSettle();
        expect(find.text('Confirm changes'), findsNothing);
      }
      expect(h.repo.whole, hasLength(3));
      expect(h.repo.submitted, hasLength(1));
    },
  );

  for (final revoke in [false, true]) {
    testWidgets('positive picker completion loses authority: revoke=$revoke', (
      tester,
    ) async {
      final h = _Harness(tester);
      await h.open();
      await h.tap('Preview changes');
      final fields = tester.widget<RecurrenceFields>(
        find.byType(RecurrenceFields).first,
      );
      final confirm = tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Confirm changes'),
          )
          .onPressed!;
      await h.pick();
      final dialog = tester.element(find.byType(DatePickerDialog));
      // Deliver a positive result, but change authority before its awaited
      // continuation runs. No writes or controller updates belong to the picker.
      Navigator.of(dialog).pop(DateTime(2030, 1, 15));
      if (revoke) {
        await h.identity.setCurrentUser(null);
      } else {
        confirm();
      }
      await tester.pumpAndSettle();
      expect(fields.draft.text[ScheduleField.date], '2030-01-02');
      expect(fields.controllers[ScheduleField.date]!.text, '2030-01-02');
      expect(h.repo.submitted.length, revoke ? 0 : 1);
      if (!revoke) {
        h.repo.writes.single.complete(Right(h.repo.schedule));
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets(
    'once-only original segment cannot be split; whole scope stays available',
    (tester) async {
      final h = _Harness(tester);
      final old = h.repo.source;
      h.repo.source = ScheduleDefinition(
        id: old.id,
        ownerId: old.ownerId,
        target: old.target,
        revision: old.revision,
        rule: RecurrenceRule.once(
          calendar: old.rule.calendar,
          anchor: old.rule.anchor,
          time: old.rule.time,
        ),
      );
      await h.open(suffix: true);
      expect(
        find.text('This scheduling context is unavailable.'),
        findsOneWidget,
      );
      expect(find.text('Preview changes'), findsNothing);
      await h.tap('Entire series');
      await h.tap('Preview changes');
      expect(h.repo.whole.single.rule, h.repo.schedule.rule);
    },
  );

  test(
    'inherited ending bypasses only inactive values without normalizing them',
    () {
      final d = ScheduleDraft(DateTime(2030), _series('owner', 1).rule);
      for (final pair in [
        (ScheduleTermination.count, ScheduleField.count),
        (ScheduleTermination.date, ScheduleField.until),
      ]) {
        d.termination = pair.$1;
        d.text[pair.$2] = 'partial';
        expect(d.validate().fields, contains(pair.$2));
        final rule = d.validate(inheritTermination: true).rule!;
        expect(rule.occurrenceLimit, isNull);
        expect(rule.inclusiveEndDate, isNull);
        expect(d.text[pair.$2], 'partial');
      }
    },
  );

  // Open the suffix from an earlier effective rule and verify that the
  // localized review identifies the original cut across mode and width changes.
  testWidgets(
    'suffix uses earlier effective intent and original cut; raw scopes survive mode and width',
    (tester) async {
      final h = _Harness(tester);
      await h.open(suffix: true);
      expect(h.raw, '2030-01-01');
      await h.tap('Preview changes');
      final request = h.repo.suffixRequests.single;
      expect(request.id, 'slot');
      expect(request.inherit, isTrue);
      expect(request.rule, h.repo.source.rule.withTermination());
      expect(
        find.textContaining('Original slot: 2030-01-04 (Gregorian)'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Remaining suffix occurrences: 6'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Stored anchor-relative count: 9'),
        findsOneWidget,
      );
      expect(h.repo.submitted, isEmpty);
      await h.edit(h.date, '2030-');
      expect(find.text('Confirm changes'), findsNothing);
      await h.tap('Entire series');
      expect(h.raw, '2030-01-02');
      await h.edit(h.date, '2029-');
      await h.tap('This and future occurrences');
      expect(h.raw, '2030-');
      await h.prefs.setMode(DisplayMode.advanced);
      tester.view.physicalSize = const Size(540, 800);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpAndSettle();
      expect(h.raw, '2030-');
      await h.tap('Entire series');
      expect(h.raw, '2029-');
    },
  );

  testWidgets(
    'whole-only review retains exact proposal across layout and ignores obsolete decisions',
    (tester) async {
      final h = _Harness(tester);
      await h.open();
      expect(find.text('This and future occurrences'), findsNothing);
      final zone = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.labelText == 'Historical timezone (optional)',
      );
      await h.edit(zone, 'Asia/Tehran');
      await h.tap('Preview changes');
      expect(h.repo.whole.single.historicalDeviceZone, 'Asia/Tehran');
      expect(h.repo.whole.single.rule, h.repo.schedule.rule);
      expect(
        find.textContaining('0 retained, 0 retiring, 0 updating'),
        findsOneWidget,
      );
      await h.prefs.setMode(DisplayMode.advanced);
      await tester.pumpAndSettle();
      final first = tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Confirm changes'),
          )
          .onPressed!;
      final cancel = tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Cancel preview'))
          .onPressed!;
      cancel();
      await tester.pumpAndSettle();
      expect(h.raw, '2030-01-02');
      h.repo.retained = 2;
      await h.tap('Preview changes');
      first();
      cancel();
      await tester.pumpAndSettle();
      expect(
        find.textContaining('2 retained, 2 retiring, 2 updating'),
        findsOneWidget,
      );
      expect(h.repo.submitted, isEmpty);
      final confirm = tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Confirm changes'),
          )
          .onPressed!;
      confirm();
      confirm();
      await tester.pumpAndSettle();
      expect(h.repo.submitted.single, same(h.repo.whole.last));
      expect(tester.widget<TextField>(zone).enabled, isFalse);
      h.repo.writes.single.complete(Right(h.repo.schedule));
      await tester.pumpAndSettle();
      expect(find.text('Confirm changes'), findsNothing);
      final done = tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Done'))
          .onPressed!;
      done();
      done();
      await tester.pumpAndSettle();
      expect(h.results, [true]);
    },
  );

  testWidgets(
    'invalid edits discard held previews; rejection needs reload and fresh consent',
    (tester) async {
      final h = _Harness(tester);
      await h.open();
      h.repo.pending = Completer();
      await h.tap('Preview changes');
      await h.edit(h.date, '2030-');
      h.repo.pending!.complete(Right(h.repo.whole.single));
      h.repo.pending = null;
      await tester.pumpAndSettle();
      expect(find.text('Confirm changes'), findsNothing);
      await h.edit(h.date, '2030-02-05');
      await h.tap('Preview changes');
      await h.tap('Confirm changes');
      h.repo.writes.single.complete(
        Left(
          ScheduleEditFailure(ScheduleEditError.stale, 'private diagnostics'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Reload and preview again'), findsOneWidget);
      expect(h.raw, '2030-02-05');
      expect(find.text('Confirm changes'), findsNothing);
      h.repo.schedule = _series(h.identity.userId, 3);
      await h.tap('Reload');
      expect(
        find.textContaining('Draft retained from revision 2'),
        findsOneWidget,
      );
      expect(h.raw, '2030-02-05');
      expect(h.repo.writes, hasLength(1));
      await h.tap('Preview changes');
      expect(h.repo.writes, hasLength(1));
      await h.tap('Confirm changes');
      expect(h.repo.writes, hasLength(2));
      await tester.pumpWidget(const SizedBox());
      h.repo.writes.last.complete(Right(h.repo.schedule));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('missing and late segment results never seed an unrelated form', (
    tester,
  ) async {
    final h = _Harness(tester);
    h.repo.segments = Completer();
    await h.open(suffix: true);
    await h.tap('Entire series');
    await h.edit(h.date, 'partial');
    h.repo.segments!.complete(const Right([]));
    h.repo.segments = null;
    await tester.pumpAndSettle();
    expect(h.raw, 'partial');
    h.repo.missing = true;
    await h.tap('This and future occurrences');
    expect(find.textContaining('cannot be matched safely'), findsOneWidget);
    expect(h.date, findsNothing);
    h.repo.segments = Completer();
    await h.tap('Reload');
    await tester.pumpWidget(const SizedBox());
    h.repo.segments!.complete(const Right([]));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'profile revocation is terminal even when the opening owner returns',
    (tester) async {
      final h = _Harness(tester);
      await h.open();
      await h.tap('Preview changes');
      final confirm = tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Confirm changes'),
          )
          .onPressed!;
      final owner = h.identity.currentUser;
      await h.pick();
      await h.identity.setCurrentUser(null);
      await h.identity.setCurrentUser(owner);
      confirm();
      await tester.pumpAndSettle();
      expect(h.repo.writes, isEmpty);
      expect(h.date, findsNothing);
      expect(find.byType(DatePickerDialog), findsNothing);
      expect(
        find.textContaining('unavailable for the selected profile'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'cancel and unchanged date retain preview; old picker results after reload or switch are ignored',
    (tester) async {
      final h = _Harness(tester);
      await h.open(suffix: true);
      await h.tap('Preview changes');
      await h.pick();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await h.pick();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm changes'), findsOneWidget);
      for (final switchScope in [false, true]) {
        final reload = tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Reload'))
            .onPressed!;
        final whole = tester
            .widget<ChoiceChip>(
              find.widgetWithText(ChoiceChip, 'Entire series'),
            )
            .onSelected!;
        await h.pick();
        if (switchScope) {
          whole(true);
        } else {
          reload();
        }
        await tester.pumpAndSettle();
        await tester.tap(find.text('15').last);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(h.raw, switchScope ? '2030-01-02' : '2030-01-01');
      }
      await h.tap('This and future occurrences');
      expect(h.raw, '2030-01-01');
    },
  );

  testWidgets(
    'inactive suffix count survives inheritance, disclosure and explicit confirmation',
    (tester) async {
      final h = _Harness(tester);
      await h.open(suffix: true);
      await h.tap('Show details');
      await h.tap('Inherit remaining ending');
      await h.tap('No end');
      await tester.tap(find.text('After a count').last);
      await tester.pumpAndSettle();
      final count = find.byKey(const ValueKey(ScheduleField.count));
      await h.edit(count, 'partial');
      await h.tap('Hide details');
      await h.tap('Preview changes');
      expect(tester.widget<TextField>(count).decoration?.errorText, isNotNull);
      expect(h.repo.suffixRequests, isEmpty);
      await h.tap('Inherit remaining ending');
      await h.tap('Preview changes');
      expect(h.repo.suffixRequests.single.rule.occurrenceLimit, isNull);
      expect(tester.widget<TextField>(count).controller!.text, 'partial');
      await h.tap('Inherit remaining ending');
      expect(find.text('Confirm changes'), findsNothing);
      await h.edit(count, '4');
      await h.tap('Preview changes');
      expect(h.repo.suffixRequests.last.inherit, isFalse);
      expect(h.repo.suffixRequests.last.rule.occurrenceLimit, 4);
      await h.tap('Confirm changes');
      expect(h.repo.submitted.single, same(h.repo.adjusted));
    },
  );

  testWidgets(
    'scope switch unmounts open recurrence menu before its selection can cross forms',
    (tester) async {
      final h = _Harness(tester);
      await h.open(suffix: true);
      final whole = tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Entire series'))
          .onSelected!;
      await h.tap('Daily');
      final weekly = find.text('Weekly').hitTestable();
      expect(weekly, findsOneWidget);
      whole(true);
      await tester.pumpAndSettle();
      // Framework versions may dismiss the old dropdown on dispose, or deliver
      // its result to a now-unmounted button. Neither may edit a retained draft.
      if (weekly.evaluate().isNotEmpty) {
        await tester.tap(weekly);
        await tester.pumpAndSettle();
      }
      await h.tap('Preview changes');
      expect(h.repo.whole.single.rule, h.repo.schedule.rule);
      await h.tap('This and future occurrences');
      await h.tap('Preview changes');
      expect(
        h.repo.suffixRequests.single.rule,
        h.repo.source.rule.withTermination(),
      );
      await h.pick();
      await tester.tap(find.text('15').last);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(h.raw, '2030-01-15');
      expect(find.text('Confirm changes'), findsNothing);
    },
  );
}
