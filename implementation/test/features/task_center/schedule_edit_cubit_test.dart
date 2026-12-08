import 'dart:async';

import 'package:dartz/dartz.dart' show Left, Right;
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/error/exceptions/local_exception.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_edit.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule_repository.dart';
import 'package:zamaan/features/task_center/domain/usecases/schedule/schedule_edits.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/schedule_edit_cubit.dart';

/// Builds deterministic snapshots with one stable original slot. Source revision
/// remains one even when the current definition advances to a later revision.
OccurrenceEditState _snapshot({
  int revision = 1,
  int version = 0,
  String owner = 'owner',
  ScheduleException? exception,
  bool protected = false,
}) {
  const calendar = ScheduleCalendar.gregorian;
  final date = CivilDate(2030, 1, 2);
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
  return OccurrenceEditState(
    schedule: schedule,
    occurrence: ScheduleOccurrence(
      id: 'slot',
      scheduleId: schedule.id,
      scheduleRevision: 1,
      original: slot,
      placement: SchedulePlacement.date(date.dayNumber(calendar)),
      protected: protected,
    ),
    version: version,
    exception: exception,
  );
}

/// A new nominal destination with no inferred timezone or occurrence identity.
ScheduleDestination _destination() => ScheduleDestination(
  calendar: ScheduleCalendar.gregorian,
  date: CivilDate(2030, 1, 5),
  time: const ScheduleTime.date(),
);

/// Records the exact command passed through the real application service.
typedef _Command = ({
  OccurrenceEditState observed,
  OccurrenceEditAction action,
  ScheduleDestination? destination,
  int? civilToday,
});

/// Repository test double with explicit responses and controllable async reads
/// and writes. Unimplemented operations fail rather than simulate persistence.
final class _Repository implements ScheduleRepository {
  /// Initializes the successful observation and current-definition response.
  _Repository(this.snapshot) : definitions = [snapshot.schedule];

  /// Default observation or subsequently scripted repository snapshot.
  OccurrenceEditState snapshot;

  /// Current owner-scoped definitions returned to explicit reloads.
  List<ScheduleDefinition> definitions;

  /// Optional one-shot or persistent observation behavior for race scenarios.
  EResultFuture<OccurrenceEditState> Function(
    ScheduleDefinition schedule,
    String id,
  )?
  read;

  /// Optional definition-list response, including typed or thrown failures.
  EResultFuture<List<ScheduleDefinition>> Function(WorkTarget target)? list;

  /// Optional command result. Tests never claim this fake persists any data.
  EResultFuture<OccurrenceEditState> Function(_Command command)? write;

  /// Exact observed revisions and occurrence IDs, in call order.
  final observations = <(ScheduleDefinition, String)>[];

  /// Exact target reads for explicit reloads.
  final targets = <WorkTarget>[];

  /// All attempted mutations, including a rejected repository command.
  final commands = <_Command>[];

  /// Records each observation and returns its scripted response.
  @override
  EResultFuture<OccurrenceEditState> occurrenceForEdit(
    ScheduleDefinition schedule,
    String occurrenceId,
  ) async {
    observations.add((schedule, occurrenceId));
    if (read case final handler?) return handler(schedule, occurrenceId);
    return Right(snapshot);
  }

  /// Records current-definition reads without automatically rebasing tokens.
  @override
  EResultFuture<List<ScheduleDefinition>> forTarget(WorkTarget target) async {
    targets.add(target);
    if (list case final handler?) return handler(target);
    return Right(definitions);
  }

  /// Records every actual mutation so tests can detect duplicate submission.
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
    throw StateError('The test must explicitly provide a command result.');
  }

  /// No unrelated repository workflow is allowed in these isolated tests.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Exercises presentation orchestration against the real ScheduleEdits facade
