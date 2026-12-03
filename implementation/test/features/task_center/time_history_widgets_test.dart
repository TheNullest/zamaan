// Behavior verification for time history widgets. Synthetic fixtures isolate rollback,
// mapping, integrity and lifecycle assertions from production data.
//
import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/core/di/init_dependencies.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';
import 'package:zamaan/features/task_center/presentation/history/time_history_cubit.dart';
import 'package:zamaan/features/task_center/presentation/history/time_entry_editor.dart';
import 'package:zamaan/features/task_center/presentation/history/views/history_view.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:zamaan/main.dart';

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
  // Arrange only synthetic records/connections. Assertions below exercise the
  // named success/failure scenarios; teardown must never remove live user data.
  setUp(() async {
    await init(database: ZamaanDatabase(NativeDatabase.memory()));
    await sl<CurrentUserProvider>().setCurrentUser(
      UserEntity.createLocal(displayName: 'Local'),
    );
    final db = sl<ZamaanDatabase>();
    final owner = sl<CurrentUserProvider>().userId;
    await db.customStatement(
      "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Read',0,1,'medium','pending',0)",
      [owner],
    );
    await db.customStatement(
      "INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms) VALUES ('child',?,'task','Chapter','medium','pending',0)",
      [owner],
    );
  });
  tearDown(() => sl.reset());

  /// Computes duration from the supplied inputs using the explicit implementation below.
  /// Await the returned operation before relying on its outcome.
  Future<void> duration(WidgetTester tester, String minutes) async {
    await tester.ensureVisible(find.byKey(const ValueKey('time-duration')));
    await tester.enterText(
      find.byKey(const ValueKey('time-duration')),
      minutes,
    );
    await tester.tap(find.text('Apply duration'));
    await tester.pumpAndSettle();
  }

  /// Persists the requested draft/command before reporting success; failed writes preserve
  /// existing data.
  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Save time'));
    await tester.pumpAndSettle();
  }

  /// Computes unmount from the supplied inputs using the explicit implementation below.
  /// Await the returned operation before relying on its outcome.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }

  testWidgets(
    'standalone manual entry, overlap warning and correction audit remain visible',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HistoryView(
            createCubit: () => sl<TimeHistoryCubit>(),
            loadTargets: loadTimeTargets,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No time records yet.'), findsOneWidget);
      await tester.tap(find.text('Add manual entry'));
      await tester.pumpAndSettle();
      await duration(tester, '-1');
      expect(
        find.text('Enter a positive duration in whole minutes.'),
        findsOneWidget,
      );
      await duration(tester, '60');
      await save(tester);
      expect(find.text('Standalone'), findsOneWidget);
      final first =
          (await sl<TimeTrackingRepository>().watchHistory().first).single;
      expect(first.duration, const Duration(hours: 1));
      await tester.tap(find.text('Add manual entry'));
      await tester.pumpAndSettle();
      await save(tester);
      expect(find.textContaining('Saved with overlaps:'), findsOneWidget);
      expect(
        (await sl<TimeTrackingRepository>().watchHistory().first).length,
        2,
      );
      await tester.tap(
        find.byKey(ValueKey('time-record-${first.original.id}')),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Correct record').first);
      await tester.tap(find.text('Correct record').first);
      await tester.pumpAndSettle();
      await save(tester);
      expect(find.text('A correction reason is required.'), findsOneWidget);
      await duration(tester, '20');
      await tester.ensureVisible(
        find.byKey(const ValueKey('correction-reason')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('correction-reason')),
        'Reviewed entry',
      );
      await save(tester);
      final corrected =
          (await sl<TimeTrackingRepository>().watchHistory().first).singleWhere(
            (e) => e.original.id == first.original.id,
          );
      expect(corrected.original, first.original);
      expect(corrected.corrections.single.reason, 'Reviewed entry');
      expect(corrected.duration, const Duration(minutes: 20));
      expect(find.textContaining('Original:'), findsOneWidget);
      expect(find.textContaining('Correction 1:'), findsOneWidget);
      await unmount(tester);
    },
  );

  testWidgets(
    'manual and correction failures preserve dates, duration and reason for retry',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HistoryView(
            createCubit: () => sl<TimeHistoryCubit>(),
            loadTargets: loadTimeTargets,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add manual entry'));
      await tester.pumpAndSettle();
      await duration(tester, '25');
      await sl<ZamaanDatabase>().customStatement(
        "CREATE TEMP TRIGGER fail_segment BEFORE INSERT ON time_segments BEGIN SELECT RAISE(ABORT,'Injected failure'); END",
      );
      await save(tester);
      expect(find.byKey(const ValueKey('time-entry-error')), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('time-duration')))
            .controller!
            .text,
        '25',
      );
      expect(find.text('Elapsed: 1500 seconds'), findsOneWidget);
      expect(await sl<TimeTrackingRepository>().watchHistory().first, isEmpty);
      await sl<ZamaanDatabase>().customStatement('DROP TRIGGER fail_segment');
      await save(tester);
      final original =
          (await sl<TimeTrackingRepository>().watchHistory().first).single;
      await tester.tap(
        find.byKey(ValueKey('time-record-${original.original.id}')),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Correct record'));
      await tester.tap(find.text('Correct record'));
      await tester.pumpAndSettle();
      await duration(tester, '15');
      await tester.ensureVisible(
        find.byKey(const ValueKey('correction-reason')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('correction-reason')),
        'Preserve this reason',
      );
      await sl<ZamaanDatabase>().customStatement(
        "CREATE TEMP TRIGGER fail_correction BEFORE INSERT ON time_corrections BEGIN SELECT RAISE(ABORT,'Injected failure'); END",
      );
      await save(tester);
      expect(find.byKey(const ValueKey('time-entry-error')), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('correction-reason')))
            .controller!
            .text,
        'Preserve this reason',
      );
      expect(find.text('Elapsed: 900 seconds'), findsOneWidget);
      await sl<ZamaanDatabase>().customStatement(
        'DROP TRIGGER fail_correction',
      );
      await save(tester);
      expect(
        (await sl<TimeTrackingRepository>().watchHistory().first)
            .single
            .duration,
        const Duration(minutes: 15),
      );
      await unmount(tester);
    },
  );

  testWidgets(
    'task and subtask history routes isolate records and lock new entry association',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Read'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Task time history'));
      await tester.tap(find.text('Task time history'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add manual entry'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('time-target')), findsNothing);
      await save(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      final subtaskHistory = find.byTooltip('Subtask time history');
      // The title row may already be laid out just below the scroll viewport.
      // Center it in the body and settle the frame after returning from the
      // previous route; a laid-out finder alone can hit the fixed Save bar.
      await Scrollable.ensureVisible(
        tester.element(subtaskHistory),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      expect(subtaskHistory.hitTestable(), findsOneWidget);
      await tester.tap(subtaskHistory);
      await tester.pumpAndSettle();
      expect(find.text('No time records yet.'), findsOneWidget);
      await tester.tap(find.text('Add manual entry'));
      await tester.pumpAndSettle();
      await duration(tester, '10');
      await save(tester);
      expect(find.text('Read / Chapter'), findsOneWidget);
      expect(
        (await sl<TimeTrackingRepository>()
                .watchHistory(target: WorkTarget.task('task'))
                .first)
            .length,
        1,
      );
      expect(
        (await sl<TimeTrackingRepository>()
                .watchHistory(target: WorkTarget.subtask('child'))
                .first)
            .single
            .duration,
        const Duration(minutes: 10),
      );
      sl<GoRouter>().go(RoutePaths.history);
      await tester.pumpAndSettle();
      expect(find.text('Read / Chapter'), findsOneWidget);
      await tester.tap(find.text('Add manual entry'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('time-target')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Read').last);
      await tester.pumpAndSettle();
      await save(tester);
      expect(
        (await sl<TimeTrackingRepository>()
                .watchHistory(target: WorkTarget.task('task'))
                .first)
            .length,
        2,
      );
      await unmount(tester);
    },
  );

  testWidgets(
    'date and time picker cancellation preserves exact instants and invalid interval is rejected',
    (tester) async {
      final cubit = sl<TimeHistoryCubit>();
      final from = DateTime.utc(2026, 12, 1, 10, 0, 15, 123);
      final until = from.subtract(const Duration(minutes: 1));
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<TimeHistoryCubit>(
            create: (_) => cubit,
            child: TimeEntryEditor(
              options: const [],
              initialFrom: from,
              initialUntil: until,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('start-date')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('start-time')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      await save(tester);
      expect(find.text('End must be after start.'), findsOneWidget);
      expect(find.textContaining(from.toIso8601String()), findsOneWidget);
      expect(await sl<TimeTrackingRepository>().watchHistory().first, isEmpty);
      await unmount(tester);
    },
  );
}
