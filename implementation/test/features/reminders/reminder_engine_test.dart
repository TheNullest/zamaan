import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/reminders/application/reminder_contracts.dart';
import 'package:zamaan/features/reminders/application/reminder_cubit.dart';
import 'package:zamaan/features/reminders/data/drift_reminder_repository.dart';
import 'package:zamaan/features/reminders/domain/reminder_intent.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_schedule_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/work_record_access.dart';
import 'package:zamaan/features/task_center/data/timezone/iana_schedule_timezones.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_edit.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_temporal_resolver.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_timezone.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';

/// Extracts successful results and fails at the exact rejected command.
T _right<T>(EResult<T> result) =>
    result.fold((failure) => throw failure, (value) => value);

/// Mutable deterministic device zone for authoritative refresh tests.
final class _Zone implements DeviceScheduleZoneProvider {
  /// Active IANA identity supplied by the test without platform lookup.
  String name = 'UTC';

  /// Captures the current test zone once for each materialization check.
  @override
  Future<String> capture() async => name;
}

/// Deterministic device adapter. Its cached IDs and gates model process
/// interruption at external-call boundaries without claiming native delivery.
final class _Gateway implements ReminderGateway {
  /// Capability returned until the test simulates permission or settings changes.
  ReminderCapability current = ReminderCapability.exact;

  /// Known pending IDs and fingerprints, one slot per stable native ID.
  final requests = <int, String>{};

  /// Cache retained after a simulated cancellation without acknowledgement.
  final staleCache = <int, String>{};

  /// Scheduling attempts, including those that throw before or after accepting.
  final operations = <(int, ReminderPrecision, DateTime)>[];

  /// Recorded cancellation attempts, including recoverable failures.
  final cancellations = <int>[];

  /// Completes when one held native request begins, if assigned by a test.
  Completer<void>? entered;

  /// Holds the native scheduling call until the test resolves a race.
  Completer<void>? release;

  /// Rejects the next exact call and leaves ordinary permission available.
  bool loseExact = false;

  /// Throws after the next accepted schedule to model interrupted acknowledgement.
  bool loseAcknowledgement = false;

  /// Rejects the next schedule before replacing any existing native effect.
  bool rejectSchedule = false;

  /// Throws on the next cancellation before removing the native request.
  bool failCancel = false;

  /// Models the kernel canceling an alarm while the adapter still lists it.
  bool loseCancellationAcknowledgement = false;

  /// Number of user-initiated permission requests received by the fake.
  int prompts = 0;

  /// Returns the current simulated permission state.
  @override
  Future<ReminderCapability> capability() async => current;

  /// Returns a snapshot of accepted native operations.
  @override
  Future<Map<int, String>> pending() async =>
      Map.unmodifiable({...staleCache, ...requests});

  /// Simulates approved precise permission only through an explicit action.
  @override
  Future<void> requestExactAlarms() async {
    prompts++;
    current = ReminderCapability.exact;
  }

  /// Simulates enabling ordinary notification permission.
  @override
  Future<void> requestNotifications() async {
    prompts++;
    current = ReminderCapability.approximate;
  }

  /// Replaces the same ID and optionally simulates denial, interruption, or a race.
  @override
  Future<void> schedule(
    int id,
    DateTime instant,
    ReminderPrecision precision,
    String fingerprint,
  ) async {
    operations.add((id, precision, instant));
    if (rejectSchedule) {
      rejectSchedule = false;
      throw StateError('Replacement rejected before installation.');
    }
    if (loseExact && precision == ReminderPrecision.exact) {
      loseExact = false;
      current = ReminderCapability.approximate;
      throw const ExactReminderUnavailable();
    }
    if (entered case final gate?) {
      entered = null;
      gate.complete();
      await release!.future;
    }
    requests[id] = fingerprint;
    staleCache.remove(id);
    if (loseAcknowledgement) {
      loseAcknowledgement = false;
      throw StateError('Interrupted after installing the request.');
    }
  }

