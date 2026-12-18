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
import 'package:zamaan/features/task_center/presentation/scheduling/occurrence_editor.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/schedule_draft.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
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

/// Exact command forwarded by the real E3-1 Cubit and ScheduleEdits facade.
typedef _Command = ({
  OccurrenceEditState observed,
  OccurrenceEditAction action,
  ScheduleDestination? destination,
  int? civilToday,
});

/// Creates a structured base or exception snapshot with a stable occurrence ID.
/// The test double only simulates responses; it is not evidence of persistence.
OccurrenceEditState _snapshot(
  String owner, {
  int revision = 1,
  int version = 0,
  bool protected = false,
  bool skipped = false,
  bool moved = false,
}) {
  const calendar = ScheduleCalendar.gregorian;
  final date = CivilDate(2030, 1, 5);
  final schedule = ScheduleDefinition(
    id: 'series',
    ownerId: owner,
    target: WorkTarget.task('task'),
    rule: RecurrenceRule.once(
      calendar: calendar,
      anchor: date,
      time: const ScheduleTime.date(),
    ),
    revision: revision,
  );
  final slot = OriginalScheduleSlot(
    originRevision: 1,
    calendar: calendar,
    date: date,
  );
  final destination = moved
      ? ScheduleDestination(
          calendar: calendar,
          date: CivilDate(2030, 1, 7),
          time: ScheduleTime.range(
            minuteOfDay: 1320,
            endMinute: 360,
            endsNextDay: true,
            zoneMode: ScheduleZoneMode.fixed,
            timezoneId: 'Europe/Berlin',
          ),
        )
      : null;
  return OccurrenceEditState(
    schedule: schedule,
    occurrence: ScheduleOccurrence(
      id: 'slot',
      scheduleId: 'series',
      scheduleRevision: 1,
      original: slot,
      placement: destination == null
          ? SchedulePlacement.date(date.dayNumber(calendar))
          : SchedulePlacement.timed(
              civilDay: destination.date.dayNumber(calendar),
              startsAt: DateTime.utc(2030, 1, 7, 21),
              endsAt: DateTime.utc(2030, 1, 8, 5),
              resolvedTimezone: 'Europe/Berlin',
            ),
      protected: protected,
      moved: moved,
    ),
    version: version,
    exception: skipped || moved
        ? ScheduleException(
            nominalKey: slot.key,
            version: version,
            destination: destination,
          )
        : null,
  );
}

/// Acknowledges a date-only move with the actual proposed destination. The
/// fixture never fabricates a resolved named-zone projection for timed moves.
OccurrenceEditState _savedDateMove(_Command command) {
  final destination = command.destination!;
  if (destination.time.shape != ScheduleShape.date) {
    throw StateError('This fixture acknowledges only date-only moves.');
  }
  final old = command.observed;
  final version = old.version + 1;
  return OccurrenceEditState(
    schedule: old.schedule,
    occurrence: ScheduleOccurrence(
      id: old.occurrence.id,
      scheduleId: old.schedule.id,
      scheduleRevision: old.occurrence.scheduleRevision,
      original: old.occurrence.original!,
      placement: SchedulePlacement.date(
        destination.date.dayNumber(destination.calendar),
      ),
      moved: true,
    ),
    version: version,
    exception: ScheduleException(
      nominalKey: old.occurrence.nominalKey,
      version: version,
      destination: destination,
    ),
  );
}

/// Records real workflow calls and explicitly scripts async read/write outcomes.
final class _Repository implements ScheduleRepository {
  /// Starts with the owned observed snapshot.
  _Repository(this.snapshot);

  /// Current result, replaceable to model an intervening committed edit.
  OccurrenceEditState snapshot;

  /// All attempted write commands, including rejected ones.
  final commands = <_Command>[];

  /// Counts base-rule reads; a moved occurrence should not need one.
  int segmentReads = 0;

  /// Optional asynchronous segment response for stale/disposed read tests.
  EResultFuture<List<ScheduleSegment>> Function()? segments;

  /// Optional explicitly scripted mutation response.
  EResultFuture<OccurrenceEditState> Function(_Command command)? write;

  /// Reads the requested token, rejecting a superseded revision.
  @override
  EResultFuture<OccurrenceEditState> occurrenceForEdit(
    ScheduleDefinition schedule,
    String occurrenceId,
  ) async =>
      schedule != snapshot.schedule || occurrenceId != snapshot.occurrence.id
      ? Left(
          ScheduleEditFailure(ScheduleEditError.stale, 'Occurrence changed.'),
        )
      : Right(snapshot);

