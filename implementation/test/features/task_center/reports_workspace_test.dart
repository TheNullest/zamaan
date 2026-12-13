import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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