  /// Cancels by ID or simulates a platform failure that requires another pass.
  @override
  Future<void> cancel(int id) async {
    cancellations.add(id);
    if (failCancel) {
      failCancel = false;
      throw StateError('Cancellation interrupted.');
    }
    final old = requests.remove(id);
    if (loseCancellationAcknowledgement && old != null) {
      loseCancellationAcknowledgement = false;
      staleCache[id] = old;
      throw StateError(
        'The alarm was canceled but the cache acknowledgement was interrupted.',
      );
    }
    staleCache.remove(id);
  }
}

/// Exercises the production repositories on isolated storage and a fake OS.
void main() {
  const calendar = ScheduleCalendar.gregorian;
  const zoneData = IanaScheduleTimezones();
  const resolver = ScheduleTemporalResolver(
    timezones: zoneData,
    deviceTimezoneId: null,
  );
  final task = WorkTarget.task('task');
  final child = WorkTarget.subtask('child');
  final start = ReminderDefinition(ReminderTrigger.atStart);
  late ZamaanDatabase database;
  late SqlStore sql;
  late DriftLocalIdentity identity;
  late DriftScheduleRepository schedules;
  late DriftReminderRepository reminders;
  late ReminderCubit cubit;
  late _Gateway gateway;
  late DateTime clock;
  late _Zone zone;

  /// Creates an isolated profile, task, subtask and application graph per case.
  setUp(() async {
    clock = DateTime.utc(2030, 1, 2, 8);
    database = ZamaanDatabase(NativeDatabase.memory());
    sql = SqlStore(database);
    identity = DriftLocalIdentity(sql);
    _right(
      await identity.createLocalUser(
        UserEntity.createLocal(displayName: 'Local'),
      ),
    );
    await database.customStatement(
      '''INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms)
      VALUES ('task',?,'Private name',0,1,'medium','pending',0)''',
      [identity.userId],
    );
    await database.customStatement(
      '''INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms)
      VALUES ('child',?,'task','Private child','medium','pending',0)''',
      [identity.userId],
    );
    zone = _Zone();
    final access = WorkRecordAccess(sql, identity, clock: () => clock);
    schedules = DriftScheduleRepository(access, deviceZone: zone);
    reminders = DriftReminderRepository(access, schedules, resolver);
    gateway = _Gateway();
    cubit = ReminderCubit(reminders, gateway, identity, () => clock);
  });

  /// Drains the workflow before closing the profile and SQLite connection.
  tearDown(() async {
    await cubit.close();
    await identity.dispose();
    await database.close();
  });

  /// Builds immutable schedule intent for the selected January fixture.
  RecurrenceRule rule(
    ScheduleTime time, {
    int day = 2,
    bool repeating = false,
  }) => repeating
      ? RecurrenceRule(
          calendar: calendar,
          anchor: CivilDate(2030, 1, day),
          time: time,
          frequency: RecurrenceFrequency.daily,
          interval: 1,
          invalidDatePolicy: InvalidDatePolicy.skip,
        )
      : RecurrenceRule.once(
          calendar: calendar,
          anchor: CivilDate(2030, 1, day),
          time: time,
        );

  /// Creates an explicitly owned schedule and returns its current revision.
  Future<ScheduleDefinition> create(
    String id,
    ScheduleTime time, {
    WorkTarget? target,
    int day = 2,
    bool repeating = false,
  }) async => _right(
    await schedules.create(
      id: id,
      target: target ?? task,
      rule: rule(time, day: day, repeating: repeating),
    ),
  );

  /// Saves defaults through the production optimistic edit contract.
  Future<void> defaults(
    ScheduleDefinition schedule,
    List<ReminderDefinition> definitions,
  ) async => _right(
    await reminders.replaceDefaults(schedule, definitions, expected: const []),
  );

  /// Reads one authoritative plan over the same bounded interval as the Cubit.
  Future<ReminderPlan> plan() => reminders.plan(
    identity.userId,
    clock,
    clock.add(ReminderCubit.horizon),
    materialize: true,
  );

  test('explicit civil reminders follow DST gap and overlap rules', () {
    // The local minute is resolved on the effective civil day, with neither
    // process timezone nor synthetic midnight consulted.
    final gap = ReminderDefinition(
      ReminderTrigger.civilTime,
      minutes: 150,
      zone: 'America/New_York',
    );
    final overlap = ReminderDefinition(
      ReminderTrigger.civilTime,
      minutes: 90,
      zone: 'America/New_York',
    );
    expect(
      gap.instant(
        SchedulePlacement.date(CivilDate(2030, 3, 10).dayNumber(calendar)),
        resolver,
      ),
      DateTime.utc(2030, 3, 10, 7, 30),
    );
    expect(
      overlap.instant(
        SchedulePlacement.date(CivilDate(2030, 11, 3).dayNumber(calendar)),
        resolver,
      ),
      DateTime.utc(2030, 11, 3, 5, 30),
    );
    expect(
      () => ReminderDefinition(ReminderTrigger.civilTime, minutes: 0),
      throwsArgumentError,
    );
    expect(
      () => ReminderDefinition(ReminderTrigger.beforeStart),
      throwsArgumentError,
    );
    expect(
      () => ReminderDefinition(
        ReminderTrigger.beforeStart,
        minutes: ReminderDefinition.maximumOffsetMinutes + 1,
      ),
      throwsArgumentError,
    );
  });

  test('elapsed range offsets admit only remaining triggers', () async {
    // The range started an hour ago; an elapsed before-end and end are future.
    final schedule = await create(
      'range',
      ScheduleTime.range(
        minuteOfDay: 420,
        endMinute: 600,
        endsNextDay: false,
        zoneMode: ScheduleZoneMode.fixed,
        timezoneId: 'UTC',
      ),
    );
    await defaults(schedule, [
      start,
      ReminderDefinition(ReminderTrigger.atEnd),
      ReminderDefinition(ReminderTrigger.beforeEnd, minutes: 90),
    ]);
    final result = await plan();
    expect(result.failures, 0);
    expect(result.desired.map((request) => request.instant), [
      DateTime.utc(2030, 1, 2, 8, 30),
      DateTime.utc(2030, 1, 2, 10),
    ]);
  });

  test(
    'defaults reject duplicates, incompatible edits and forged ownership',
    () async {
      final schedule = await create(
        'owned',
        ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
      );
      final sub = await create(
        'sub',
        ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
        target: child,
      );
      expect(
        (await reminders.replaceDefaults(schedule, [
          start,
          start,
        ], expected: [])).isLeft(),
        isTrue,
      );
      await defaults(schedule, [start]);
      expect(_right(await reminders.defaults(sub)), isEmpty);
      expect(
        (await reminders.replaceDefaults(schedule, [], expected: [])).isLeft(),
        isTrue,
      );
      final forged = ScheduleDefinition(
        id: schedule.id,
        ownerId: schedule.ownerId,
        target: child,
        revision: schedule.revision,
        rule: schedule.rule,
      );
      expect((await reminders.defaults(forged)).isLeft(), isTrue);
      expect(
        (await schedules.revise(
          schedule,
          rule(const ScheduleTime.date()),
        )).isLeft(),
        isTrue,
      );
      expect(_right(await reminders.defaults(schedule)), [start]);
    },
  );

  test(
    'override survives move, skip and restoration using the exact identity',
    () async {
      final schedule = await create(
        'move',
        ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
      );
      await defaults(schedule, [start]);
      final first = (await plan()).desired.single;
      final observed = _right(
        await schedules.occurrenceForEdit(schedule, first.key.occurrence),
      );
      final inherit = ReminderOverride(ReminderOverrideMode.inherit);
      final replacement = ReminderOverride(ReminderOverrideMode.replace, [
        ReminderDefinition(ReminderTrigger.beforeStart, minutes: 10),
      ]);
      _right(
        await reminders.replaceOverride(
          observed,
          replacement,
          expected: inherit,
        ),
      );
      final moved = _right(
        await schedules.editOccurrence(
          observed,
          OccurrenceEditAction.move,
          destination: ScheduleDestination(
            calendar: calendar,
            date: CivilDate(2030, 1, 2),
            time: ScheduleTime.point(
              600,
              ScheduleZoneMode.fixed,
              timezoneId: 'UTC',
            ),
          ),
        ),
      );
      final next = (await plan()).desired.single;
      expect(next.key.occurrence, first.key.occurrence);
      expect(next.instant, DateTime.utc(2030, 1, 2, 9, 50));
      expect(await reminders.isCurrent(first), isFalse);
      final skipped = _right(
        await schedules.editOccurrence(moved, OccurrenceEditAction.skip),
      );
      expect((await plan()).desired, isEmpty);
      final restored = _right(
        await schedules.editOccurrence(skipped, OccurrenceEditAction.restore),
      );
      expect(
        _right(await reminders.overrideFor(restored)).definitions,
        replacement.definitions,
      );
      expect(
        (await plan()).desired.single.instant,
        DateTime.utc(2030, 1, 2, 8, 50),
      );
      _right(
        await reminders.replaceOverride(
          restored,
          ReminderOverride(ReminderOverrideMode.disabled),
          expected: replacement,
        ),
      );
      expect((await plan()).desired, isEmpty);
    },
  );

  test(
    'series split retains matching overrides and blocks ambiguous ones',
    () async {
      final point = ScheduleTime.point(
        540,
        ScheduleZoneMode.fixed,
        timezoneId: 'UTC',
      );
      final schedule = await create('series', point, repeating: true);
      await defaults(schedule, [start]);
      final id = (await plan()).desired.single.key.occurrence;
      final before = _right(await schedules.occurrenceForEdit(schedule, id));
      _right(
        await reminders.replaceOverride(
          before,
          ReminderOverride(ReminderOverrideMode.disabled),
          expected: ReminderOverride(ReminderOverrideMode.inherit),
        ),
      );
      final incompatible = await schedules.previewSplit(
        schedule,
        id,
        rule(
          ScheduleTime.point(570, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
          repeating: true,
        ),
      );
      expect(incompatible.isLeft(), isTrue);
      final preview = _right(
        await schedules.previewSplit(
          schedule,
          id,
          rule(point, repeating: true),
        ),
      );
      final updated = _right(await schedules.editFuture(preview));
      final after = _right(await schedules.occurrenceForEdit(updated, id));
      expect(_right(await reminders.defaults(updated)), [start]);
      expect(
        _right(await reminders.overrideFor(after)).mode,
        ReminderOverrideMode.disabled,
      );
    },
  );

  test('follow-device refresh moves future requests while fixed zones remain stable', () async {
    final following = await create(
      'follow',
      ScheduleTime.point(540, ScheduleZoneMode.device),
    );
    final fixed = await create(
      'fixed',
      ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
    );
    await defaults(following, [start]);
    await defaults(fixed, [start]);
    final before = (await plan()).desired;
    zone.name = 'America/New_York';
    final after = (await plan()).desired;
    expect(
      before.map((request) => request.key).toSet(),
      after.map((request) => request.key).toSet(),
    );
    expect(after.map((request) => request.instant), [
      DateTime.utc(2030, 1, 2, 9),
      DateTime.utc(2030, 1, 2, 14),
    ]);
  });

  test('planned date-only occurrence uses configured civil time with no inherited timezone', () async {
    final schedule = await create('civil', const ScheduleTime.date());
    await defaults(schedule, [
      ReminderDefinition(
        ReminderTrigger.civilTime,
        minutes: 540,
        zone: 'America/New_York',
      ),
    ]);
    zone.name = 'Asia/Tehran';
    expect((await plan()).desired.single.instant, DateTime.utc(2030, 1, 2, 14));
  });

  test('idempotence, exact fallback and interrupted acknowledgement reuse one native ID', () async {
    final schedule = await create(
      'retry',
      ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
    );
    await defaults(schedule, [start]);
    gateway.loseExact = true;
    gateway.loseAcknowledgement = true;
    await cubit.refresh();
    expect(cubit.state.state, ReminderDeliveryState.failed);
    expect(gateway.operations.map((entry) => entry.$2), [
      ReminderPrecision.exact,
      ReminderPrecision.approximate,
    ]);
    expect((await reminders.deviceRecords()).single.acknowledged, isFalse);
    final deviceId = gateway.requests.keys.single;
    await cubit.replenish();
    expect(cubit.state.state, ReminderDeliveryState.approximateRequested);
    expect((await reminders.deviceRecords()).single.acknowledged, isTrue);
    await cubit.replenish();
    expect(gateway.operations.length, 3);
    expect(gateway.operations.map((entry) => entry.$1).toSet(), {deviceId});
    expect(gateway.prompts, 0);
    await cubit.requestPermission(exact: true);
    expect(cubit.state.state, ReminderDeliveryState.exactRequested);
    expect(gateway.requests.keys.single, deviceId);
  });

  test(
    'permission denial and unavailable platforms preserve committed intent',
    () async {
      final schedule = await create(
        'permission',
        ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
      );
      await defaults(schedule, [start]);
      gateway.current = ReminderCapability.unsupported;
      await cubit.refresh();
      expect(cubit.state.state, ReminderDeliveryState.unsupported);
      expect((await plan()).desired, hasLength(1));
      gateway.current = ReminderCapability.permissionBlocked;
      await cubit.refresh();
      expect(cubit.state.state, ReminderDeliveryState.permissionBlocked);
      expect(gateway.operations, isEmpty);
      expect(gateway.prompts, 0);
      await cubit.requestPermission();
      expect(cubit.state.state, ReminderDeliveryState.approximateRequested);
      expect(_right(await reminders.defaults(schedule)), [start]);
    },
  );

  test(
    'profile revocation during installation compensates the request',
    () async {
      final schedule = await create(
        'race',
        ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
      );
      await defaults(schedule, [start]);
      final old = identity.currentUser!;
      final entered = Completer<void>();
      gateway.entered = entered;
      gateway.release = Completer<void>();
      cubit.start();
      await entered.future;
      await identity.setCurrentUser(null);
      await identity.setCurrentUser(
        UserEntity.createLocal(displayName: 'Another'),
      );
      gateway.release!.complete();
      await cubit.refresh();
      expect(gateway.requests, isEmpty);
      expect(gateway.cancellations, contains(gateway.operations.first.$1));
      expect(await reminders.deviceRecords(), isEmpty);
      await identity.setCurrentUser(null);
      await identity.setCurrentUser(old);
      await cubit.refresh();
      expect(gateway.requests.keys.single, gateway.operations.first.$1);
      expect(_right(await reminders.defaults(schedule)), [start]);
    },
  );

  test('completion cancels with recoverable failure; reopening restores future eligibility', () async {
    final schedule = await create(
      'done',
      ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
    );
    await defaults(schedule, [start]);
    await cubit.refresh();
    final deviceId = gateway.requests.keys.single;
    final item = (await plan()).desired.single;
    _right(await schedules.completeOccurrence(item.key.occurrence));
    gateway.failCancel = true;
    await cubit.replenish();
    expect(cubit.state.state, ReminderDeliveryState.failed);
    expect(gateway.requests.keys.single, deviceId);
    await cubit.replenish();
    expect(gateway.requests, isEmpty);
    // Inject an authoritative reopening at the occurrence persistence boundary;
    // the reminder engine itself never changes lifecycle state.
    await sql.write(
      "UPDATE scheduled_occurrences SET status='planned' WHERE id=?",
      [item.key.occurrence],
      {'scheduled_occurrences'},
    );
    await cubit.replenish();
    expect(gateway.requests.keys.single, deviceId);
    await sql.write(
      "UPDATE scheduled_occurrences SET status='cancelled' WHERE id=?",
      [item.key.occurrence],
      {'scheduled_occurrences'},
    );
    await cubit.replenish();
    expect(gateway.requests, isEmpty);
    await sql.write(
      "UPDATE scheduled_occurrences SET status='planned' WHERE id=?",
      [item.key.occurrence],
      {'scheduled_occurrences'},
    );
    final later = rule(
      ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
      day: 4,
    );
    _right(await schedules.editAll(schedule, later));
    await cubit.replenish();
    expect(gateway.requests, isEmpty);
    expect(
      (await sql.select(
        'SELECT retired FROM scheduled_occurrences WHERE id=?',
        [item.key.occurrence],
      ).getSingle()).read<int>('retired'),
      1,
    );
  });

  test(
    'past requests are never resubmitted and pending OS delays may finish',
    () async {
      final schedule = await create(
        'delay',
        ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
      );
      await defaults(schedule, [start]);
      gateway.current = ReminderCapability.approximate;
      await cubit.refresh();
      final id = gateway.requests.keys.single;
      clock = DateTime.utc(2030, 1, 2, 9);
      await cubit.refresh();
      expect(gateway.operations, hasLength(1));
      expect(gateway.requests.keys.single, id);
      gateway.requests.clear();
      await cubit.replenish();
      expect(gateway.cancellations, isEmpty);
      expect(await reminders.deviceRecords(), isEmpty);
    },
  );

  test('a dense schedule prioritizes earliest triggers and removes orphan requests', () async {
    final repeating = RecurrenceRule(
      calendar: calendar,
      anchor: CivilDate(2030, 1, 2),
      time: ScheduleTime.point(480, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
      frequency: RecurrenceFrequency.interval,
      interval: 1,
      intervalUnit: RecurrenceStepUnit.minutes,
      occurrenceLimit: 80,
      invalidDatePolicy: InvalidDatePolicy.skip,
    );
    final schedule = _right(
      await schedules.create(id: 'dense', target: task, rule: repeating),
    );
    await defaults(schedule, [start]);
    gateway.requests[999] = 'orphan';
    await cubit.refresh();
    expect(gateway.cancellations, contains(999));
    expect(gateway.requests, hasLength(ReminderCubit.capacity));
    expect(gateway.operations.first.$3, DateTime.utc(2030, 1, 2, 8, 1));
    expect(gateway.operations.last.$3, DateTime.utc(2030, 1, 2, 9, 4));
    expect(cubit.state.outside, greaterThan(0));
  });

  test('an in-flight placement change is compensated before installing the new instant', () async {
    final schedule = await create(
      'stale-placement',
      ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
    );
    await defaults(schedule, [start]);
    final id = (await plan()).desired.single.key.occurrence;
    final sample = _right(await schedules.occurrenceForEdit(schedule, id));
    final entered = Completer<void>();
    gateway.entered = entered;
    gateway.release = Completer<void>();
    cubit.start();
    await entered.future;
    _right(
      await schedules.editOccurrence(
        sample,
        OccurrenceEditAction.move,
        destination: ScheduleDestination(
          calendar: calendar,
          date: CivilDate(2030, 1, 2),
          time: ScheduleTime.point(
            600,
            ScheduleZoneMode.fixed,
            timezoneId: 'UTC',
          ),
        ),
      ),
    );
    gateway.release!.complete();
    await cubit.replenish();
    expect(gateway.requests, hasLength(1));
    expect(gateway.cancellations, contains(gateway.operations.first.$1));
    expect(gateway.operations.last.$1, gateway.operations.first.$1);
    expect(gateway.operations.last.$3, DateTime.utc(2030, 1, 2, 10));
  });

  test(
    'committed intent and occurrence events reconcile automatically',
    () async {
      final schedule = await create(
        'reactive',
        ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
      );
      cubit.start();
      await cubit.refresh();
      final installed = cubit.stream.firstWhere((report) => report.exact == 1);
      await defaults(schedule, [start]);
      await installed;
      final planned = (await plan()).desired.single;
      final removed = cubit.stream.firstWhere(
        (report) => report.state == ReminderDeliveryState.outsideWindow,
      );
      _right(await schedules.completeOccurrence(planned.key.occurrence));
      await removed;
      expect(gateway.requests, isEmpty);
    },
  );

  test('a failed replacement cannot leave obsolete timing installed', () async {
    final schedule = await create(
      'replace',
      ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
    );
    await defaults(schedule, [start]);
    await cubit.refresh();
    final deviceId = gateway.requests.keys.single;
    final request = (await plan()).desired.single;
    final observed = _right(
      await schedules.occurrenceForEdit(schedule, request.key.occurrence),
    );
    _right(
      await schedules.editOccurrence(
        observed,
        OccurrenceEditAction.move,
        destination: ScheduleDestination(
          calendar: calendar,
          date: CivilDate(2030, 1, 2),
          time: ScheduleTime.point(
            600,
            ScheduleZoneMode.fixed,
            timezoneId: 'UTC',
          ),
        ),
      ),
    );
    gateway.rejectSchedule = true;
    await cubit.replenish();
    expect(cubit.state.state, ReminderDeliveryState.failed);
    expect(gateway.requests, isEmpty);
    expect(gateway.cancellations, contains(deviceId));
    expect((await reminders.deviceRecords()).single.acknowledged, isFalse);
    await cubit.replenish();
    expect(gateway.requests.keys.single, deviceId);
    expect(gateway.operations.last.$3, DateTime.utc(2030, 1, 2, 10));
  });

  test('a stale pending cache cannot suppress reinstall after interrupted cancellation', () async {
    final schedule = await create(
      'cancel-race',
      ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
    );
    await defaults(schedule, [start]);
    await cubit.refresh();
    final id = gateway.requests.keys.single;
    gateway.loseCancellationAcknowledgement = true;
    gateway.current = ReminderCapability.permissionBlocked;
    await cubit.replenish();
    expect(gateway.requests, isEmpty);
    expect(gateway.staleCache.keys.single, id);
    expect((await reminders.deviceRecords()).single.acknowledged, isFalse);
    gateway.current = ReminderCapability.exact;
    await cubit.replenish();
    expect(gateway.requests.keys.single, id);
    expect(gateway.staleCache, isEmpty);
  });

  test(
    'a placement-only pass cannot revive a failed timezone refresh',
    () async {
      final schedule = await create(
        'follow',
        ScheduleTime.point(540, ScheduleZoneMode.device),
      );
      await defaults(schedule, [start]);
      final initial = (await plan()).desired.single;
      zone.name = 'Missing/Zone';
      expect((await plan()).failures, 1);
      final placementOnly = await reminders.plan(
        identity.userId,
        clock,
        clock.add(ReminderCubit.horizon),
        materialize: false,
      );
      expect(placementOnly.desired, isEmpty);
      expect(placementOnly.failures, 1);
      zone.name = 'America/New_York';
      final refreshed = (await plan()).desired.single;
      expect(refreshed.key, initial.key);
      expect(refreshed.instant, DateTime.utc(2030, 1, 2, 14));
    },
  );

  test(
    'a failed precision upgrade preserves an eligible approximate alarm',
    () async {
      final schedule = await create(
        'precision-upgrade',
        ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
      );
      await defaults(schedule, [start]);
      gateway.current = ReminderCapability.approximate;
      await cubit.refresh();
      final original = gateway.requests.entries.single;
      gateway.current = ReminderCapability.exact;
      gateway.rejectSchedule = true;
      await cubit.replenish();
      expect(cubit.state.state, ReminderDeliveryState.failed);
      expect(gateway.requests, {original.key: original.value});
      expect(gateway.cancellations, isEmpty);
      await cubit.replenish();
      expect(gateway.requests.keys.single, original.key);
      expect(cubit.state.state, ReminderDeliveryState.exactRequested);
    },
  );

  test('global work overflow preserves eligible effects and still cancels obsolete ones', () async {
    final schedule = await create(
      'overflow',
      ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
    );
    await defaults(schedule, [start]);
    await cubit.refresh();
    final id = gateway.requests.keys.single;
    final planned = (await plan()).desired.single;
    final expanded = [
      start,
      for (var minute = 1; minute <= 128; minute++)
        ReminderDefinition(ReminderTrigger.beforeStart, minutes: minute),
    ];
    _right(
      await reminders.replaceDefaults(schedule, expanded, expected: [start]),
    );
    await cubit.replenish();
    expect(cubit.state.state, ReminderDeliveryState.failed);
    expect(gateway.requests.keys.single, id);
    expect(gateway.operations, hasLength(1));
    _right(await schedules.completeOccurrence(planned.key.occurrence));
    await cubit.replenish();
    expect(gateway.requests, isEmpty);
  });

  test(
    'a long elapsed offset can enter the horizon before the occurrence itself',
    () async {
      final schedule = await create(
        'long-offset',
        ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
        day: 4,
      );
      await defaults(schedule, [
        start,
        ReminderDefinition(ReminderTrigger.beforeStart, minutes: 2880),
      ]);
      final early = (await plan()).desired.single;
      expect(early.instant, DateTime.utc(2030, 1, 2, 9));
      clock = DateTime.utc(2030, 1, 3, 10);
      final next = (await plan()).desired.single;
      expect(next.key.occurrence, early.key.occurrence);
      expect(next.instant, DateTime.utc(2030, 1, 4, 9));
    },
  );

  test('Jalali civil reminder resolves the committed moved day with the shared DST rule', () async {
    clock = DateTime.utc(2030, 3, 10, 1);
    const jalali = ScheduleCalendar.jalali;
    final first = CivilDate(2030, 3, 10).dayNumber(calendar);
    final schedule = _right(
      await schedules.create(
        id: 'jalali',
        target: child,
        rule: RecurrenceRule.once(
          calendar: jalali,
          anchor: jalali.dateFromDayNumber(first),
          time: const ScheduleTime.date(),
        ),
      ),
    );
    await defaults(schedule, [
      ReminderDefinition(
        ReminderTrigger.civilTime,
        minutes: 150,
        zone: 'America/New_York',
      ),
    ]);
    final before = (await plan()).desired.single;
    expect(before.instant, DateTime.utc(2030, 3, 10, 7, 30));
    final observed = _right(
      await schedules.occurrenceForEdit(schedule, before.key.occurrence),
    );
    _right(
      await schedules.editOccurrence(
        observed,
        OccurrenceEditAction.move,
        civilToday: first,
        destination: ScheduleDestination(
          calendar: jalali,
          date: jalali.dateFromDayNumber(first + 1),
          time: const ScheduleTime.date(),
        ),
      ),
    );
    clock = DateTime.utc(2030, 3, 11, 1);
    final after = (await plan()).desired.single;
    expect(after.key, before.key);
    expect(after.instant, DateTime.utc(2030, 3, 11, 6, 30));
  });

  test(
    'a supplied draft cannot enable reminders for a migrated opaque schedule',
    () async {
      final owner = identity.userId;
      await sql.write(
        "INSERT INTO schedules VALUES ('legacy',?,'task',NULL,1)",
        [owner],
        {'schedules'},
      );
      await sql.write(
        '''INSERT INTO schedule_revisions(schedule_id,owner_id,revision,calendar_code,anchor_date,
      shape,minute_of_day,weekdays_mask,timezone_mode,created_at_ms)
      VALUES ('legacy',?,1,'gregorian','2030-01-02','legacy',540,0,'device',0)''',
        [owner],
        {'schedule_revisions'},
      );
      final claimed = ScheduleDefinition(
        id: 'legacy',
        ownerId: owner,
        target: task,
        revision: 1,
        rule: rule(ScheduleTime.point(540, ScheduleZoneMode.device)),
      );
      expect(
        (await reminders.replaceDefaults(claimed, [
          start,
        ], expected: [])).isLeft(),
        isTrue,
      );
      expect(_right(await reminders.defaults(claimed)), isEmpty);
    },
  );

  test('linked timer and historical goal binding neither suppress nor change an eligible request', () async {
    final schedule = await create(
      'history',
      ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: 'UTC'),
    );
    await defaults(schedule, [start]);
    final id = (await plan()).desired.single.key.occurrence;
    final owner = identity.userId;
    await database.customStatement(
      "INSERT INTO time_sessions(id,owner_id,task_id,occurrence_id,state,source,created_at_ms) VALUES ('timer',?,'task',?,'running','timer',0)",
      [owner, id],
    );
    await database.customStatement(
      "INSERT INTO task_goals VALUES ('goal',?,'task',NULL,'duration','occurrence',1)",
      [owner],
    );
    await database.customStatement(
      "INSERT INTO goal_revisions VALUES ('goal',?,1,1,NULL,0)",
      [owner],
    );
    await database.customStatement(
      "INSERT INTO occurrence_goal_bindings VALUES (?,'goal',?,1,0,'firstActivity')",
      [owner, id],
    );
    await cubit.refresh();
    expect(gateway.requests, hasLength(1));
    expect(
      (await sql
              .select("SELECT state FROM time_sessions WHERE id='timer'")
              .getSingle())
          .data,
      {'state': 'running'},
    );
    expect(
      (await sql
              .select(
                "SELECT occurrence_id,goal_revision FROM occurrence_goal_bindings WHERE goal_id='goal'",
              )
              .getSingle())
          .data,
      {'occurrence_id': id, 'goal_revision': 1},
    );
  });
}
