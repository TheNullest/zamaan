// Stores typed goals and immutable target revisions. Quantity changes are append-only;
// duration progress derives from effective saved time.
//
import 'package:drift/drift.dart';
import 'package:zamaan/core/utils/typedef.dart';

import '../../domain/entities/work_target.dart';
import '../../domain/entities/task_goal.dart';
import '../../domain/entities/occurrence_goal_attribution.dart';
import '../../domain/repositories/task_goal_repository.dart';
import 'work_record_access.dart';
import 'occurrence_goal_binding_store.dart';
import 'stored_quantity_total.dart';

/// Stores typed goals and immutable target revisions. Quantity changes are append-only;
/// duration progress derives from effective saved time.
class DriftTaskGoalRepository
    implements TaskGoalRepository, OccurrenceGoalRepository {
  /// Creates DriftTaskGoalRepository from its explicit dependencies and values.
  ///
  /// [access]: Injected ownership checks, clock and SQL mechanics.
  DriftTaskGoalRepository(this.access);

  /// Injected ownership checks, clock and SQL mechanics.
  final WorkRecordAccess access;

  /// Shared historical target resolution on this repository's connection.
  OccurrenceGoalBindingStore get _bindings =>
      OccurrenceGoalBindingStore(access);

  /// Rehydrates a typed current/historical target without leaking SQL rows into domain.
  TaskGoal _goal(QueryRow r) => TaskGoal(
    id: r.read<String>('id'),
    ownerId: r.read<String>('owner_id'),
    target: access.target(r),
    scope: TaskGoalScope.values.byName(r.read<String>('scope')),
    revision: r.read<int>('revision'),
    value: r.read<String>('kind') == 'duration'
        ? DurationGoalTarget(
            Duration(milliseconds: r.read<int>('target_value')),
          )
        : QuantityGoalTarget(
            minorUnits: r.read<int>('target_value'),
            unitId: r.read<String>('unit_id'),
          ),
  );

  /// Loads exactly the supplied owned goal revision, rejecting missing references instead of
  /// fabricating a target.
  Future<TaskGoal> _get(String id, int revision) async => _goal(
    await access.sql.select(
      'SELECT g.*,r.* FROM task_goals g JOIN goal_revisions r ON r.goal_id=g.id WHERE g.id=? AND g.owner_id=? AND r.revision=?',
      [id, access.owner, revision],
    ).getSingle(),
  );

  /// Appends an immutable target/rule revision in the owning pointer-update transaction.
  Future<void> _revision(String id, int revision, GoalTarget value) async {
    final (amount, unit) = switch (value) {
      DurationGoalTarget v => (v.duration.inMilliseconds, null),
      QuantityGoalTarget v => (v.minorUnits, v.unitId),
    };
    await access.sql.write(
      'INSERT INTO goal_revisions(goal_id,owner_id,revision,target_value,unit_id,created_at_ms) VALUES (?,?,?,?,?,?)',
      [id, access.owner, revision, amount, unit, access.now],
      {'goal_revisions'},
    );
  }

  /// Persists a named unit and its fixed precision under the captured owner
  /// and optional route guard; no conversion formulas are created.
  @override
  EResultFuture<void> createUnit(
    QuantityUnit unit, {
    bool Function()? current,
  }) => _goalWrite(current, () async {
    await access.sql.write(
      'INSERT INTO quantity_units VALUES (?,?,?,?)',
      [unit.id, access.owner, unit.label.trim(), unit.decimalPlaces],
      {'quantity_units'},
    );
  });

  /// Lists owned named units in label/identity order with fixed decimal precision.
  @override
  EResultFuture<List<QuantityUnit>> units() => access.sql.attempt(
    () async =>
        (await access.sql.select(
              'SELECT * FROM quantity_units WHERE owner_id=? ORDER BY label,id',
              [access.owner],
            ).get())
            .map(
              (r) => QuantityUnit(
                id: r.read<String>('id'),
                label: r.read<String>('label'),
                decimalPlaces: r.read<int>('decimal_places'),
              ),
            )
            .toList(),
  );

  /// Encloses a definition, unit, progress or historical assignment [write] in
  /// one existing Drift transaction. Capture the owner before waiting for it.
  /// [current] additionally detects an intervening route revocation even when
  /// the same owner has returned. Direct repository callers retain owner checks.
  EResultFuture<T> _goalWrite<T>(
    bool Function()? current,
    Future<T> Function() write,
  ) => access.sql.attempt(() {
    final owner = access.owner;
    // Keep the final check inside the transaction. A failure returned after
    // transaction completion could hide a committed binding or revision.
    void requireCurrent() {
      if (owner != access.owner || current?.call() == false) {
        throw StateError('Goal access changed. Reopen the goal.');
      }
    }

    return access.sql.transaction(() async {
      requireCurrent();
      final result = await write();
      requireCurrent();
      return result;
    });
  });

  /// Persists a new owned record and returns its identity/payload after success;
  /// validation/constraint failures remain explicit results.
  @override
  EResultFuture<TaskGoal> create({
    required String id,
    required WorkTarget target,
    required TaskGoalScope scope,
    required GoalTarget value,
    bool Function()? current,
  }) => _goalWrite(current, () async {
    await access.validateTarget(target);
    await access.sql.write(
      'INSERT INTO task_goals VALUES (?,?,?,?,?,?,1)',
      [
        id,
        access.owner,
        ...access.columns(target),
        value.kind.name,
        scope.name,
      ],
      {'task_goals'},
    );
    await _revision(id, 1, value);
    return _get(id, 1);
  });

  /// Appends a revision and advances its current pointer only when the supplied revision
  /// is current. Earlier targets/history remain.
  @override
  EResultFuture<TaskGoal> revise(
    TaskGoal goal,
    GoalTarget value, {
    bool Function()? current,
  }) => _goalWrite(current, () async {
    final stored = await _get(goal.id, goal.revision);
    if (stored.ownerId != access.owner || stored.value.kind != value.kind) {
      throw StateError('Goal kind and owner cannot change.');
    }
    if (stored.value case QuantityGoalTarget old) {
      if (value is! QuantityGoalTarget || old.unitId != value.unitId) {
        throw StateError(
          'Changing units requires an explicit conversion/history policy.',
        );
      }
    }
    if (await access.sql.write(
          'UPDATE task_goals SET current_revision=current_revision+1 WHERE id=? AND owner_id=? AND current_revision=?',
          [goal.id, access.owner, goal.revision],
          {'task_goals'},
        ) !=
        1) {
      throw StateError('Goal changed. Reload before editing.');
    }
    await _revision(goal.id, goal.revision + 1, value);
    return _get(goal.id, goal.revision + 1);
  });

  /// Reads current definitions for exactly one owned task/subtask.
  @override
  EResultFuture<List<TaskGoal>> forTarget(WorkTarget target) =>
      access.sql.attempt(
        () async => (await access.sql.select(
          'SELECT g.*,r.* FROM task_goals g JOIN goal_revisions r ON r.goal_id=g.id AND r.revision=g.current_revision WHERE g.owner_id=? AND g.task_id IS ? AND g.subtask_id IS ? ORDER BY g.kind',
          [access.owner, ...access.columns(target)],
        ).get()).map(_goal).toList(),
      );

  /// Observes current target goals after goal/revision commits.
  @override
  Stream<List<TaskGoal>> watchForTarget(WorkTarget target) => access.sql
      .select(
        'SELECT g.*,r.* FROM task_goals g JOIN goal_revisions r ON r.goal_id=g.id AND r.revision=g.current_revision WHERE g.owner_id=? AND g.task_id IS ? AND g.subtask_id IS ? ORDER BY g.kind',
        [access.owner, ...access.columns(target)],
        {'task_goals', 'goal_revisions'},
      )
      .watch()
      .map((rows) => rows.map(_goal).toList());

  /// Observes goal/time/correction changes and recomputes scoped saved progress. Open
  /// timer segments count only after closure.
  @override
  Stream<GoalProgressValue> watchProgress(
    TaskGoal goal, {
    String? occurrenceId,
  }) => access.sql
      .select(
        'SELECT current_revision FROM task_goals WHERE id=? AND owner_id=?',
        [goal.id, access.owner],
        {
          'task_goals',
          'goal_revisions',
          'goal_progress',
          'occurrence_goal_bindings',
          'time_sessions',
          'time_segments',
          'time_corrections',
        },
      )
      .watch()
      .asyncMap(
        (_) async => (await progress(
          goal,
          occurrenceId: occurrenceId,
        )).fold((failure) => throw failure, (value) => value),
      );

  /// Returns retained targets in ascending revision order; editing never rewrites older
  /// targets.
  @override
  EResultFuture<List<TaskGoal>> revisions(String id) => access.sql.attempt(
    () async => (await access.sql.select(
      'SELECT g.*,r.* FROM task_goals g JOIN goal_revisions r ON r.goal_id=g.id WHERE g.owner_id=? AND g.id=? ORDER BY r.revision',
      [access.owner, id],
    ).get()).map(_goal).toList(),
  );

  /// Appends quantity activity or an audit correction in the owner/route guarded
  /// transaction. New cumulative entries require the current revision; matching
  /// replay and historical corrections keep their retained revision. Duration
  /// progress still derives exclusively from saved time records.
  @override
  EResultFuture<void> record(
    GoalProgressRecord p, {
    bool Function()? current,
  }) => _goalWrite(current, () async {
    final owner = access.owner;
    if (p.id.isEmpty || p.delta == 0) {
      throw ArgumentError(
        'A progress identity and nonzero amount are required.',
      );
    }
    final goal = await _get(p.goalId, p.goalRevision);
    if (goal.value is! QuantityGoalTarget) {
      throw StateError('Duration progress is derived from time records.');
    }
    if ((goal.scope == TaskGoalScope.occurrence) != (p.occurrenceId != null)) {
      throw ArgumentError('Progress scope does not match the goal.');
    }
    await access.validateOccurrence(goal.target, p.occurrenceId);
    final prior = await access.sql.select(
      'SELECT * FROM goal_progress WHERE id=?',
      [p.id],
    ).getSingleOrNull();
    // Matching identities are safe retries; mismatched payloads must fail
    // rather than applying a second quantity change under one identity.
    if (prior != null) {
      if (prior.read<String>('owner_id') != access.owner ||
          prior.read<String>('goal_id') != p.goalId ||
          prior.read<int>('goal_revision') != p.goalRevision ||
          prior.read<int>('delta_value') != p.delta ||
          prior.readNullable<String>('occurrence_id') != p.occurrenceId ||
          prior.readNullable<String>('correction_of') != p.correctionOf) {
        throw StateError('Progress identity is already used.');
      }
      return;
    }
    // Do not rebase a stale cumulative entry onto a new target. The check is
    // in the same transaction as the append and after matching replay.
    if (p.correctionOf == null &&
        p.occurrenceId == null &&
        goal != (await _current(p.goalId))) {
      throw StateError('Goal changed. Reload before recording progress.');
    }
    // Only new activity chooses a target. Historical corrections keep their
    // own revision, including pre-v7 mixed-revision entries.
    if (p.correctionOf == null) {
      await access.validateExecutableTarget(goal.target);
      if (p.occurrenceId case final occurrence?) {
        await access.validateNewOccurrence(goal.target, occurrence);
        await _bindings.bindQuantity(goal, occurrence);
      }
    }
    if (p.delta < 0 && p.correctionOf == null) {
      throw ArgumentError(
        'Negative progress must identify the corrected record.',
      );
    }
    // Corrections remain in their original revision/occurrence scope so
    // editing a target never reattributes old quantity history.
    if (p.correctionOf != null) {
      final old = await access.sql.select(
        'SELECT * FROM goal_progress WHERE id=? AND owner_id=?',
        [p.correctionOf, access.owner],
      ).getSingleOrNull();
      if (old == null ||
          old.read<String>('goal_id') != p.goalId ||
          old.read<int>('goal_revision') != p.goalRevision ||
          old.readNullable<String>('occurrence_id') != p.occurrenceId) {
        throw ArgumentError('Correction belongs to another progress scope.');
      }
    }
    final total = await _quantityTotal(p.goalId, owner, p.occurrenceId);
    final next = total + BigInt.from(p.delta);
    if (next.isNegative) {
      throw ArgumentError('Progress cannot become negative.');
    }
    if (!next.isValidInt) {
      throw ArgumentError('Progress exceeds the supported integer range.');
    }
    if (owner != access.owner) {
      throw StateError('The local profile changed. Retry recording.');
    }
    await access.sql.write(
      'INSERT INTO goal_progress VALUES (?,?,?,?,?,?,?,?)',
      [
        p.id,
        access.owner,
        p.goalId,
        p.goalRevision,
        p.occurrenceId,
        p.delta,
        p.correctionOf,
        p.recordedAt.toUtc().millisecondsSinceEpoch,
      ],
      {'goal_progress'},
    );
    if (owner != access.owner) {
      throw StateError('The local profile changed. Retry recording.');
    }
  });

  /// Reads retained owner-scoped history using the segment/progress representation in the
  /// return type.
  @override
  EResultFuture<List<GoalProgressRecord>> history(String id) =>
      access.sql.attempt(
        () async =>
            (await access.sql.select(
                  'SELECT * FROM goal_progress WHERE owner_id=? AND goal_id=? ORDER BY recorded_at_ms,id',
                  [access.owner, id],
                ).get())
                .map(
                  (r) => GoalProgressRecord(
                    id: r.read<String>('id'),
                    goalId: id,
                    goalRevision: r.read<int>('goal_revision'),
                    delta: r.read<int>('delta_value'),
                    recordedAt: access.instant(r.read<int>('recorded_at_ms')),
                    occurrenceId: r.readNullable<String>('occurrence_id'),
                    correctionOf: r.readNullable<String>('correction_of'),
                  ),
                )
                .toList(),
      );

  /// Reads a bounded cumulative audit page using a timestamp/ID keyset.
  /// The single bound SELECT scopes records before transfer to Dart. A
  /// lookahead row detects older history without a separate count query.
  @override
  EResultFuture<CumulativeQuantityPage> cumulativeHistoryPage(
    String goalId, {
    GoalProgressRecord? before,
    int limit = 25,
  }) => _quantityHistoryPage(goalId, null, before, limit);

  /// Reads at most one page for the selected exact occurrence.
  @override
  EResultFuture<CumulativeQuantityPage> occurrenceHistoryPage(
    String goalId,
    String occurrenceId, {
    GoalProgressRecord? before,
    int limit = 25,
  }) => _quantityHistoryPage(goalId, occurrenceId, before, limit);

  /// Shared keyset query for the two scopes. Scope and owner are enforced in
  /// SQL before lookahead and transfer; audit rows never determine progress.
  EResultFuture<CumulativeQuantityPage> _quantityHistoryPage(
    String goalId,
    String? occurrenceId,
    GoalProgressRecord? before,
    int limit,
  ) {
    final owner = access.identity.userId;
    return access.sql.attempt(() async {
      RangeError.checkValueInInterval(limit, 1, 100, 'limit');
      if (owner.isEmpty || owner != access.identity.userId) {
        throw StateError('The local profile changed. Retry reading history.');
      }
      if (before != null &&
          (before.goalId != goalId || before.occurrenceId != occurrenceId)) {
        throw ArgumentError('Invalid quantity history cursor.');
      }
      // Both cursor coordinates are required: timestamps alone would omit
      // entries recorded in the same millisecond. IDs are bound, never SQL.
      final cursor = before == null
          ? ''
          : ' AND (p.recorded_at_ms<? OR (p.recorded_at_ms=? AND p.id<?))';
      final rows = await access.sql.select(
        'SELECT p.* FROM goal_progress p JOIN task_goals g '
        'ON g.id=p.goal_id AND g.owner_id=p.owner_id '
        'WHERE p.owner_id=? AND p.goal_id=? AND p.occurrence_id IS ? '
        "AND g.kind='quantity' AND g.scope=?$cursor "
        'ORDER BY p.recorded_at_ms DESC,p.id DESC LIMIT ?',
        [
          owner,
          goalId,
          occurrenceId,
          occurrenceId == null ? 'cumulative' : 'occurrence',
          if (before != null) ...[
            before.recordedAt.millisecondsSinceEpoch,
            before.recordedAt.millisecondsSinceEpoch,
            before.id,
          ],
          limit + 1,
        ],
      ).get();
      if (owner != access.identity.userId) {
        throw StateError('The local profile changed. Retry reading history.');
      }
      return (
        rows: List<GoalProgressRecord>.unmodifiable(
          rows
              .take(limit)
              .map(
                (r) => GoalProgressRecord(
                  id: r.read<String>('id'),
                  goalId: goalId,
                  goalRevision: r.read<int>('goal_revision'),
                  delta: r.read<int>('delta_value'),
                  recordedAt: access.instant(r.read<int>('recorded_at_ms')),
                  occurrenceId: r.readNullable<String>('occurrence_id'),
                  correctionOf: r.readNullable<String>('correction_of'),
                ),
              ),
        ),
        hasOlder: rows.length > limit,
      );
    });
  }

  /// Computes raw scoped progress, not an authoritative historical attainment
  /// target. Occurrence callers use [occurrenceProgress] for target authority.
  /// Attainment never changes task completion.
  @override
  EResultFuture<GoalProgressValue> progress(
    TaskGoal goal, {
    String? occurrenceId,
  }) => access.sql.attempt(() async {
    final stored = await _get(goal.id, goal.revision);
    return _rawProgress(stored, occurrenceId);
  });

  /// Reads the exact quantity sum for one owner, goal and occurrence scope.
  /// Archive replacement may change row order while preserving every delta.
  Future<BigInt> _quantityTotal(
    String goal,
    String owner,
    String? occurrence,
  ) async => StoredQuantityTotal.read(
    await access.sql.select(
      'SELECT ${StoredQuantityTotal.columns} FROM goal_progress WHERE goal_id=? AND owner_id=? AND occurrence_id IS ?',
      [goal, owner, occurrence],
    ).getSingle(),
  );

  /// Computes the exact bucket using a validated stored goal. The caller may
  /// combine this read with target resolution in a single transaction.
  Future<GoalProgressValue> _rawProgress(
    TaskGoal stored,
    String? occurrenceId,
  ) async {
    if ((stored.scope == TaskGoalScope.occurrence) != (occurrenceId != null)) {
      throw ArgumentError('Select the matching occurrence scope.');
    }
    await access.validateOccurrence(stored.target, occurrenceId);
    if (stored.value case QuantityGoalTarget q) {
      final total = await _quantityTotal(stored.id, access.owner, occurrenceId);
      if (!total.isValidInt) {
        throw StateError('Progress exceeds the supported integer range.');
      }
      return QuantityProgress(total.toInt(), q.unitId);
    }
    final row = await access.sql
        .select(
          '''SELECT coalesce(sum(e.ended_at_ms-e.started_at_ms),0) AS total FROM effective_time_segments e JOIN time_sessions s ON s.id=e.session_id
      WHERE s.owner_id=? AND s.task_id IS ? AND s.subtask_id IS ? AND (? IS NULL OR s.occurrence_id=?) AND e.ended_at_ms IS NOT NULL''',
          [
            access.owner,
            ...access.columns(stored.target),
            occurrenceId,
            occurrenceId,
          ],
        )
        .getSingle();
    return DurationProgress(Duration(milliseconds: row.read<int>('total')));
  }

  /// Resolves the latest definition for a goal without a caller-chosen revision.
  Future<TaskGoal> _current(String goalId) async => _goal(
    await access.sql
        .select(
          '''SELECT g.*,r.* FROM task_goals g JOIN goal_revisions r
      ON r.goal_id=g.id AND r.revision=g.current_revision
      WHERE g.id=? AND g.owner_id=?''',
          [goalId, access.owner],
        )
        .getSingle(),
  );

  /// Reads target authority and progress within the caller's read/write
  /// transaction. Existing activity without a binding is never guessed.
  Future<OccurrenceGoalSnapshot> _occurrenceSnapshot(
    String goalId,
    String occurrenceId,
  ) async {
    final owner = access.owner;
    final current = await _current(goalId);
    if (current.scope != TaskGoalScope.occurrence || occurrenceId.isEmpty) {
      throw ArgumentError('Select a matching occurrence goal.');
    }
    await access.validateOccurrence(current.target, occurrenceId);
    final binding = await _bindings.binding(goalId, occurrenceId);
    final hasActivity = await _bindings.hasActivity(
      goalId: goalId,
      target: current.target,
      kind: current.value.kind,
      occurrenceId: occurrenceId,
    );
    final TaskGoal? target = binding != null
        ? await _get(goalId, binding.revision)
        : hasActivity
        ? null
        : current;
    final progress = await _rawProgress(target ?? current, occurrenceId);
    if (owner != access.owner) {
      throw StateError('The local profile changed. Reload progress.');
    }
    return OccurrenceGoalSnapshot(
      goalId: goalId,
      occurrenceId: occurrenceId,
      attribution: binding != null
          ? OccurrenceGoalAttribution.bound
          : hasActivity
          ? OccurrenceGoalAttribution.unresolved
          : OccurrenceGoalAttribution.preview,
      target: target,
      progress: progress,
      binding: binding,
    );
  }

  /// Reads a consistent target/progress pair; preview queries never write.
  @override
  EResultFuture<OccurrenceGoalSnapshot> occurrenceProgress(
    String goalId,
    String occurrenceId,
  ) => access.sql.attempt(
    () =>
        access.sql.transaction(() => _occurrenceSnapshot(goalId, occurrenceId)),
  );

  /// Watches the owning goal, binding, occurrence and effective activity tables.
  /// An owner switch invalidates an old stream instead of exposing a new profile.
  @override
  Stream<OccurrenceGoalSnapshot> watchOccurrenceProgress(
    String goalId,
    String occurrenceId,
  ) {
    final owner = access.owner;
    return access.sql
        .select(
          'SELECT current_revision FROM task_goals WHERE id=? AND owner_id=?',
          [goalId, owner],
          {
            'task_goals',
            'goal_revisions',
            'occurrence_goal_bindings',
            'scheduled_occurrences',
            'schedules',
            'goal_progress',
            'time_sessions',
            'time_segments',
            'time_corrections',
          },
        )
        .watch()
        .asyncMap((_) async {
          if (owner != access.owner) {
            throw StateError('The local profile changed.');
          }
          return (await occurrenceProgress(
            goalId,
            occurrenceId,
          )).fold((failure) => throw failure, (value) => value);
        });
  }

  /// Commits an explicit historical assignment without changing activity or
  /// completion. The supplied immutable revision must match the stored payload.
  @override
  EResultFuture<OccurrenceGoalSnapshot> assignHistoricalTarget(
    TaskGoal selected,
    String occurrenceId, {
    bool Function()? current,
  }) => _goalWrite(current, () async {
    final stored = await _get(selected.id, selected.revision);
    if (stored != selected) {
      throw StateError('Historical target selection changed.');
    }
    await _bindings.assignHistorical(stored, occurrenceId);
    // Historical validation permits retained skips and cancellations.
    // No new activity or schedule edit is requested by this operation.
    return _occurrenceSnapshot(stored.id, occurrenceId);
  });
}
