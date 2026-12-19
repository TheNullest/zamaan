// Owns schema v13 and startup-only transactional migration from v1-v12 layouts. Unknown
// versions fail without resetting data; relationship checks precede commit.
//
import 'package:drift/drift.dart';

part 'zamaan_database.g.dart';

/// Owns the local SQLite schema. Feature repositories own business operations.
///
/// Accepting an executor keeps platform access and test storage explicit. The
/// composition root owns this instance and must await [close] when disposing it.
@DriftDatabase(include: {'schema.drift'})
class ZamaanDatabase extends _$ZamaanDatabase {
  /// Creates ZamaanDatabase from its explicit dependencies and values.
  ZamaanDatabase(super.executor);

  /// Current schema revision; upgrades require explicit fixture-tested migration paths.
  @override
  int get schemaVersion => 13;

  /// Creates fresh storage or transactionally upgrades supported versions. Unknown
  /// versions fail without resetting data.
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    // Future upgrades must have an explicit, fixture-tested migration. Never
    // rebuild an unknown schema by deleting a user's local database.
    onUpgrade: (migrator, from, to) async {
      if (from < 1 || from > 12 || to != 13) {
        throw StateError('No migration from schema $from to $to.');
      }
      const versionOne = {
        'local_profiles',
        'local_profile_selection',
        'projects',
        'categories',
        'tags',
        'tasks',
        'subtasks',
        'task_tags',
        'tasks_owner_project',
        'tasks_owner_category',
        'tasks_owner_status',
        'subtasks_owner_parent',
        'task_tags_owner_tag',
      };
      // Rebuilding schedules and sessions must not invoke foreign-key actions on
      // their dependent historical records. Disable enforcement outside the
      // transaction, validate all references before commit, and restore it even
      // when migration fails. No application services exist during this window.
      await customStatement('PRAGMA foreign_keys = OFF');
      try {
        await transaction(() async {
          if (from == 1) {
            for (final entity in allSchemaEntities) {
              if (!versionOne.contains(entity.entityName)) {
                await migrator.create(entity);
              }
            }
          } else if (from < 4) {
            if (from == 2) {
              await migrator.alterTable(TableMigration(timeSessions));
            }
            await _upgradeSchedules(migrator);
          } else if (from < 6) {
            if (from == 4) {
              // Preserve the reviewed v5 restore-token migration unchanged.
              await migrator.addColumn(
                scheduledOccurrences,
                scheduledOccurrences.restoredExceptionVersion,
              );
            }
            // Uncommitted v5 builds may already have local SQLite data. A
            // versioned additive upgrade avoids changing their schema in place
            // without a migration. Do not infer prior historical boundaries.
            await migrator.addColumn(
              scheduleSegments,
              scheduleSegments.historical,
            );
            await migrator.addColumn(
              scheduleSegments,
              scheduleSegments.historicalDeviceZone,
            );
          }
          // v1 creates the full current schema above. Other supported versions
          // add only the binding table; old activity is never assigned a target.
          if (from != 1 && from < 7) {
            final collision = await customSelect(
              "SELECT name FROM sqlite_master WHERE name='occurrence_goal_bindings'",
            ).get();
            if (collision.isNotEmpty) {
              throw StateError(
                'Existing schema conflicts with the v7 goal migration.',
              );
            }
            await migrator.createTable(occurrenceGoalBindings);
          }
          if (from != 1 && from < 8) await _addReminders(migrator);
          if (from != 1 && from < 9) await _addDeadlines(migrator);
          if (from != 1 && from < 10) await _addClockEvents(migrator);
          if (from != 1 && from < 11) {
            // Add empty tables. Old status is sufficient to block execution,
            // but there is no evidence for inferring estimates or attribution.
            await migrator.createTable(scheduleLifecycleCutoffs);
            await migrator.createTable(workEffortEstimates);
            await migrator.createTable(timeOrganizationAttributions);
          }
          if (from != 1 && from < 12) {
            // Earlier layouts contain no evidence of an archive decision.
            final archive = await customSelect(
              "SELECT name FROM sqlite_master WHERE name='subtask_archives'",
            ).get();
            if (archive.isNotEmpty) {
              throw StateError(
                'Existing schema conflicts with subtask archives.',
              );
            }
            await migrator.createTable(subtaskArchives);
          }
          if (from != 1) {
            // Preserve legacy current estimates and avoid inventing effective
            // dates. The first changed save records the undated prior value.
            // An unexpected existing object must not be silently adopted as a
            // revision log. Reject it inside the same migration transaction so
            // earlier additive changes (including v12 archives) roll back.
            final revisionCollision = await customSelect(
              "SELECT name FROM sqlite_master WHERE name='work_effort_revisions'",
            ).get();
            if (revisionCollision.isNotEmpty) {
              throw StateError(
                'Existing schema conflicts with the v13 effort migration.',
              );
            }
            await migrator.createTable(workEffortRevisions);
          }
          if ((await customSelect(
            'PRAGMA foreign_key_check',
          ).get()).isNotEmpty) {
            throw StateError(
              'Existing data violates relationship integrity; no migration was committed.',
            );
          }
        });
      } finally {
        await customStatement('PRAGMA foreign_keys = ON');
      }
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      final enabled = await customSelect('PRAGMA foreign_keys').getSingle();
      if (enabled.read<int>('foreign_keys') != 1) {
        throw StateError('This database connection must enforce foreign keys.');
      }
    },
  );

  /// Adds only empty clock evidence; existing segments and their accounting are unchanged.
  /// Unexpected schema objects abort the startup migration rather than being reused.
  Future<void> _addClockEvents(Migrator migrator) async {
    final collisions = await customSelect(
      "SELECT name FROM sqlite_master WHERE name IN ('timer_clock_events', "
      "'one_pending_clock_review', 'one_clock_reconstruction', 'clock_events_by_segment')",
    ).get();
    if (collisions.isNotEmpty) {
      throw StateError(
        'Existing schema conflicts with the v10 clock migration.',
      );
    }
    await migrator.createTable(timerClockEvents);
    await migrator.createIndex(onePendingClockReview);
    await migrator.createIndex(oneClockReconstruction);
    await migrator.createIndex(clockEventsBySegment);
  }

  /// Adds the independent v9 deadline table with no inferred legacy deadlines.
  /// Unexpected objects cause the enclosing migration transaction to roll back.
  Future<void> _addDeadlines(Migrator migrator) async {
    final collisions = await customSelect(
      "SELECT name FROM sqlite_master WHERE name='work_deadlines'",
    ).get();
    if (collisions.isNotEmpty) {
      throw StateError(
        'Existing schema conflicts with the v9 deadline migration.',
      );
    }
    await migrator.createTable(workDeadlines);
  }

  /// Adds empty portable intent and device-journal tables inside the startup
  /// transaction. Rejects unexpected objects so a conflict rolls back v8 DDL.
  Future<void> _addReminders(Migrator migrator) async {
    final collisions = await customSelect(
      "SELECT name FROM sqlite_master WHERE name IN ('reminder_schedule_settings', "
      "'reminder_occurrence_settings', 'device_reminder_requests', 'device_reminders_with_effect')",
    ).get();
    if (collisions.isNotEmpty) {
      throw StateError(
        'Existing schema conflicts with the v8 reminder migration.',
      );
    }
    await migrator.createTable(reminderScheduleSettings);
    await migrator.createTable(reminderOccurrenceSettings);
    await migrator.createTable(deviceReminderRequests);
    await migrator.createIndex(deviceRemindersWithEffect);
  }

  /// Copies every v2/v3 revision and occurrence into the current constrained
  /// tables via the v4 scheduling conversion.
  /// Runs inside the startup transaction with foreign keys disabled; the caller
  /// validates them before commit. No original slot or segment is fabricated.
  Future<void> _upgradeSchedules(Migrator migrator) async {
    const countsSql = '''
      SELECT (SELECT count(*) FROM schedule_revisions) AS revisions,
             (SELECT count(*) FROM scheduled_occurrences) AS occurrences''';
    final before = await customSelect(countsSql).getSingle();
    // Drift copies old columns verbatim, omitting only the listed additions.
    // The new shape defaults to legacy; all unknown coordinates remain null.
    await migrator.alterTable(
      TableMigration(
        scheduleRevisions,
        newColumns: [
          scheduleRevisions.shape,
          scheduleRevisions.endMinute,
          scheduleRevisions.endDayOffset,
          scheduleRevisions.inclusiveEndDate,
        ],
      ),
    );
    await migrator.alterTable(
      TableMigration(
        scheduledOccurrences,
        newColumns: [
          scheduledOccurrences.originRevision,
          scheduledOccurrences.originalSlot,
          scheduledOccurrences.shape,
          scheduledOccurrences.civilDay,
          scheduledOccurrences.retired,
          scheduledOccurrences.retained,
          scheduledOccurrences.restoredExceptionVersion,
        ],
      ),
    );
    final after = await customSelect(countsSql).getSingle();
    if (before.read<int>('revisions') != after.read<int>('revisions') ||
        before.read<int>('occurrences') != after.read<int>('occurrences')) {
      throw StateError('Schedule migration did not preserve all records.');
    }
    // Drift uses CREATE IF NOT EXISTS for these tables. Refuse an unexpected
    // object with a v4 name rather than accepting an unrelated shape silently.
    final collisions = await customSelect(
      "SELECT name FROM sqlite_master WHERE name IN ('schedule_segments', "
      "'schedule_exceptions', 'occurrences_owner_civil', "
      "'progress_occurrence_history', 'sessions_occurrence_history')",
    ).get();
    if (collisions.isNotEmpty) {
      throw StateError(
        'Existing schema conflicts with the v4 scheduling migration.',
      );
    }
    await migrator.createTable(scheduleSegments);
    await migrator.createTable(scheduleExceptions);
    await migrator.createIndex(occurrencesOwnerCivil);
    await migrator.createIndex(progressOccurrenceHistory);
    await migrator.createIndex(sessionsOccurrenceHistory);
  }

  /// Opens and validates the connection before application services are exposed.
  Future<void> initialize() async {
    await customSelect('SELECT 1').getSingle();
  }
}
