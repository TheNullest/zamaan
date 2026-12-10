// Isolated series workflow tests using the real application facade and a scripted repository.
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
import 'package:zamaan/features/task_center/presentation/scheduling/series_edit_cubit.dart';

/// Valid floating recurring intent with a bounded count and stable anchor.
RecurrenceRule _rule({int count = 10, int day = 2}) => RecurrenceRule(
  calendar: ScheduleCalendar.gregorian,
  frequency: RecurrenceFrequency.daily,
  interval: 1,
  anchor: CivilDate(2030, 1, day),
  time: const ScheduleTime.date(),
  invalidDatePolicy: InvalidDatePolicy.skip,
  occurrenceLimit: count,
);

/// Stable owned definition; changing [revision] does not change original IDs.
ScheduleDefinition _definition({int revision = 1, String owner = 'owner'}) =>
    ScheduleDefinition(
      id: 'series',
      ownerId: owner,
      target: WorkTarget.task('task'),
      rule: _rule(),
      revision: revision,
    );

/// Structured original cut with a deliberately older source revision.
OccurrenceEditState _cut(
  ScheduleDefinition schedule, {
  int version = 0,
  String id = 'slot',
}) {
  const calendar = ScheduleCalendar.gregorian;
  final date = CivilDate(2030, 1, 4);
  return OccurrenceEditState(
    schedule: schedule,
    occurrence: ScheduleOccurrence(
      id: id,
      scheduleId: schedule.id,
      scheduleRevision: 1,
      original: OriginalScheduleSlot(
        originRevision: 1,
        calendar: calendar,
        date: date,
      ),
      placement: SchedulePlacement.date(date.dayNumber(calendar)),
    ),
    version: version,
    exception: null,
  );
}

/// Exact suffix input passed into the repository, before adjusted termination.
typedef _SuffixRequest = ({
  ScheduleDefinition schedule,
  String id,
  RecurrenceRule rule,
  bool inheritTermination,
  int? civilToday,
});

/// Exact whole-series input including explicitly supplied historical context.
typedef _WholeRequest = ({
  ScheduleDefinition schedule,
  RecurrenceRule rule,
  int? civilToday,
  String? historicalDeviceZone,
});

/// Controllable in-memory boundary double; no unrelated operation is simulated.
final class _Repository implements ScheduleRepository {
  /// Seeds an owned series and cut for deterministic route observation.
  _Repository(this.schedule) : definitions = [schedule], cut = _cut(schedule);

  /// Opening definition retained for scripted mutation responses.
  final ScheduleDefinition schedule;

  /// Current owner-filtered results, deliberately replaceable for negative tests.
  List<ScheduleDefinition> definitions;

  /// Current cut, independently changeable without a definition revision.
  OccurrenceEditState cut;

  /// Override for delayed or failing current-definition reads.
  EResultFuture<List<ScheduleDefinition>> Function()? read;

  /// Override for delayed occurrence observations.
  EResultFuture<OccurrenceEditState> Function()? observe;

  /// Override for read-only suffix requests, including reordered completions.
  EResultFuture<ScheduleSplitPreview> Function(_SuffixRequest)? suffix;

  /// Override for read-only whole-series requests.
  EResultFuture<ScheduleWholePreview> Function(_WholeRequest)? whole;

  /// Override for delayed or rejected confirmed suffix commands.
  EResultFuture<ScheduleDefinition> Function()? writeSuffix;

  /// Override for delayed or rejected confirmed whole-series commands.
  EResultFuture<ScheduleDefinition> Function()? writeWhole;

  /// Records each definition read; duplicates remain visible to tests.
  final targets = <WorkTarget>[];

  /// Records each cut read, including the actual supplied revision.
  final observations = <(ScheduleDefinition, String)>[];

  /// Records all suffix preview requests, which must not write.
  final suffixRequests = <_SuffixRequest>[];

  /// Records all whole-series preview requests, which must not write.
  final wholeRequests = <_WholeRequest>[];

  /// Records exact suffix preview identity and civil day at submission.
  final suffixWrites = <(ScheduleSplitPreview, int?)>[];

