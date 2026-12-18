import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/time_accounting.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';
import 'package:zamaan/features/task_center/presentation/history/history_filters.dart';
import 'package:zamaan/features/task_center/presentation/reports/report_summary.dart';
import 'package:zamaan/features/task_center/presentation/reports/views/reports_view.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';

/// Creates synthetic observed rows, retaining original data and optional audit
/// revisions. No report test may write into a real repository.
TimeHistoryEntry _entry(
  String id,
  DateTime start, {
  DateTime? end,
  WorkTarget? target,
  TimeRecordSource source = TimeRecordSource.manual,
  List<TimeCorrection> corrections = const [],
}) => TimeHistoryEntry(
  original: TimeSegment(
    id: id,
    sessionId: 'session-$id',
    startsAt: start,
    endsAt: end,
  ),
  source: source,
  state: end == null ? TimerSessionState.running : TimerSessionState.stopped,
  targetLabel: 'Shared title',
  target: target,
  corrections: corrections,
);

/// Read-only fake: any unexpected command reaches noSuchMethod and fails.
class _History implements TimeTrackingRepository {
  /// Creates a controllable observation for the isolated widget fixture.
  _History();

  /// Synthetic observed values/errors; no persistence or timer commands.
  final events = StreamController<List<TimeHistoryEntry>>.broadcast();

  /// Counts observations to verify retry and layout lifecycle behavior.
  int subscriptions = 0;

  /// Supplies only the requested global history stream.
  @override
  Stream<List<TimeHistoryEntry>> watchHistory({WorkTarget? target}) {
    expect(target, isNull);
    subscriptions++;
    return events.stream;
  }

  /// Rejects calls to all other repository methods.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Synthetic local identity with explicit notifications and no storage access.
class _Identity implements CurrentUserProvider {
  /// Captures a synthetic local owner.
  _Identity(this.currentUser);

  /// Current owner used by the report guard.
  @override
  UserEntity? currentUser;

  /// Controlled profile events, including rapid away/back changes.
  final events = StreamController<UserEntity?>.broadcast(sync: true);

  /// Returns an empty ID for revoked identity.
  @override
  String get userId => currentUser?.id ?? '';

  /// Identity observation consumed by the retained report branch.
  @override
  Stream<UserEntity?> get userChanges => events.stream;

  /// Publishes an explicit synthetic profile change.
  void change(UserEntity? user) {
    currentUser = user;
    events.add(user);
  }

  /// Rejects unexpected profile operations; report access is read-only.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Verifies effective windows, exact associations, lifecycle and responsive UI
/// independently of database I/O and production user data.
void main() {
  // Cross-midnight intervals, a nested correction, triple overlap, a touching
  // interval, a zero-credit close and an open interval exercise exact coverage.
  test('period coverage clips and unions without altering records', () {
    final day = DateTime(2026, 12, 13);
    final next = DateTime(2026, 12, 14);
    final rows = [
      _entry(
        'cross',
        DateTime(2026, 12, 12, 23),
        end: DateTime(2026, 12, 13, 2),
      ),
      _entry(
        'nested',
        DateTime(2026, 12, 13, 1),
        end: DateTime(2026, 12, 13, 2),
      ),
      _entry(
        'corrected',
        DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 1, 1),
        corrections: [
          TimeCorrection(
            revision: 1,
            startsAt: DateTime(2026, 12, 13, 1),
            endsAt: DateTime(2026, 12, 13, 3),
            reason: 'Reviewed',
            createdAt: day,
          ),
        ],
      ),
      _entry(
        'touch',
        DateTime(2026, 12, 13, 3),
        end: DateTime(2026, 12, 13, 4),
      ),
      _entry(
        'tail',
        DateTime(2026, 12, 13, 23),
        end: DateTime(2026, 12, 14, 2),
      ),
      _entry('outside', next, end: DateTime(2026, 12, 14, 1)),
      _entry('before', DateTime(2026, 12, 12, 22), end: day),
      _entry('zero', day, end: day, source: TimeRecordSource.timer),
      _entry(
        'open',
        DateTime(2026, 12, 12, 22),
        source: TimeRecordSource.timer,
      ),
    ];
    final now = DateTime(2026, 12, 13, 12);
    final report = ReportSummary.fromHistory(
      rows,
      const HistoryFilter(period: HistoryPeriod.today),
      now,
    );
    expect(report.duration, '07:00:00');
    expect(report.uniqueDuration, '05:00:00');
    expect(report.duplicatedDuration, '02:00:00');
    expect(report.closedCount, 6);
    expect(report.openCount, 1);
    final equivalent = ReportSummary.fromHistory(
      rows,
      HistoryFilter(
        period: HistoryPeriod.custom,
        range: DateTimeRange(start: day, end: day),
        jalali: true,
      ),
      now,
    );
    expect(equivalent.coverage.recordedMicros, report.coverage.recordedMicros);
    expect(equivalent.coverage.uniqueMicros, report.coverage.uniqueMicros);
    expect(rows.first.original.startsAt, DateTime(2026, 12, 12, 23));
    expect(rows[2].corrections.single.reason, 'Reviewed');
  });