/// and a deterministic repository double, with no live database or platform IO.
void main() {
  late _Repository repository;
  late ScheduleEditCubit cubit;
  late DateTime clock;

  setUp(() {
    repository = _Repository(_snapshot());
    clock = DateTime.utc(2029, 12, 31, 23, 59);
    cubit = ScheduleEditCubit(
      edits: ScheduleEdits(repository),
      schedule: repository.snapshot.schedule,
      occurrenceId: 'slot',
      clock: () => clock,
    );
  });

  tearDown(() async {
    if (!cubit.isClosed) await cubit.close();
  });

  test('load observes the exact captured revision without writing or rebasing', () async {
    // Hold the initial observation to verify the route cannot propose an edit.
    final held = Completer<EResult<OccurrenceEditState>>();
    repository.read = (_, _) => held.future;
    final loading = cubit.load();
    expect(cubit.state.phase, ScheduleEditPhase.loading);
    expect(cubit.prepare(OccurrenceEditAction.skip), isNull);
    await cubit.load();
    expect(repository.observations, [(repository.snapshot.schedule, 'slot')]);
    expect(repository.targets, isEmpty);
    held.complete(Right(repository.snapshot));
    await loading;
    expect(cubit.state.phase, ScheduleEditPhase.ready);
    expect(cubit.state.observed, same(repository.snapshot));
    expect(repository.commands, isEmpty);
  });

  test(
    'move requires explicit confirmation and forwards unchanged tokens once',
    () async {
      await cubit.load();
      final original = repository.snapshot;
      final destination = _destination();
      final proposal = cubit.prepare(
        OccurrenceEditAction.move,
        destination: destination,
      )!;
      expect(cubit.state.phase, ScheduleEditPhase.confirming);
      expect(repository.commands, isEmpty);
      final result = Completer<EResult<OccurrenceEditState>>();
      repository.write = (_) => result.future;
      final saving = cubit.confirm(proposal);
      expect(cubit.state.phase, ScheduleEditPhase.submitting);
      await cubit.confirm(proposal);
      await cubit.reload();
      expect(cubit.prepare(OccurrenceEditAction.skip), isNull);
      cubit.cancel(proposal);
      expect(repository.commands, hasLength(1));
      final command = repository.commands.single;
      expect(command.observed, same(original));
      expect(command.action, OccurrenceEditAction.move);
      expect(command.destination, same(destination));
      expect(
        command.civilToday,
        CivilDate(2029, 12, 31).dayNumber(ScheduleCalendar.gregorian),
      );
      final saved = _snapshot(
        version: 1,
        exception: ScheduleException(
          nominalKey: original.occurrence.nominalKey,
          version: 1,
          destination: destination,
        ),
      );
      result.complete(Right(saved));
      await saving;
      expect(cubit.state.phase, ScheduleEditPhase.committed);
      expect(cubit.state.observed, same(saved));
      await cubit.confirm(proposal);
      await cubit.reload();
      expect(repository.commands, hasLength(1));
      expect(repository.targets, isEmpty);
    },
  );

  test('replaced and canceled confirmation objects cannot submit or cancel a newer action', () async {
    await cubit.load();
    final first = cubit.prepare(OccurrenceEditAction.skip)!;
    final second = cubit.prepare(OccurrenceEditAction.skip)!;
    expect(identical(first, second), isFalse);
    cubit.cancel(first);
    await cubit.confirm(first);
    expect(cubit.state.proposal, same(second));
    cubit.cancel(second);
    await cubit.confirm(second);
    expect(cubit.state.phase, ScheduleEditPhase.ready);
    expect(repository.commands, isEmpty);
  });

  test(
    'proposal rejects malformed action input without a repository write',
    () async {
      await cubit.load();
      expect(
        () => cubit.prepare(OccurrenceEditAction.move),
        throwsArgumentError,
      );
      expect(
        () => cubit.prepare(
          OccurrenceEditAction.skip,
          destination: _destination(),
        ),
        throwsArgumentError,
      );
      expect(
        () => cubit.prepare(OccurrenceEditAction.restore),
        throwsArgumentError,
      );
      expect(cubit.state.phase, ScheduleEditPhase.ready);
      expect(repository.commands, isEmpty);
    },
  );

  test('skip sends no destination and does not change the observed execution state locally', () async {
    await cubit.load();
    final proposal = cubit.prepare(OccurrenceEditAction.skip)!;
    final saved = _snapshot(
      version: 1,
      exception: ScheduleException(
        nominalKey: repository.snapshot.occurrence.nominalKey,
        version: 1,
      ),
    );
    repository.write = (_) async => Right(saved);
    await cubit.confirm(proposal);
    expect(repository.commands.single.action, OccurrenceEditAction.skip);
    expect(repository.commands.single.destination, isNull);
    expect(cubit.state.phase, ScheduleEditPhase.committed);
    expect(cubit.state.observed, same(saved));
    expect(saved.occurrence.state, ScheduledOccurrenceState.planned);
  });

  test('restore forwards an active exception token and accepts the durable restore version', () async {
    repository.snapshot = _snapshot(
      version: 3,
      exception: ScheduleException(
        nominalKey: repository.snapshot.occurrence.nominalKey,
        version: 3,
      ),
    );
    await cubit.load();
    final proposal = cubit.prepare(OccurrenceEditAction.restore)!;
    final restored = _snapshot(version: 4);
    repository.write = (_) async => Right(restored);
    await cubit.confirm(proposal);
    expect(repository.commands.single.action, OccurrenceEditAction.restore);
    expect(repository.commands.single.observed.version, 3);
    expect(repository.commands.single.destination, isNull);
    expect(cubit.state.observed, same(restored));
    expect(cubit.state.observed!.version, 4);
    expect(cubit.state.observed!.exception, isNull);
  });

  test('stale failure preserves the proposal and requires explicit reload and fresh confirmation', () async {
    await cubit.load();
    final destination = _destination();
    final proposal = cubit.prepare(
      OccurrenceEditAction.move,
      destination: destination,
    )!;
    final failure = ScheduleEditFailure(
      ScheduleEditError.stale,
      'Reload before editing.',
      occurrenceId: 'slot',
    );
    repository.write = (_) async => Left(failure);
    await cubit.confirm(proposal);
    expect(cubit.state.phase, ScheduleEditPhase.failed);
    expect(cubit.state.editFailure, same(failure));
    expect(cubit.state.proposal, same(proposal));
    expect(cubit.state.proposal!.destination, same(destination));
    await cubit.confirm(proposal);
    expect(cubit.prepare(OccurrenceEditAction.skip), isNull);
    expect(repository.commands, hasLength(1));
    expect(repository.targets, isEmpty);

    // Explicit recovery reads the current revision, not the original source
    // revision, and invalidates the previous dialog even with the same draft.
    repository.snapshot = _snapshot(revision: 2, version: 4);
    repository.definitions = [repository.snapshot.schedule];
    await cubit.reload();
    expect(cubit.state.phase, ScheduleEditPhase.ready);
    expect(cubit.state.observed!.schedule.revision, 2);
    expect(cubit.state.observed!.occurrence.scheduleRevision, 1);
    expect(cubit.state.observed!.version, 4);
    final fresh = cubit.prepare(
      OccurrenceEditAction.move,
      destination: destination,
    )!;
    await cubit.confirm(proposal);
    expect(repository.commands, hasLength(1));
    repository.write = (_) async => Right(_snapshot(revision: 2, version: 5));
    await cubit.confirm(fresh);
    expect(repository.commands.last.observed.version, 4);
    expect(cubit.state.phase, ScheduleEditPhase.committed);
  });

  test('civil date is captured at proposal time, not silently advanced at confirmation', () async {
    await cubit.load();
    final proposal = cubit.prepare(OccurrenceEditAction.skip)!;
    clock = DateTime.utc(2030, 1, 1);
    final expired = ScheduleEditFailure(
      ScheduleEditError.stale,
      'The civil edit date changed.',
    );
    repository.write = (_) async => Left(expired);
    await cubit.confirm(proposal);
    expect(
      repository.commands.single.civilToday,
      CivilDate(2029, 12, 31).dayNumber(ScheduleCalendar.gregorian),
    );
    expect(cubit.state.editFailure, same(expired));
  });

  for (final reason in ScheduleEditError.values) {
    test(
      'preserves structured $reason rejection and prevents automatic retry',
      () async {
        await cubit.load();
        final proposal = cubit.prepare(OccurrenceEditAction.skip)!;
        final failure = ScheduleEditFailure(
          reason,
          'Safe failure.',
          occurrenceId: 'slot',
        );
        repository.write = (_) async => Left(failure);
        await cubit.confirm(proposal);
        expect(cubit.state.phase, ScheduleEditPhase.failed);
        expect(cubit.state.editFailure, same(failure));
        expect(cubit.state.proposal, same(proposal));
        await cubit.confirm(proposal);
        expect(repository.commands, hasLength(1));
      },
    );
  }

  test(
    'unexpected write error uses a safe message and does not retry',
    () async {
      await cubit.load();
      final proposal = cubit.prepare(OccurrenceEditAction.skip)!;
      repository.write = (_) async => throw StateError('private diagnostic');
      await cubit.confirm(proposal);
      expect(cubit.state.phase, ScheduleEditPhase.failed);
      expect(cubit.state.failure, isA<LocalException>());
      expect(
        cubit.state.failure!.message,
        isNot(contains('private diagnostic')),
      );
      expect(cubit.state.editFailure, isNull);
      expect(cubit.state.proposal, same(proposal));
      await cubit.confirm(proposal);
      expect(repository.commands, hasLength(1));
    },
  );

  test(
    'reload refuses a definition with the same ID belonging to another owner',
    () async {
      await cubit.load();
      final proposal = cubit.prepare(OccurrenceEditAction.skip)!;
      repository.definitions = [_snapshot(owner: 'other').schedule];
      await cubit.reload();
      expect(cubit.state.phase, ScheduleEditPhase.failed);
      expect(cubit.state.editFailure!.reason, ScheduleEditError.notFound);
      expect(cubit.state.observed, isNull);
      expect(cubit.state.proposal, isNull);
      expect(repository.observations, hasLength(1));
      await cubit.confirm(proposal);
      expect(repository.commands, isEmpty);
    },
  );

  test('newer reload wins over a late initial observation or error', () async {
    final held = Completer<EResult<OccurrenceEditState>>();
    repository.read = (_, _) => held.future;
    final loading = cubit.load();
    repository.snapshot = _snapshot(revision: 2);
    repository.definitions = [repository.snapshot.schedule];
    repository.read = null;
    await cubit.reload();
    final ready = cubit.state;
    held.completeError(StateError('late observation failure'));
    await loading;
    expect(cubit.state, same(ready));
    expect(cubit.state.observed!.schedule.revision, 2);
  });

  test(
    'superseded definition read cannot start a second observation',
    () async {
      final held = Completer<EResult<List<ScheduleDefinition>>>();
      repository.list = (_) => held.future;
      final first = cubit.reload();
      repository.list = null;
      await cubit.reload();
      final ready = cubit.state;
      held.complete(Right(repository.definitions));
      await first;
      expect(cubit.state, same(ready));
      expect(repository.observations, hasLength(1));
    },
  );

  test('closing during observation suppresses its late result', () async {
    final held = Completer<EResult<OccurrenceEditState>>();
    repository.read = (_, _) => held.future;
    final loading = cubit.load();
    final last = cubit.state;
    await cubit.close();
    held.complete(Right(repository.snapshot));
    await loading;
    expect(cubit.state, same(last));
    expect(repository.commands, isEmpty);
  });

  test('closing during a mutation ignores acknowledgement without claiming cancellation', () async {
    await cubit.load();
    final proposal = cubit.prepare(OccurrenceEditAction.skip)!;
    final held = Completer<EResult<OccurrenceEditState>>();
    repository.write = (_) => held.future;
    final saving = cubit.confirm(proposal);
    final last = cubit.state;
    await cubit.close();
    held.complete(Right(_snapshot(version: 1)));
    await saving;
    expect(cubit.state, same(last));
    expect(repository.commands, hasLength(1));
  });
}