  /// Records exact whole preview identity and civil day at submission.
  final wholeWrites = <(ScheduleWholePreview, int?)>[];

  /// Records target-scoped reads and returns the scripted result.
  @override
  EResultFuture<List<ScheduleDefinition>> forTarget(WorkTarget target) async {
    targets.add(target);
    if (read case final handler?) return handler();
    return Right(definitions);
  }

  /// Records cut reads without inventing validation or persistence.
  @override
  EResultFuture<OccurrenceEditState> occurrenceForEdit(
    ScheduleDefinition schedule,
    String occurrenceId,
  ) async {
    observations.add((schedule, occurrenceId));
    if (observe case final handler?) return handler();
    return Right(cut);
  }

  /// Builds a bounded suffix plan whose adjusted termination differs from input.
  ScheduleSplitPreview suffixPlan(_SuffixRequest request) =>
      ScheduleSplitPreview(
        cut: cut,
        rule: request.rule.withTermination(count: 4),
        suffixCount: 4,
        confirmationToken: 'suffix-token',
      );

  /// Builds a whole plan with explicit context and bounded row-action counts.
  ScheduleWholePreview wholePlan(_WholeRequest request) => ScheduleWholePreview(
    schedule: request.schedule,
    rule: request.rule,
    civilToday: request.civilToday,
    historicalDeviceZone: request.historicalDeviceZone,
    liveDeviceZone: 'Europe/Berlin',
    sampledAtMs: 42,
    retainedCount: 3,
    retiringCount: 2,
    updatingCount: 1,
    confirmationToken: 'whole-token',
  );

  /// Records the read-only suffix request and supplies its exact result.
  @override
  EResultFuture<ScheduleSplitPreview> previewSplit(
    ScheduleDefinition schedule,
    String occurrenceId,
    RecurrenceRule replacement, {
    bool inheritTermination = true,
    int? civilToday,
  }) async {
    final request = (
      schedule: schedule,
      id: occurrenceId,
      rule: replacement,
      inheritTermination: inheritTermination,
      civilToday: civilToday,
    );
    suffixRequests.add(request);
    if (suffix case final handler?) return handler(request);
    return Right(suffixPlan(request));
  }

  /// Records the read-only whole request and supplies its exact result.
  @override
  EResultFuture<ScheduleWholePreview> previewAll(
    ScheduleDefinition schedule,
    RecurrenceRule replacement, {
    int? civilToday,
    String? historicalDeviceZone,
  }) async {
    final request = (
      schedule: schedule,
      rule: replacement,
      civilToday: civilToday,
      historicalDeviceZone: historicalDeviceZone,
    );
    wholeRequests.add(request);
    if (whole case final handler?) return handler(request);
    return Right(wholePlan(request));
  }

  /// Records the exact confirmed plan; tests supply every write outcome.
  @override
  EResultFuture<ScheduleDefinition> editFuture(
    ScheduleSplitPreview preview, {
    int? civilToday,
  }) async {
    suffixWrites.add((preview, civilToday));
    if (writeSuffix case final handler?) return handler();
    throw StateError('Unexpected suffix write.');
  }

  /// Records the confirmed whole plan, never the unconfirmed direct edit API.
  @override
  EResultFuture<ScheduleDefinition> editAllConfirmed(
    ScheduleWholePreview preview, {
    int? civilToday,
  }) async {
    wholeWrites.add((preview, civilToday));
    if (writeWhole case final handler?) return handler();
    throw StateError('Unexpected whole write.');
  }

