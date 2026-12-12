// Native smoke for the R8 transaction adapter using an isolated temporary file.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zamaan/core/data/database/open_database_native.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    hide QuantityUnit;
import 'package:zamaan/core/di/init_dependencies.dart';
import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/occurrence_goal_attribution.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/materialization_window.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task_goal_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/navigation/occurrence_activity_composition.dart';

/// Isolates preference values; the SQLite connection itself uses the actual
/// native background isolate. No platform preference or live data is written.
final class _AuditPreferences implements FlutterSecureStorageWrapper {
  /// Test-owned key/value values.
  final _values = <String, String>{};

  /// Returns only this fixture's stored value.
  @override
  Future<String?> read(String key) async => _values[key];

  /// Stores a value exclusively in this test fixture.
  @override
  Future<void> write({required String key, required String value}) async {
    _values[key] = value;
  }
}

/// Unwraps a persistence result while preserving the original failure.
T _value<T>(EResult<T> result) =>
    result.fold((failure) => throw failure, (value) => value);

/// Runs on the Windows integration-test device, not the live application DB.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('7.6-B R9 Windows native activity transaction and reopen', (
    tester,
  ) async {
    expect(Platform.isWindows, isTrue);
    final directory = await Directory.systemTemp.createTemp(
      'zamaan-r9-activity-',
    );
    final file = File('${directory.path}${Platform.pathSeparator}audit.sqlite');
    final preferences = _AuditPreferences();
    final now = DateTime.utc(2030, 1, 2, 8);
    final date = CivilDate(2030, 1, 2);
    const calendar = ScheduleCalendar.gregorian;
    final ordinal = date.dayNumber(calendar);
    final target = WorkTarget.task('r9-native-task');
    try {
      await init(
        database: ZamaanDatabase(openNativeDatabase(file)),
        clock: () => now,
        preferenceStorage: preferences,
      );
      final identity = sl<CurrentUserProvider>();
      await identity.setCurrentUser(
        UserEntity.createLocal(displayName: 'Native activity audit'),
      );
      final owner = identity.userId;
      await sl<ZamaanDatabase>().customStatement(
        "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('r9-native-task',?,'Native audit',0,1,'medium','pending',0)",
        [owner],
      );
      final schedules = sl<ScheduleRepository>();
      final series = _value(
        await schedules.create(
          id: 'r9-native-series',
          target: target,
          rule: RecurrenceRule.once(
            calendar: calendar,
            anchor: date,
            time: const ScheduleTime.date(),
          ),
        ),
      );
      final row = _value(
        await schedules.materialize(
          series,
          MaterializationWindow(
            from: DateTime.utc(2030, 1, 2),
            until: DateTime.utc(2030, 1, 3),
            civilFrom: ordinal,
            civilUntil: ordinal + 1,
          ),
        ),
      ).single;
      final observed = _value(
        await schedules.occurrenceForEdit(series, row.id),
      );
      final authority = createOccurrenceActivityAuthority();
      final time = sl<TimeTrackingRepository>();
      final goals = sl<TaskGoalRepository>();
      final unit = QuantityUnit(
        id: 'r9-native-unit',
        label: 'pages',
        decimalPlaces: 2,
      );
      _value(await goals.createUnit(unit));
      final duration = _value(
        await goals.create(
          id: 'r9-native-duration',
          target: target,
          scope: TaskGoalScope.occurrence,
          value: DurationGoalTarget(const Duration(minutes: 30)),
        ),
      );
      final quantity = _value(
        await goals.create(
          id: 'r9-native-quantity',
          target: target,
          scope: TaskGoalScope.occurrence,
          value: QuantityGoalTarget(minorUnits: 200, unitId: unit.id),
        ),
      );
      // A successful inner write is still rolled back when the outer authority
      // is revoked. Neither session nor its first duration binding may survive.
      var current = true;
      final rejected = await authority.commit(observed, () async {
        final inner = await time.recordManual(
          sessionId: 'r9-rejected',
          target: target,
          occurrenceId: row.id,
          from: now,
          until: now.add(const Duration(minutes: 12)),
        );
        expect(inner.isRight(), isTrue);
        current = false;
        return inner;
      }, current: () => current);
      expect(rejected.isLeft(), isTrue);
      expect(
        await sl<ZamaanDatabase>()
            .customSelect('SELECT id FROM time_sessions')
            .get(),
        isEmpty,
      );
      final before = _value(
        await sl<OccurrenceGoalRepository>().occurrenceProgress(
          duration.id,
          row.id,
        ),
      );
      expect(before.attribution, OccurrenceGoalAttribution.preview);
      expect((before.progress as DurationProgress).value, Duration.zero);
      current = true;
      _value(
        await authority.commit(
          observed,
          () => time.recordManual(
            sessionId: 'r9-native-saved',
            target: target,
            occurrenceId: row.id,
            from: now,
            until: now.add(const Duration(minutes: 12)),
          ),
          current: () => current,
        ),
      );
      _value(
        await authority.commit(
          observed,
          () => goals.record(
            GoalProgressRecord(
              id: 'r9-native-progress',
              goalId: quantity.id,
              goalRevision: quantity.revision,
              occurrenceId: row.id,
              delta: 125,
              recordedAt: now,
            ),
          ),
          current: () => current,
        ),
      );
      _value(
        await goals.revise(
          quantity,
          QuantityGoalTarget(minorUnits: 300, unitId: unit.id),
        ),
      );
      // Simulate an older quantity entry without a binding on a second slot.
      // Only this test's temporary database receives synthetic history.
      final other = _value(
        await schedules.create(
          id: 'c-series',
          target: target,
          rule: RecurrenceRule.once(
            calendar: calendar,
            anchor: date,
            time: const ScheduleTime.date(),
          ),
        ),
      );
      final historical = _value(
        await schedules.materialize(
          other,
          MaterializationWindow(
            from: DateTime.utc(2030, 1, 2),
            until: DateTime.utc(2030, 1, 3),
            civilFrom: ordinal,
            civilUntil: ordinal + 1,
          ),
        ),
      ).single;
      await sl<ZamaanDatabase>().customStatement(
        "INSERT INTO goal_progress VALUES ('old',?,?,1,?,250,NULL,0)",
        [owner, quantity.id, historical.id],
      );
      final snapshots = sl<OccurrenceGoalRepository>();
      expect(
        _value(await snapshots.occurrenceProgress(quantity.id, historical.id))
            .attained,
        isNull,
      );
      _value(await snapshots.assignHistoricalTarget(quantity, historical.id));
      // Reconstruct the entire graph and use the exact same temporary file.
      await sl.reset();
      await init(
        database: ZamaanDatabase(openNativeDatabase(file)),
        clock: () => now,
        preferenceStorage: preferences,
      );
      expect(sl<CurrentUserProvider>().userId, owner);
      final reopenedGoals = sl<OccurrenceGoalRepository>();
      // Explicit attribution and exact overachievement survive a full reopen.
      final restored = _value(
        await reopenedGoals.occurrenceProgress(quantity.id, historical.id),
      );
      expect(
        restored.binding!.source,
        OccurrenceGoalBindingSource.historicalAssignment,
      );
      expect(restored.target, quantity);
      expect(restored.attained, isTrue);
      expect((restored.progress as QuantityProgress).minorUnits, 250);
      final savedDuration = _value(
        await reopenedGoals.occurrenceProgress(duration.id, row.id),
      );
      final savedQuantity = _value(
        await reopenedGoals.occurrenceProgress(quantity.id, row.id),
      );
      expect(savedDuration.attribution, OccurrenceGoalAttribution.bound);
      expect(savedDuration.target!.revision, 1);
      expect(
        (savedDuration.progress as DurationProgress).value,
        const Duration(minutes: 12),
      );
      expect(savedQuantity.attribution, OccurrenceGoalAttribution.bound);
      expect(savedQuantity.target!.revision, 1);
      expect((savedQuantity.progress as QuantityProgress).minorUnits, 125);
      final reference = await createOccurrenceActivityAuthority().reference(
        target,
        row.id,
      );
      expect(reference, isNotNull);
      final ref = reference!;
      expect(ref.scheduleId, series.id);
      expect(ref.nominalKey, row.nominalKey);
      expect(ref.civilDay, ordinal);
      expect(ref.startsAt, isNull);
      final db = sl<ZamaanDatabase>();
      final stored = await db
          .customSelect('SELECT id,occurrence_id FROM time_sessions')
          .getSingle();
      expect(stored.read<String>('id'), 'r9-native-saved');
      expect(stored.read<String>('occurrence_id'), row.id);
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    } finally {
      await sl.reset();
      // Deletes only the uniquely created fixture directory after DB disposal.
      await directory.delete(recursive: true);
    }
  });
}