  // Inject explicit short/long UTC windows representing DST civil-day edges;
  // the arithmetic must use actual instants, never assume a 24-hour day.
  test(
    'coverage honors short and long windows and exact fractional totals',
    () {
      final local = DateTime(2026, 3, 29, 12);
      final civil = const HistoryFilter(period: HistoryPeriod.today)
          .window(local);
      expect(civil.start, DateTime(2026, 3, 29).toUtc());
      expect(civil.end, DateTime(2026, 3, 30).toUtc());
      final start = DateTime.utc(2026, 3, 29);
      for (final hours in [23, 25]) {
        final end = start.add(Duration(hours: hours));
        final coverage = TimeCoverage.fromEntries([
          _entry(
            'spans',
            start.subtract(const Duration(hours: 1)),
            end: end.add(const Duration(hours: 1)),
          ),
        ], window: TimeAccountingWindow(start: start, end: end));
        expect(
          coverage.uniqueMicros,
          BigInt.from(Duration(hours: hours).inMicroseconds),
        );
        expect(coverage.duplicatedMicros, BigInt.zero);
      }
      final end = start.add(const Duration(milliseconds: 600));
      final coverage = TimeCoverage.fromEntries([
        _entry('one', start, end: end),
        _entry('two', start, end: end),
        _entry('three', start, end: end),
      ]);
      expect(coverage.recordedMicros, BigInt.from(1800000));
      expect(coverage.uniqueMicros, BigInt.from(600000));
      expect(coverage.duplicatedMicros, BigInt.from(1200000));
    },
  );