  /// Returns the current definition for explicit reload.
  @override
  EResultFuture<List<ScheduleDefinition>> forTarget(WorkTarget target) async =>
      Right([snapshot.schedule]);

  /// Exposes the effective rule or a held result for a race scenario.
  @override
  EResultFuture<List<ScheduleSegment>> segmentsFor(
    ScheduleDefinition schedule,
  ) async {
    segmentReads++;
    if (segments case final handler?) return handler();
    return Right([
      ScheduleSegment(definition: snapshot.schedule, originRevision: 1),
    ]);
  }

  /// Records a command before returning the scripted acknowledgement/rejection.
  @override
  EResultFuture<OccurrenceEditState> editOccurrence(
    OccurrenceEditState observed,
    OccurrenceEditAction action, {
    ScheduleDestination? destination,
    int? civilToday,
  }) async {
    final command = (
      observed: observed,
      action: action,
      destination: destination,
      civilToday: civilToday,
    );
    commands.add(command);
    if (write case final handler?) return handler(command);
    throw StateError('Test must explicitly script the mutation result.');
  }

  /// Any unrelated workflow fails rather than simulating domain behavior.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Route fixture with real workflow, real display preference and fake storage.
final class _Fixture {
  /// Supplies optional exception and protection evidence at opening.
  _Fixture({bool skipped = false, bool moved = false, bool protected = false}) {
    repository = _Repository(
      _snapshot(
        identity.userId,
        skipped: skipped,
        moved: moved,
        protected: protected,
        version: skipped || moved ? 1 : 0,
      ),
    );
    preferences = DisplayPreferences(_Preferences(), identity);
    edits = ScheduleEdits(repository);
    opening = repository.snapshot.schedule;
  }

  /// Pinned profile throughout the normal scenario.
  final identity = _Identity();

  /// Repository responses and command history.
  late final _Repository repository;

  /// Real profile-local mode notifier with fake storage.
  late final DisplayPreferences preferences;

  /// Actual application facade consumed by the route.
  late final ScheduleEdits edits;

  /// Opening token; later rebuilds do not silently replace it.
  late final ScheduleDefinition opening;

  /// Deterministic local civil clock shared by the test editor.
  DateTime clock = DateTime(2030, 1, 2);

