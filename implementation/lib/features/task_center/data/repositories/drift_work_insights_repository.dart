import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:zamaan/core/utils/typedef.dart';

import '../../domain/entities/time_organization_attribution.dart';
import '../../domain/entities/work_target.dart';
import '../../domain/repositories/task/work_insights_repository.dart';
import 'work_record_access.dart';

/// Maintains optional estimates and append-only organization snapshots using
/// the same owner scope and transactions as the time tracking repository.
final class DriftWorkInsightsRepository implements WorkInsightsRepository {
  /// [access] is the current workspace's profile, clock and SQLite connection.
  DriftWorkInsightsRepository(this.access);

  /// Workspace-owned access. Historical snapshots use its explicit owner.
  final WorkRecordAccess access;

  /// Uses both the kind and identity because task and subtask namespaces differ.
  String _estimateId(WorkTarget target) => '${target.kind.name}:${target.id}';

  /// Observes exact-target closed effective time and the current estimate.
  /// This uses the same additive effective interval view as duration goals.
  @override
  Stream<WorkEffort> watchEffort(WorkTarget target, String owner) => access.sql
      .select(
        '''
        SELECT (SELECT minutes FROM work_effort_estimates WHERE id=? AND owner_id=?) AS minutes,
          (SELECT coalesce(sum(e.ended_at_ms-e.started_at_ms),0)
            FROM effective_time_segments e JOIN time_sessions s
              ON s.id=e.session_id AND s.owner_id=e.owner_id
            WHERE s.owner_id=? AND s.task_id IS ? AND s.subtask_id IS ?
              AND e.ended_at_ms IS NOT NULL) AS millis
        ''',
        [_estimateId(target), owner, owner, ...access.columns(target)],
        {
          'work_effort_estimates',
          'time_sessions',
          'time_segments',
          'time_corrections',
        },
      )
      .watch()
      .map((rows) {
        if (access.owner != owner) throw StateError('The profile changed.');
        final row = rows.single;
        return (
          minutes: row.readNullable<int>('minutes'),
          actual: Duration(milliseconds: row.read<int>('millis')),
        );
      });

  /// Compares the last reviewed estimate then writes or clears it atomically.
  @override
  EResultFuture<void> setEstimate(
    WorkTarget target, {
    required String owner,
    required int? expected,
    required int? minutes,
    required bool Function() current,
  }) => access.sql.attempt(
    () => access.sql.transaction(() async {
      _requireOwner(owner, current);
      if (minutes != null && (minutes < 1 || minutes > 525600)) {
        throw ArgumentError('The estimate must be 1–525600 minutes.');
      }
      await access.validateTarget(target);
      final id = _estimateId(target);
      final previous = await access.sql.select(
        'SELECT minutes FROM work_effort_estimates WHERE id=? AND owner_id=?',
        [id, owner],
      ).getSingleOrNull();
      if (previous?.read<int>('minutes') != expected) {
        throw StateError('The estimate changed. Review it again.');
      }
      if (minutes == null) {
        await access.sql.write(
          'DELETE FROM work_effort_estimates WHERE id=? AND owner_id=?',
          [id, owner],
          {'work_effort_estimates'},
        );
      } else {
        await access.sql.write(
          '''
        INSERT INTO work_effort_estimates(id,owner_id,task_id,subtask_id,minutes)
        VALUES(?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET minutes=excluded.minutes
        WHERE owner_id=excluded.owner_id
        ''',
          [id, owner, ...access.columns(target), minutes],
          {'work_effort_estimates'},
        );
      }
      _requireOwner(owner, current);
    }),
  );

