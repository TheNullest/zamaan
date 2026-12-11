import '../../domain/entities/occurrence_goal_attribution.dart';
import '../../domain/entities/task_goal.dart';
import '../../domain/entities/work_target.dart';
import 'work_record_access.dart';

/// Shared occurrence-target attribution for the existing goal/time repositories.
/// Mutating calls require the caller's activity transaction. This helper never
/// owns a separate transaction, persists progress, or changes occurrence state.
final class OccurrenceGoalBindingStore {
  /// Reuses the same SQLite connection and local-profile authority as activity.
  const OccurrenceGoalBindingStore(this.access);

  /// Shared ownership validation and SQL mechanics.
  final WorkRecordAccess access;

  /// Reads the unique historical binding for the current profile.
  Future<OccurrenceGoalBinding?> binding(
    String goalId,
    String occurrenceId,
  ) async {
    final row = await access.sql.select(
      'SELECT * FROM occurrence_goal_bindings WHERE owner_id=? AND goal_id=? AND occurrence_id=?',
      [access.owner, goalId, occurrenceId],
    ).getSingleOrNull();
    if (row == null) return null;
    return OccurrenceGoalBinding(
      ownerId: row.read<String>('owner_id'),
      goalId: goalId,
      occurrenceId: occurrenceId,
      revision: row.read<int>('goal_revision'),
      boundAt: access.instant(row.read<int>('bound_at_ms')),
      source: OccurrenceGoalBindingSource.values.byName(
        row.read<String>('binding_source'),
      ),
    );
  }

  /// A session (even running/paused/zero duration) or any quantity delta is
  /// evidence of activity. Net progress and civil placement are irrelevant.
  Future<bool> hasActivity({
    required String goalId,
    required WorkTarget target,
    required TaskGoalKind kind,
    required String occurrenceId,
  }) async {
    final row = kind == TaskGoalKind.duration
        ? await access.sql.select(
            'SELECT 1 AS activity FROM time_sessions WHERE owner_id=? AND task_id IS ? AND subtask_id IS ? AND occurrence_id=? LIMIT 1',
            [access.owner, ...access.columns(target), occurrenceId],
          ).getSingleOrNull()
        : await access.sql.select(
            'SELECT 1 AS activity FROM goal_progress WHERE owner_id=? AND goal_id=? AND occurrence_id=? LIMIT 1',
            [access.owner, goalId, occurrenceId],
          ).getSingleOrNull();
    return row != null;
  }

  /// Inserts the chosen immutable revision. The caller has validated the exact
  /// target, revision, owner and qualifying activity in the same transaction.
  Future<void> _insert({
    required String owner,
    required String goalId,
    required String occurrenceId,
    required int revision,
    required int now,
    required OccurrenceGoalBindingSource source,
  }) async {
    if (owner != access.owner) {
      throw StateError('The local profile changed. Retry the operation.');
    }
    await access.sql.write(
      '''INSERT INTO occurrence_goal_bindings
      (owner_id,goal_id,occurrence_id,goal_revision,bound_at_ms,binding_source)
      VALUES (?,?,?,?,?,?)''',
      [owner, goalId, occurrenceId, revision, now, source.name],
      {'occurrence_goal_bindings'},
    );
  }

  /// Resolves first new quantity activity. Existing bindings require their
  /// revision; stale previews fail. Pre-v7 activity needs an explicit target
  /// assignment. Corrections deliberately bypass this method and retain their
  /// original entry revision, including mixed pre-v7 history.
  Future<void> bindQuantity(TaskGoal goal, String occurrenceId) async {
    final owner = access.owner;
    if (goal.ownerId != owner ||
        goal.scope != TaskGoalScope.occurrence ||
        goal.value.kind != TaskGoalKind.quantity) {
      throw StateError('Quantity goal does not match the occurrence scope.');
    }
    final retained = await binding(goal.id, occurrenceId);
    if (retained != null) {
      if (retained.revision != goal.revision) {
        throw StateError(
          'Use the historical target revision for this occurrence.',
        );
      }
      return;
    }
    if (await hasActivity(
      goalId: goal.id,
      target: goal.target,
      kind: TaskGoalKind.quantity,
      occurrenceId: occurrenceId,
    )) {
      throw StateError(
        'Assign the historical target before recording new quantity.',
      );
    }
    final current = await access.sql.select(
      'SELECT current_revision FROM task_goals WHERE id=? AND owner_id=?',
      [goal.id, owner],
    ).getSingle();
    if (current.read<int>('current_revision') != goal.revision) {
      throw StateError('The target changed. Reload before recording quantity.');
    }
    await _insert(
      owner: owner,
      goalId: goal.id,
      occurrenceId: occurrenceId,
      revision: goal.revision,
      now: access.now,
      source: OccurrenceGoalBindingSource.firstActivity,
    );
  }

  /// Binds the current duration revision at first timer start/manual commit,
  /// not on segment closure. No goal or pre-existing unbound activity leaves
  /// history unbound; new time is still recordable without invented attainment.
  Future<void> bindDuration(
    WorkTarget target,
    String? occurrenceId,
    int now,
  ) async {
    if (occurrenceId == null) return;
    final owner = access.owner;
    final row = await access.sql
        .select(
          '''SELECT id,current_revision FROM task_goals
      WHERE owner_id=? AND task_id IS ? AND subtask_id IS ?
      AND scope='occurrence' AND kind='duration' ''',
          [owner, ...access.columns(target)],
        )
        .getSingleOrNull();
    if (row == null) return;
    final goalId = row.read<String>('id');
    if (await binding(goalId, occurrenceId) != null) return;
    if (await hasActivity(
      goalId: goalId,
      target: target,
      kind: TaskGoalKind.duration,
      occurrenceId: occurrenceId,
    )) {
      return;
    }
    await _insert(
      owner: owner,
      goalId: goalId,
      occurrenceId: occurrenceId,
      revision: row.read<int>('current_revision'),
      now: now,
      source: OccurrenceGoalBindingSource.firstActivity,
    );
  }

  /// Explicitly binds a retained target for existing relevant activity.
  /// A matching retry is harmless; a different existing revision cannot be
  /// overwritten. No operation creates a binding on a mere preview.
  Future<void> assignHistorical(TaskGoal goal, String occurrenceId) async {
    final owner = access.owner;
    if (goal.ownerId != owner || goal.scope != TaskGoalScope.occurrence) {
      throw StateError('Historical target must be an owned occurrence goal.');
    }
    await access.validateOccurrence(goal.target, occurrenceId);
    final retained = await binding(goal.id, occurrenceId);
    if (retained != null) {
      if (retained.revision != goal.revision) {
        throw StateError('The historical target is already bound.');
      }
      return;
    }
    if (!await hasActivity(
      goalId: goal.id,
      target: goal.target,
      kind: goal.value.kind,
      occurrenceId: occurrenceId,
    )) {
      throw StateError(
        'Historical target selection requires existing activity.',
      );
    }
    await _insert(
      owner: owner,
      goalId: goal.id,
      occurrenceId: occurrenceId,
      revision: goal.revision,
      now: access.now,
      source: OccurrenceGoalBindingSource.historicalAssignment,
    );
  }
}