  /// Mounts the editor with production theme tokens. [locale] selects its
  /// copy while [displayCalendar] independently selects placement dates.
  Widget host({
    bool rtl = false,
    double scale = 1,
    Locale locale = const Locale('en'),
    ScheduleCalendar? displayCalendar,
  }) => MaterialApp(
    locale: locale,
    supportedLocales: const [Locale('en'), Locale('fa')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ZamaanDesign.dark,
    builder: (context, child) => DisplayModeScope(
      preferences: preferences,
      child: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    ),
    home: OccurrenceEditor(
      edits: edits,
      schedule: opening,
      occurrenceId: 'slot',
      title: 'Private task',
      displayCalendar: displayCalendar,
      identity: identity,
      clock: () => clock,
    ),
  );

  /// Unmounts the route before disposing the composition-owned preference and
  /// identity. No late callbacks should try to update its controllers.
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    preferences.dispose();
    await identity.changes.close();
    await tester.pump();
  }
}

/// Opens a visible action even when the responsive form must scroll.
Future<void> _tap(
  WidgetTester tester,
  String label, {
  bool settle = true,
}) async {
  final finder = find.text(label);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// Enters raw text through the widget, not by mutating the draft directly.
Future<void> _enter(
  WidgetTester tester,
  ScheduleField field,
  String value,
) async {
  final finder = find.byKey(ValueKey(field));
  await tester.ensureVisible(finder);
  await tester.enterText(finder, value);
  await tester.pump();
}

/// Reads the real field controller after rebuild/recovery.
String _value(WidgetTester tester, ScheduleField field) =>
    tester.widget<TextField>(find.byKey(ValueKey(field))).controller!.text;

/// Exercises the actual standalone editor. SQLite and calendar integration are
/// verified in existing regressions and later E3-2 work packages, not faked here.
void main() {
  late _Fixture fixture;

  /// Creates an isolated viewport and mounts the chosen opening snapshot.
  Future<void> mount(
    WidgetTester tester, {
    bool skipped = false,
    bool moved = false,
    bool protected = false,
    bool rtl = false,
    double scale = 1,
    Size size = const Size(1100, 1000),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    fixture = _Fixture(skipped: skipped, moved: moved, protected: protected);
    await tester.pumpWidget(fixture.host(rtl: rtl, scale: scale));
    await tester.pumpAndSettle();
  }

  /// Use an English/Gregorian rule in a Persian/Jalali view and verify that
  /// closing and reopening the move form preserves raw input without editing.
  testWidgets(
    'Persian occurrence keeps Jalali display separate from move intent',
    (tester) async {
      fixture = _Fixture();
      await tester.pumpWidget(
        fixture.host(
          rtl: true,
          locale: const Locale('fa'),
          displayCalendar: ScheduleCalendar.jalali,
        ),
      );
      final row = fixture.repository.snapshot.occurrence;
      final jalali = ScheduleCalendar.jalali.dateFromDayNumber(
        row.placement.civilDay!,
      );
      await tester.pumpAndSettle();
      expect(find.text('جزئیات رخداد'), findsOneWidget);
      expect(
        find.textContaining('${jalali.coordinate} (جلالی)'),
        findsOneWidget,
      );
      await _tap(tester, 'جابه‌جایی این رخداد');
      expect(_value(tester, ScheduleField.date), '2030-01-05');
      await _enter(tester, ScheduleField.date, '۲۰۳۰-۰۱-۰۸');
      await _tap(tester, 'بستن فرم جابه‌جایی');
      expect(find.byKey(const ValueKey(ScheduleField.date)), findsNothing);
      await _tap(tester, 'جابه‌جایی این رخداد');
      expect(_value(tester, ScheduleField.date), '۲۰۳۰-۰۱-۰۸');
      expect(fixture.repository.commands, isEmpty);
      await fixture.close(tester);
    },
  );

  testWidgets(
    'move is seeded from base intent and changing input invalidates confirmation',
    (tester) async {
      await mount(tester);
      final observed = fixture.repository.snapshot;
      await _tap(tester, 'Move this occurrence');
      expect(_value(tester, ScheduleField.date), '2030-01-05');
      expect(fixture.repository.segmentReads, 1);
      await _enter(tester, ScheduleField.date, '2030-01-08');
      await _tap(tester, 'Review move');
      expect(find.text('Confirm change'), findsOneWidget);
      expect(fixture.repository.commands, isEmpty);
      await _enter(tester, ScheduleField.date, '2030-01-09');
      expect(find.text('Confirm change'), findsNothing);
      await _tap(tester, 'Review move');
      fixture.repository.write = (command) async =>
          Right(_savedDateMove(command));
      await _tap(tester, 'Confirm change');
      final command = fixture.repository.commands.single;
      expect(command.observed, same(observed));
      expect(command.action, OccurrenceEditAction.move);
      expect(command.destination!.date, CivilDate(2030, 1, 9));
      expect(
        command.civilToday,
        CivilDate(2030, 1, 2).dayNumber(ScheduleCalendar.gregorian),
      );
      expect(find.text('Occurrence change saved.'), findsOneWidget);
      await fixture.close(tester);
    },
  );

  testWidgets('invalid raw date does not prepare a mutation', (tester) async {
    await mount(tester);
    await _tap(tester, 'Move this occurrence');
    await _enter(tester, ScheduleField.date, '2030-02-31');
    await _tap(tester, 'Review move');
    expect(find.text('Invalid Gregorian date.'), findsOneWidget);
    expect(find.text('Confirm change'), findsNothing);
    expect(fixture.repository.commands, isEmpty);
    await fixture.close(tester);
  });

  testWidgets(
    'skip cancel is read-only and explicit confirmation submits once',
    (tester) async {
      await mount(tester);
      await _tap(tester, 'Skip this occurrence');
      await _tap(tester, 'Cancel change');
      expect(fixture.repository.commands, isEmpty);
      await _tap(tester, 'Skip this occurrence');
      fixture.repository.write = (_) async =>
          Right(_snapshot(fixture.identity.userId, skipped: true, version: 1));
      await _tap(tester, 'Confirm change');
      expect(
        fixture.repository.commands.single.action,
        OccurrenceEditAction.skip,
      );
      expect(find.text('Skipped · Last stored placement'), findsOneWidget);
      expect(find.text('Occurrence change saved.'), findsOneWidget);
      await fixture.close(tester);
    },
  );

  testWidgets(
    'skipped occurrence offers restore only with exact observed version',
    (tester) async {
      await mount(tester, skipped: true);
      final observed = fixture.repository.snapshot;
      expect(find.text('Move this occurrence'), findsNothing);
      expect(find.text('Skip this occurrence'), findsNothing);
      await _tap(tester, 'Restore occurrence');
      expect(find.textContaining('applicable base rule'), findsOneWidget);
      fixture.repository.write = (_) async =>
          Right(_snapshot(fixture.identity.userId, version: 2));
      await _tap(tester, 'Confirm change');
      expect(fixture.repository.commands.single.observed, same(observed));
      expect(fixture.repository.commands.single.observed.version, 1);
      expect(
        fixture.repository.commands.single.action,
        OccurrenceEditAction.restore,
      );
      expect(fixture.repository.commands.single.destination, isNull);
      await fixture.close(tester);
    },
  );

  testWidgets(
    'moved range preserves stored intent and hidden input across mode changes',
    (tester) async {
      await mount(tester, moved: true);
      await _tap(tester, 'Move this occurrence');
      expect(_value(tester, ScheduleField.date), '2030-01-07');
      expect(_value(tester, ScheduleField.start), '22:00');
      expect(_value(tester, ScheduleField.end), '06:00');
      expect(fixture.repository.segmentReads, 0);
      await fixture.preferences.setMode(DisplayMode.advanced);
      await tester.pumpAndSettle();
      expect(_value(tester, ScheduleField.zone), 'Europe/Berlin');
      await _enter(tester, ScheduleField.zone, 'Europe/');
      await fixture.preferences.setMode(DisplayMode.simple);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey(ScheduleField.zone)), findsNothing);
      await fixture.preferences.setMode(DisplayMode.advanced);
      await tester.pumpAndSettle();
      expect(_value(tester, ScheduleField.zone), 'Europe/');
      expect(_value(tester, ScheduleField.start), '22:00');
      expect(fixture.repository.commands, isEmpty);
      await fixture.close(tester);
    },
  );

  // Simulate a stale write, then reload a newer revision and require a fresh
  // confirmation while the user's raw move input survives the failure.
  testWidgets(
    'rejected mutation retains raw draft; reload requires new confirmation',
    (tester) async {
      await mount(tester);
      await _tap(tester, 'Move this occurrence');
      await _enter(tester, ScheduleField.date, '2030-02-09');
      await _tap(tester, 'Review move');
      fixture.repository.write = (_) async => Left(
        ScheduleEditFailure(ScheduleEditError.stale, 'Reload required.'),
      );
      await _tap(tester, 'Confirm change');
      expect(
        find.text(
          'Reload to obtain current edit tokens. Your move input is retained.',
        ),
        findsOneWidget,
      );
      expect(_value(tester, ScheduleField.date), '2030-02-09');
      fixture.repository.snapshot = _snapshot(
        fixture.identity.userId,
        revision: 2,
        version: 2,
      );
      await _tap(tester, 'Reload occurrence');
      expect(_value(tester, ScheduleField.date), '2030-02-09');
      expect(find.text('Confirm change'), findsNothing);
      expect(fixture.repository.commands.length, 1);
      await _tap(tester, 'Review move');
      fixture.repository.write = (command) async =>
          Right(_savedDateMove(command));
      await _tap(tester, 'Confirm change');
      expect(fixture.repository.commands.last.observed.schedule.revision, 2);
      expect(fixture.repository.commands.last.observed.version, 2);
      await fixture.close(tester);
    },
  );

  testWidgets('positive persisted protection renders read-only details', (
    tester,
  ) async {
    await mount(tester, protected: true);
    expect(find.textContaining('read-only'), findsOneWidget);
    expect(find.text('Move this occurrence'), findsNothing);
    expect(find.text('Skip this occurrence'), findsNothing);
    expect(fixture.repository.commands, isEmpty);
    await fixture.close(tester);
  });

  testWidgets(
    'profile revocation permanently hides old details and confirmation',
    (tester) async {
      await mount(tester);
      final owner = fixture.identity.currentUser;
      await _tap(tester, 'Skip this occurrence');
      expect(find.text('Confirm change'), findsOneWidget);
      await fixture.identity.setCurrentUser(null);
      await tester.pumpAndSettle();
      expect(find.text('Private task'), findsNothing);
      expect(find.text('Confirm change'), findsNothing);
      await fixture.identity.setCurrentUser(owner);
      await tester.pumpAndSettle();
      expect(find.text('Private task'), findsNothing);
      expect(fixture.repository.commands, isEmpty);
      await fixture.close(tester);
    },
  );

  testWidgets('intervening occurrence change rejects a mismatched form seed', (
    tester,
  ) async {
    await mount(tester);
    final held = Completer<EResult<List<ScheduleSegment>>>();
    final initial = fixture.repository.snapshot;
    fixture.repository.segments = () => held.future;
    await _tap(tester, 'Move this occurrence', settle: false);
    fixture.repository.snapshot = _snapshot(
      fixture.identity.userId,
      version: 1,
      moved: true,
    );
    held.complete(
      Right([ScheduleSegment(definition: initial.schedule, originRevision: 1)]),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('changed while preparing'), findsOneWidget);
    expect(find.byKey(const ValueKey(ScheduleField.date)), findsNothing);
    expect(fixture.repository.commands, isEmpty);
    await fixture.close(tester);
  });

  testWidgets(
    'pending submission cannot be duplicated and late result after disposal is safe',
    (tester) async {
      await mount(tester);
      final held = Completer<EResult<OccurrenceEditState>>();
      fixture.repository.write = (_) => held.future;
      await _tap(tester, 'Skip this occurrence');
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Confirm change'),
      );
      button.onPressed!();
      button.onPressed!();

      // Deliver the asynchronous Cubit notification and rebuild
      // the editor while the repository command remains pending.
      await tester.pump();
      await tester.pump();

      expect(fixture.repository.commands.length, 1);

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is LinearProgressIndicator &&
              widget.semanticsLabel == 'Saving change',
        ),
        findsOneWidget,
      );