  /// Captures the organization in the caller's segment-insert transaction.
  /// Parents provide membership to independently recorded child work.
  Future<void> captureOrganization(
    String segmentId,
    WorkTarget target,
    String owner,
    int now, {
    int revision = 0,
    String? reason,
  }) async {
    final row = await access.sql
        .select(
          '''
      SELECT t.id,p.id AS project_id,p.title AS project_title,
        c.id AS category_id,c.title AS category_title
      FROM tasks t
      LEFT JOIN projects p ON p.id=t.project_id AND p.owner_id=t.owner_id
      LEFT JOIN categories c ON c.id=t.category_id AND c.owner_id=t.owner_id
      WHERE t.owner_id=? AND t.id=coalesce(?,(
        SELECT task_id FROM subtasks WHERE id=? AND owner_id=?))
      ''',
          [owner, ...access.columns(target), owner],
        )
        .getSingle();
    final tags = await access.sql
        .select(
          '''
      SELECT tag.id,tag.title FROM task_tags tt JOIN tags tag
        ON tag.id=tt.tag_id AND tag.owner_id=tt.owner_id
      WHERE tt.task_id=? AND tt.owner_id=? ORDER BY tag.id
      ''',
          [row.read<String>('id'), owner],
        )
        .get();
    await access.sql.write(
      '''
      INSERT INTO time_organization_attributions
        (segment_id,revision,captured_at_ms,project_id,project_title,category_id,category_title,tags_json,reason)
      VALUES (?,?,?,?,?,?,?,?,?)
      ''',
      [
        segmentId,
        revision,
        now,
        for (final name in const [
          'project_id',
          'project_title',
          'category_id',
          'category_title',
        ])
          row.readNullable<String>(name),
        jsonEncode([
          for (final tag in tags)
            [tag.read<String>('id'), tag.read<String>('title')],
        ]),
        reason,
      ],
      {'time_organization_attributions'},
    );
  }

  /// Materializes the immutable audit record read in the history transaction.
  TimeOrganizationAttribution organization(QueryRow row) {
    /// A nullable ID denotes a known unassigned dimension in this snapshot.
    RecordedOrganization? label(String kind) {
      final id = row.readNullable<String>('${kind}_id');
      return id == null
          ? null
          : (id: id, title: row.read<String>('${kind}_title'));
    }

    final tags = jsonDecode(row.read<String>('tags_json')) as List<Object?>;
    return TimeOrganizationAttribution(
      revision: row.read<int>('revision'),
      capturedAt: access.instant(row.read<int>('captured_at_ms')),
      project: label('project'),
      category: label('category'),
      tags: tags.map((tag) {
        final words = tag as List<Object?>;
        return (id: words[0] as String, title: words[1] as String);
      }),
      reason: row.readNullable<String>('reason'),
    );
  }

  /// Applies a deliberate organization correction without touching any time
  /// segment, occurrence linkage, goal binding, or existing attribution row.
  @override
  EResultFuture<void> reassociateTime(
    String segmentId, {
    required String owner,
    required int expectedRevision,
    required String reason,
    required bool Function() current,
  }) => access.sql.attempt(
    () => access.sql.transaction(() async {
      _requireOwner(owner, current);
      final rationale = reason.trim();
      if (rationale.isEmpty || rationale.length > 500) {
        throw ArgumentError('Enter an attribution correction reason.');
      }
      final row = await access.sql
          .select(
            '''
      SELECT s.task_id,s.subtask_id,
        (SELECT coalesce(max(revision),0) FROM time_organization_attributions
         WHERE segment_id=e.id) AS revision
      FROM time_segments e JOIN time_sessions s ON s.id=e.session_id AND s.owner_id=e.owner_id
      WHERE e.id=? AND e.owner_id=? AND e.ended_at_ms IS NOT NULL AND s.state='stopped'
        AND (s.task_id IS NOT NULL OR s.subtask_id IS NOT NULL)
      ''',
            [segmentId, owner],
          )
          .getSingleOrNull();
      if (row == null || row.read<int>('revision') != expectedRevision) {
        throw StateError('The record or attribution changed. Review it again.');
      }
      await captureOrganization(
        segmentId,
        access.target(row),
        owner,
        access.now,
        revision: expectedRevision + 1,
        reason: rationale,
      );
      _requireOwner(owner, current);
    }),
  );

  /// Rejects a stale route or intervening owner change before publishing.
  void _requireOwner(String owner, bool Function() current) {
    if (!current() || owner != access.owner) {
      throw StateError('The workspace changed.');
    }
  }
}