  // A retained report must refresh without new history emissions or replacing
  // its read subscription, both at a civil-day check and on resume.
  testWidgets('relative report refreshes at day change and resume', (
    tester,
  ) async {
    final history = _History();
    final identity = _Identity(UserEntity.createLocal(displayName: 'Local'));
    var now = DateTime(2026, 12, 13, 23, 59, 50);
    await tester.pumpWidget(
      MaterialApp(
        home: ReportsView(
          repository: history,
          identity: identity,
          clock: () => now,
        ),
      ),
    );
    history.events.add([
      _entry(
        'first',
        DateTime(2026, 12, 13, 10),
        end: DateTime(2026, 12, 13, 11),
      ),
      _entry(
        'overlap',
        DateTime(2026, 12, 13, 10, 15),
        end: DateTime(2026, 12, 13, 10, 30),
      ),
      _entry(
        'second',
        DateTime(2026, 12, 14, 10),
        end: DateTime(2026, 12, 14, 12),
      ),
      _entry(
        'third',
        DateTime(2026, 12, 15, 10),
        end: DateTime(2026, 12, 15, 13),
      ),
    ]);
    await tester.pumpAndSettle();
    final today = find.byKey(const ValueKey('reports-period-today'));
    await tester.tap(today);
    await tester.pumpAndSettle();
    final duration = find.byKey(const ValueKey('reports-duration'));
    expect(tester.widget<Text>(duration).data, '01:15:00');
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('reports-unique-duration')))
          .data,
      '01:00:00',
    );
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey('reports-duplicated-duration')),
          )
          .data,
      '00:15:00',
    );
    now = DateTime(2026, 12, 14);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(duration).data, '02:00:00');
    now = DateTime(2026, 12, 15);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(duration).data, '03:00:00');
    expect(history.subscriptions, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    await history.events.close();
    await identity.events.close();
  });

  test(
    'report totals keep corrections, source and exact association semantics',
    () {
      final now = DateTime(2026, 12, 13, 12);
      final task = WorkTarget.task('same');
      final subtask = WorkTarget.subtask('same');
      final start = DateTime(2026, 12, 13, 11);
      final rows = [
        _entry(
          'parent',
          start,
          end: start.add(const Duration(minutes: 20)),
          target: task,
          source: TimeRecordSource.timer,
        ),
        _entry(
          'child',
          start,
          end: start.add(const Duration(minutes: 30)),
          target: subtask,
        ),
        _entry('open', start, target: task, source: TimeRecordSource.timer),
        _entry(
          'standalone',
          DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 1, 1),
          corrections: [
            TimeCorrection(
              revision: 1,
              startsAt: start,
              endsAt: start.add(const Duration(minutes: 10)),
              reason: 'Correct date',
              createdAt: now,
            ),
          ],
        ),
        _entry('old', DateTime(2026, 12, 1), end: DateTime(2026, 12, 1, 1)),
      ];
      final report = ReportSummary.fromHistory(
        rows,
        const HistoryFilter(period: HistoryPeriod.today),
        now,
      );
      expect(report.duration, '01:00:00');
      expect(report.uniqueDuration, '00:30:00');
      expect(report.duplicatedDuration, '00:30:00');
      expect(report.timerDuration, '00:20:00');
      expect(report.manualDuration, '00:40:00');
      expect(report.closedCount, 3);
      expect(report.openCount, 1);
      expect(report.groups.map((group) => group.target).toSet(), {
        task,
        subtask,
        null,
      });
      expect(
        report.groups.singleWhere((group) => group.target == task).duration,
        '00:20:00',
      );
      expect(
        report.groups.singleWhere((group) => group.target == subtask).duration,
        '00:30:00',
      );
      expect(
        ReportSummary.fromHistory(rows, const HistoryFilter(), now).duration,
        '02:00:00',
      );
      expect(rows.length, 5);
      expect(rows[3].original.startsAt, DateTime(2026, 12, 1));
    },
  );

  testWidgets('report filters react to records and survive resizing and RTL', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final history = _History();
    final identity = _Identity(UserEntity.createLocal(displayName: 'Local'));
    final now = DateTime(2026, 12, 13, 12);
    await tester.pumpWidget(
      MaterialApp(
        theme: ZamaanDesign.dark,
        locale: const Locale('fa'),
        supportedLocales: const [Locale('en'), Locale('fa')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(1.3)),
          child: child!,
        ),
        home: ReportsView(
          repository: history,
          identity: identity,
          clock: () => now,
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final start = DateTime(2026, 12, 13, 11);
    final rows = [
      _entry('recent', start, end: start.add(const Duration(minutes: 25))),
      _entry('old', DateTime(2026, 12, 1), end: DateTime(2026, 12, 1, 1)),
    ];
    history.events.add(rows);
    await tester.pumpAndSettle();
    final duration = find.byKey(const ValueKey('reports-duration'));
    final all = find.byKey(const ValueKey('reports-period-all'));
    expect(tester.widget<Text>(duration).data, '00:25:00');
    expect(Directionality.of(tester.element(all)), TextDirection.rtl);
    await tester.ensureVisible(all);
    await tester.tap(all);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(duration).data, '01:25:00');
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(all).selected, isTrue);
    expect(tester.widget<Text>(duration).data, '01:25:00');
    expect(history.subscriptions, 1);
    history.events.add([rows.first]);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(duration).data, '00:25:00');

    // The Persian custom dialog rejects an impossible month day and accepts
    // mixed numeral blocks for the last date of the Jalali leap year.
    final scroll = find
        .descendant(
          of: find.byKey(const PageStorageKey('reports-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    tester.state<ScrollableState>(scroll).position.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('reports-jalali')).hitTestable(),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('reports-period-custom')).hitTestable(),
    );
    await tester.pumpAndSettle();
    final first = find.byKey(const ValueKey('jalali-range-start'));
    final last = find.byKey(const ValueKey('jalali-range-end'));
    final apply = find.byKey(const ValueKey('apply-jalali-range'));
    await tester.enterText(first, '۱۴۰۳-۱۲-۳۱');
    await tester.enterText(last, '١٤٠٣-١٢-٣٠');
    await tester.tap(apply);
    await tester.pumpAndSettle();
    expect(apply, findsOneWidget);
    await tester.enterText(first, '۱۴۰۳-۱۲-۳۰');
    await tester.tap(apply);
    await tester.pumpAndSettle();
    final midnight = DateTime(2025, 3, 20);
    history.events.add([
      _entry(
        'boundary',
        DateTime(2025, 3, 19, 23),
        end: DateTime(2025, 3, 20, 1),
      ),
      _entry('next-day', DateTime(2025, 3, 21), end: DateTime(2025, 3, 21, 1)),
    ]);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(duration).data, '01:00:00');
    final days = find.byKey(const PageStorageKey('reports-daily-breakdown'));
    await Scrollable.ensureVisible(tester.element(days), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: days, matching: find.byType(ListTile)).first,
    );
    await tester.pumpAndSettle();
    final day = find.byKey(ValueKey(('report-day', midnight)));
    expect(
      find.descendant(of: day, matching: find.textContaining('01:00:00')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await history.events.close();
    await identity.events.close();
  });

  testWidgets(
    'report errors hide stale rows and owner changes revoke retained view',
    (tester) async {
      final history = _History();
      final owner = UserEntity.createLocal(displayName: 'Local');
      final identity = _Identity(owner);
      final now = DateTime(2026, 12, 13, 12);
      await tester.pumpWidget(
        MaterialApp(
          home: ReportsView(
            repository: history,
            identity: identity,
            clock: () => now,
          ),
        ),
      );
      final row = _entry('row', now, end: now.add(const Duration(minutes: 15)));
      history.events.add([row]);
      await tester.pumpAndSettle();
      final duration = find.byKey(const ValueKey('reports-duration'));
      expect(tester.widget<Text>(duration).data, '00:15:00');
      history.events.addError(StateError('private diagnostic'));
      await tester.pumpAndSettle();
      expect(duration, findsNothing);
      expect(find.text('Unable to load reports.'), findsOneWidget);
      expect(find.textContaining('private diagnostic'), findsNothing);
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(duration, findsNothing);
      expect(history.subscriptions, 2);
      history.events.add([row]);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(duration).data, '00:15:00');
      identity.change(UserEntity.createLocal(displayName: 'Another profile'));
      identity.change(owner);
      history.events.add([row]);
      await tester.pumpAndSettle();
      expect(duration, findsNothing);
      expect(find.text('Workspace unavailable.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await history.events.close();
      await identity.events.close();
    },
  );
}