      expect(find.text('Confirm change'), findsNothing);
      await fixture.close(tester);
      held.complete(
        Right(_snapshot(fixture.identity.userId, skipped: true, version: 1)),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'revoking a profile during a held seed read cannot publish a draft',
    (tester) async {
      await mount(tester);
      final held = Completer<EResult<List<ScheduleSegment>>>();
      final initial = fixture.repository.snapshot;
      fixture.repository.segments = () => held.future;
      await _tap(tester, 'Move this occurrence', settle: false);
      await fixture.identity.setCurrentUser(null);
      await tester.pumpAndSettle();
      held.complete(
        Right([
          ScheduleSegment(definition: initial.schedule, originRevision: 1),
        ]),
      );
      await tester.pumpAndSettle();
      expect(find.text('Private task'), findsNothing);
      expect(find.byKey(const ValueKey(ScheduleField.date)), findsNothing);
      expect(fixture.repository.commands, isEmpty);
      expect(tester.takeException(), isNull);
      await fixture.close(tester);
    },
  );

  testWidgets('moved occurrence can restore without proposing another move', (
    tester,
  ) async {
    await mount(tester, moved: true);
    final initial = fixture.repository.snapshot;
    await _tap(tester, 'Restore occurrence');
    fixture.repository.write = (_) async =>
        Right(_snapshot(fixture.identity.userId, version: 2));
    await _tap(tester, 'Confirm change');
    final command = fixture.repository.commands.single;
    expect(command.observed, same(initial));
    expect(command.action, OccurrenceEditAction.restore);
    expect(command.destination, isNull);
    expect(fixture.repository.segmentReads, 0);
    await fixture.close(tester);
  });

  testWidgets(
    'narrow RTL scaled-text form remains scrollable and retains input',
    (tester) async {
      await mount(
        tester,
        moved: true,
        rtl: true,
        scale: 1.5,
        size: const Size(340, 700),
      );
      await _tap(tester, 'Move this occurrence');
      await _tap(tester, 'Show advanced options');
      await _enter(tester, ScheduleField.zone, 'Asia/Tehran');
      await _tap(tester, 'Review move');
      expect(find.text('Confirm change'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _tap(tester, 'Cancel change');
      expect(_value(tester, ScheduleField.zone), 'Asia/Tehran');
      await fixture.close(tester);
    },
  );
}