  /// Unrelated operations fail, exposing accidental direct writes or queries.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Exercises the actual ScheduleEdits facade with isolated deterministic state.
void main() {
  late _Repository repository;
  late SeriesEditCubit cubit;
  late DateTime clock;

  setUp(() {
    repository = _Repository(_definition());
    clock = DateTime.utc(2029, 12, 31, 23, 59);
    cubit = SeriesEditCubit(
      edits: ScheduleEdits(repository),
      schedule: repository.schedule,
      occurrenceId: 'slot',
      clock: () => clock,
    );
  });

  tearDown(() async {
    if (!cubit.isClosed) await cubit.close();
  });

  test(
    'load pins identity and accepts an older original source revision',
    () async {
      final current = _definition(revision: 2);
      repository.definitions = [current];
      repository.cut = _cut(current);
      await cubit.load();
      expect(cubit.state.editFailure?.reason, ScheduleEditError.stale);
      expect(repository.observations, isEmpty);
      await cubit.reload();
      expect(cubit.state.phase, SeriesEditPhase.ready);
      expect(cubit.state.observed, current);
      expect(cubit.state.cut?.occurrence.scheduleRevision, 1);
      expect(repository.observations.single, (current, 'slot'));
    },
  );

  test(
    'load rejects wrong profile and ambiguous matching definitions',
    () async {
      repository.definitions = [_definition(owner: 'other')];
      await cubit.load();
      expect(cubit.state.editFailure?.reason, ScheduleEditError.notFound);
      repository.definitions = [repository.schedule, repository.schedule];
      await cubit.reload();
      expect(cubit.state.editFailure?.reason, ScheduleEditError.notFound);
      expect(repository.observations, isEmpty);
    },
  );

  test('load rejects a different cut identity', () async {
    repository.cut = _cut(repository.schedule, id: 'other-slot');
    await cubit.load();
    expect(cubit.state.editFailure?.reason, ScheduleEditError.notFound);
    expect(cubit.state.proposal, isNull);
  });

  test(
    'preview is unavailable until load; duplicate load is ignored',
    () async {
      expect(await cubit.previewAll(_rule()), isNull);
      final pending = Completer<EResult<List<ScheduleDefinition>>>();
      repository.read = () => pending.future;
      final loading = cubit.load();
      await cubit.load();
      expect(repository.targets, hasLength(1));
      pending.complete(Right(repository.definitions));
      await loading;
      expect(cubit.state.phase, SeriesEditPhase.ready);
    },
  );

  test(
    'suffix preview captures adjusted rule and writes only on confirmation',
    () async {
      await cubit.load();
      final input = _rule(day: 4);
      final proposal =
          (await cubit.previewFuture(input, inheritTermination: false))!
              as SuffixEditProposal;
      expect(cubit.state.phase, SeriesEditPhase.confirming);
      expect(proposal.replacement, same(input));
      expect(proposal.preview.rule.occurrenceLimit, 4);
      expect(proposal.preview.suffixCount, 4);
      expect(repository.suffixRequests.single.inheritTermination, isFalse);
      expect(
        proposal.civilToday,
        CivilDate(2029, 12, 31).dayNumber(ScheduleCalendar.gregorian),
      );
      expect(repository.suffixRequests.single.civilToday, proposal.civilToday);
      expect(repository.suffixWrites, isEmpty);
      expect(repository.wholeWrites, isEmpty);
      final saved = _definition(revision: 2);
      repository.writeSuffix = () async => Right(saved);
      clock = clock.add(const Duration(days: 1));
      await cubit.confirm(proposal);
      expect(repository.suffixWrites.single.$1, same(proposal.preview));
      expect(repository.suffixWrites.single.$2, proposal.civilToday);
      expect(cubit.state.phase, SeriesEditPhase.committed);
      expect(cubit.state.observed, same(saved));
      await cubit.reload();
      await cubit.confirm(proposal);
      expect(repository.suffixWrites, hasLength(1));
      expect(cubit.state.phase, SeriesEditPhase.committed);
    },
  );

  test(
    'whole preview preserves explicit context and exact confirmed plan',
    () async {
      await cubit.load();
      final proposal =
          (await cubit.previewAll(
                _rule(),
                historicalDeviceZone: 'Asia/Tehran',
              ))!
              as WholeSeriesEditProposal;
      expect(proposal.preview.historicalDeviceZone, 'Asia/Tehran');
      expect(
        repository.wholeRequests.single.historicalDeviceZone,
        'Asia/Tehran',
      );
      expect(repository.wholeRequests.single.civilToday, proposal.civilToday);
      expect(proposal.preview.liveDeviceZone, 'Europe/Berlin');
      expect(proposal.preview.retainedCount, 3);
      expect(proposal.preview.retiringCount, 2);
      expect(proposal.preview.updatingCount, 1);
      expect(repository.wholeWrites, isEmpty);
      repository.writeWhole = () async => Right(_definition(revision: 2));
      clock = clock.add(const Duration(minutes: 2));
      await cubit.confirm(proposal);
      expect(repository.wholeWrites.single.$1, same(proposal.preview));
      expect(repository.wholeWrites.single.$2, proposal.civilToday);
      expect(repository.suffixWrites, isEmpty);
      expect(cubit.state.phase, SeriesEditPhase.committed);
    },
  );

  test('whole-only route does not read or preview a suffix cut', () async {
    await cubit.close();
    cubit = SeriesEditCubit(
      edits: ScheduleEdits(repository),
      schedule: repository.schedule,
      clock: () => clock,
    );
    await cubit.load();
    expect(repository.observations, isEmpty);
    expect(await cubit.previewFuture(_rule()), isNull);
    expect(repository.suffixRequests, isEmpty);
    expect(await cubit.previewAll(_rule()), isA<WholeSeriesEditProposal>());
  });

  test('cut change during preview rejects silent substitution', () async {
    await cubit.load();
    repository.cut = _cut(repository.schedule, version: 1);
    expect(await cubit.previewFuture(_rule()), isNull);
    expect(cubit.state.editFailure?.reason, ScheduleEditError.stale);
    expect(repository.suffixWrites, isEmpty);
    await cubit.reload();
    expect(await cubit.previewFuture(_rule()), isA<SuffixEditProposal>());
  });

  test(
    'whole preview with a different revision or context is not confirmable',
    () async {
      await cubit.load();
      repository.whole = (request) async => Right(
        repository.wholePlan((
          schedule: _definition(revision: 2),
          rule: request.rule,
          civilToday: request.civilToday,
          historicalDeviceZone: request.historicalDeviceZone,
        )),
      );
      expect(await cubit.previewAll(_rule()), isNull);
      expect(cubit.state.editFailure?.reason, ScheduleEditError.stale);
      expect(repository.wholeWrites, isEmpty);
    },
  );

  test(
    'older dialog cannot confirm or cancel a replacement proposal',
    () async {
      await cubit.load();
      final old = (await cubit.previewFuture(_rule()))!;
      final current = (await cubit.previewAll(_rule()))!;
      cubit.cancel(old);
      await cubit.confirm(old);
      expect(cubit.state.proposal, same(current));
      expect(repository.suffixWrites, isEmpty);
      expect(repository.wholeWrites, isEmpty);
      cubit.cancel(current);
      await cubit.confirm(current);
      expect(cubit.state.phase, SeriesEditPhase.ready);
      expect(repository.wholeWrites, isEmpty);
    },
  );

  test('latest preview wins even when older preview completes last', () async {
    await cubit.load();
    final pending = Completer<EResult<ScheduleSplitPreview>>();
    repository.suffix = (_) => pending.future;
    final first = cubit.previewFuture(_rule());
    final last = await cubit.previewAll(_rule());
    pending.complete(
      Right(repository.suffixPlan(repository.suffixRequests.single)),
    );
    expect(await first, isNull);
    expect(cubit.state.proposal, same(last));
  });

  test('draft changes revoke in-flight and displayed previews', () async {
    await cubit.load();
    final pending = Completer<EResult<ScheduleWholePreview>>();
    repository.whole = (_) => pending.future;
    final first = cubit.previewAll(_rule());
    cubit.discardPreview();
    pending.complete(
      Right(repository.wholePlan(repository.wholeRequests.single)),
    );
    expect(await first, isNull);
    expect(cubit.state.phase, SeriesEditPhase.ready);
    repository.whole = null;
    final displayed = (await cubit.previewAll(_rule()))!;
    cubit.discardPreview();
    await cubit.confirm(displayed);
    expect(repository.wholeWrites, isEmpty);
  });

  test('typed preview failure survives; explicit reload is required', () async {
    await cubit.load();
    final failure = ScheduleEditFailure(
      ScheduleEditError.protected,
      'Protected',
    );
    repository.suffix = (_) async => Left(failure);
    expect(await cubit.previewFuture(_rule()), isNull);
    expect(cubit.state.failure, same(failure));
    expect(await cubit.previewAll(_rule()), isNull);
    cubit.discardPreview();
    expect(cubit.state.phase, SeriesEditPhase.failed);
    await cubit.reload();
    expect(await cubit.previewAll(_rule()), isNotNull);
  });

  test(
    'stale confirmation requires reload and a new explicit confirmation',
    () async {
      await cubit.load();
      final old = (await cubit.previewAll(_rule()))!;
      final failure = ScheduleEditFailure(ScheduleEditError.stale, 'Stale');
      repository.writeWhole = () async => Left(failure);
      await cubit.confirm(old);
      expect(cubit.state.failure, same(failure));
      expect(cubit.state.proposal, same(old));
      await cubit.confirm(old);
      expect(await cubit.previewAll(_rule()), isNull);
      final latest = _definition(revision: 2);
      repository.definitions = [latest];
      repository.cut = _cut(latest);
      await cubit.reload();
      final renewed = (await cubit.previewAll(_rule()))!;
      expect(renewed.observed, latest);
      await cubit.confirm(old);
      expect(repository.wholeWrites, hasLength(1));
      repository.writeWhole = () async => Right(_definition(revision: 3));
      await cubit.confirm(renewed);
      expect(repository.wholeWrites, hasLength(2));
      expect(cubit.state.phase, SeriesEditPhase.committed);
    },
  );

  test(
    'duplicate confirmation, reload and cancellation cannot interrupt write',
    () async {
      await cubit.load();
      final proposal = (await cubit.previewFuture(_rule()))!;
      final pending = Completer<EResult<ScheduleDefinition>>();
      repository.writeSuffix = () => pending.future;
      final writing = cubit.confirm(proposal);
      await cubit.confirm(proposal);
      await cubit.reload();
      cubit.cancel(proposal);
      cubit.discardPreview();
      expect(await cubit.previewAll(_rule()), isNull);
      expect(cubit.state.phase, SeriesEditPhase.submitting);
      expect(repository.suffixWrites, hasLength(1));
      expect(repository.targets, hasLength(1));
      pending.complete(Right(_definition(revision: 2)));
      await writing;
      expect(cubit.state.phase, SeriesEditPhase.committed);
    },
  );

  test('reload supersedes a pending definition read', () async {
    final pending = Completer<EResult<List<ScheduleDefinition>>>();
    repository.read = () => pending.future;
    final loading = cubit.load();
    repository.read = null;
    final current = _definition(revision: 2);
    repository.definitions = [current];
    repository.cut = _cut(current);
    await cubit.reload();
    pending.complete(Right([repository.schedule]));
    await loading;
    expect(cubit.state.observed, current);
    expect(repository.observations, hasLength(1));
  });

  test('reload invalidates a preview without replaying it', () async {
    await cubit.load();
    final pending = Completer<EResult<ScheduleWholePreview>>();
    repository.whole = (_) => pending.future;
    final previewing = cubit.previewAll(_rule());
    await cubit.reload();
    pending.complete(
      Right(repository.wholePlan(repository.wholeRequests.single)),
    );
    expect(await previewing, isNull);
    expect(cubit.state.phase, SeriesEditPhase.ready);
    expect(repository.wholeWrites, isEmpty);
  });

  test('unexpected exceptions become safe local failures', () async {
    await cubit.load();
    repository.whole = (_) async =>
        throw StateError('private database details');
    expect(await cubit.previewAll(_rule()), isNull);
    expect(cubit.state.failure, isA<LocalException>());
    expect(cubit.state.failure?.message, isNot(contains('private database')));
  });

  test(
    'stale suffix failure cannot be retried from its rejected proposal',
    () async {
      await cubit.load();
      final old = (await cubit.previewFuture(_rule()))!;
      final failure = ScheduleEditFailure(
        ScheduleEditError.stale,
        'Cut changed',
        occurrenceId: 'slot',
      );
      repository.writeSuffix = () async => Left(failure);
      await cubit.confirm(old);
      expect(cubit.state.editFailure, same(failure));
      expect(cubit.state.editFailure?.occurrenceId, 'slot');
      await cubit.confirm(old);
      expect(repository.suffixWrites, hasLength(1));
      repository.cut = _cut(repository.schedule, version: 1);
      await cubit.reload();
      final renewed =
          (await cubit.previewFuture(_rule()))! as SuffixEditProposal;
      expect(renewed.preview.cut.version, 1);
      expect(repository.suffixWrites, hasLength(1));
      expect(cubit.state.phase, SeriesEditPhase.confirming);
    },
  );

  test(
    'equal preview values still need the latest proposal identity',
    () async {
      await cubit.load();
      final rule = _rule();
      final first = (await cubit.previewAll(rule))!;
      final second = (await cubit.previewAll(rule))!;
      expect(second, isNot(same(first)));
      await cubit.confirm(first);
      expect(repository.wholeWrites, isEmpty);
      expect(cubit.state.proposal, same(second));
    },
  );

  test(
    'late failure from a superseded preview cannot replace the new plan',
    () async {
      await cubit.load();
      final pending = Completer<EResult<ScheduleWholePreview>>();
      repository.whole = (_) => pending.future;
      final old = cubit.previewAll(_rule());
      final current = await cubit.previewFuture(_rule());
      pending.complete(
        Left(ScheduleEditFailure(ScheduleEditError.stale, 'Stale')),
      );
      expect(await old, isNull);
      expect(cubit.state.proposal, same(current));
      expect(cubit.state.failure, isNull);
    },
  );

  test(
    'whole preview with substituted historical context is rejected',
    () async {
      await cubit.load();
      repository.whole = (request) async => Right(
        repository.wholePlan((
          schedule: request.schedule,
          rule: request.rule,
          civilToday: request.civilToday,
          historicalDeviceZone: 'Europe/Berlin',
        )),
      );
      expect(
        await cubit.previewAll(_rule(), historicalDeviceZone: 'Asia/Tehran'),
        isNull,
      );
      expect(cubit.state.editFailure?.reason, ScheduleEditError.stale);
      expect(repository.wholeWrites, isEmpty);
    },
  );

  test('disposed route ignores pending cut read', () async {
    final pending = Completer<EResult<OccurrenceEditState>>();
    final started = Completer<void>();
    repository.observe = () {
      started.complete();
      return pending.future;
    };
    final loading = cubit.load();
    await started.future;
    await cubit.close();
    pending.complete(Right(repository.cut));
    await loading;
    expect(cubit.state.phase, SeriesEditPhase.loading);
    expect(await cubit.previewAll(_rule()), isNull);
  });

  test('disposed route ignores a late preview failure', () async {
    await cubit.load();
    final pending = Completer<EResult<ScheduleWholePreview>>();
    repository.whole = (_) => pending.future;
    final previewing = cubit.previewAll(_rule());
    await cubit.close();
    pending.completeError(StateError('late error'));
    expect(await previewing, isNull);
    expect(cubit.state.phase, SeriesEditPhase.previewing);
  });

  test(
    'disposal does not cancel or replay a submitted repository command',
    () async {
      await cubit.load();
      final proposal = (await cubit.previewAll(_rule()))!;
      final pending = Completer<EResult<ScheduleDefinition>>();
      repository.writeWhole = () => pending.future;
      final writing = cubit.confirm(proposal);
      await cubit.close();
      pending.complete(Right(_definition(revision: 2)));
      await writing;
      await cubit.confirm(proposal);
      expect(repository.wholeWrites, hasLength(1));
      expect(cubit.state.phase, SeriesEditPhase.submitting);
    },
  );
}
