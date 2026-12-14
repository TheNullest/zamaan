// Behavior verification for drift task repository. Synthetic fixtures isolate rollback,
// mapping, integrity and lifecycle assertions from production data.
//
import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/enums/enums.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_records.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_subtask_repository.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
  // Arrange only synthetic records/connections. Assertions below exercise the
  // named success/failure scenarios; teardown must never remove live user data.
  late ZamaanDatabase db;
  late DriftLocalIdentity identity;
  late DriftTaskRepository tasks;
  late DriftSubtaskRepository subs;
  setUp(() async {
    db = ZamaanDatabase(NativeDatabase.memory());
    await db.initialize();
    identity = DriftLocalIdentity(SqlStore(db));
    await identity.load();
    expect(
      (await identity.createLocalUser(
        UserEntity.createLocal(displayName: 'Local'),
      )).isRight(),
      true,
    );
    final records = DriftTaskRecords(SqlStore(db), identity);
    tasks = DriftTaskRepository(records);
    subs = DriftSubtaskRepository(records);
  });
  tearDown(() async {
    await identity.dispose();
    await db.close();
  });

  /// Computes draft from the supplied inputs using the explicit implementation below. No
  /// persistence action is implied beyond the explicit body.
  TaskEntity draft() => TaskEntity.create(
    userId: identity.userId,
    title: 'Read',
    colorCode: 0,
    iconCode: 1,
    priority: Priority.medium,
    categoryId: null,
    fixedTagIds: [],
    archived: false,
    taskStatus: TaskStatus.pending,
  );
  test(
    'identity persistence updates cache and stream only after success',
    () async {
      final next = identity.userChanges.first;
      final user = identity.currentUser!.copyWith(displayName: 'Updated');
      expect((await identity.updateUserProfile(user)).isRight(), true);
      expect((await next)!.displayName, 'Updated');
      await identity.load();
      expect(identity.currentUser!.displayName, 'Updated');
      expect(
        (await identity.updateUserProfile(user.copyWith(id: 'other'))).isLeft(),
        true,
      );
      expect(identity.currentUser!.id, user.id);
    },
  );
  test(
    'draft identity survives edits and persisted entities are not new',
    () async {
      final task = draft().copyWith(title: 'Changed');
      expect(task.isNew, true);
      expect((await tasks.create(task)).isRight(), true);
      final stored = (await tasks.getById(task.id)).getOrElse(() => null)!;
      expect(stored.isNew, false);
      expect(stored.title, 'Changed');
      expect((await tasks.create(task)).isLeft(), true);
    },
  );
  test(
    'editor rollback preserves task and children when a child is invalid',
    () async {
      final task = draft();
      final child = SubtaskEntity.create(
        userId: identity.userId,
        taskId: task.id,
        title: '',
        priority: Priority.low,
        status: TaskStatus.pending,
        totalSpentTime: Duration.zero,
      );
      expect((await tasks.save(task, [child])).isLeft(), true);
      expect((await tasks.get()).getOrElse(() => []), isEmpty);
      expect(
        (await tasks.save(task, [child.copyWith(title: 'Child')])).isRight(),
        true,
      );
      final persisted = (await tasks.getById(task.id)).getOrElse(() => null)!;
      final children = (await subs.getByTaskId(task.id)).getOrElse(() => []);
      expect(children.single.isNew, false);
      final baseline = (await tasks.loadDraft(persisted.id))
          .getOrElse(() => throw StateError('Could not load baseline'));
      expect(
        (await tasks.saveChecked(persisted.copyWith(title: 'Edit'), [
          children.single.copyWith(title: ''),
        ], expected: baseline)).isLeft(),
        true,
      );
      expect(
        (await tasks.getById(task.id)).getOrElse(() => null)!.title,
        'Read',
      );
      expect(
        (await subs.getByTaskId(task.id)).getOrElse(() => []).single.title,
        'Child',
      );
    },
  );
  // A stale task draft must neither overwrite newer completion nor delete an
  // independently inserted unreferenced child. Both changes remain committed.
  test(
    'checked save rejects stale metadata and child membership atomically',
    () async {
      final task = draft();
      expect((await tasks.save(task, [])).isRight(), isTrue);
      final baseline = (await tasks.loadDraft(task.id))
          .getOrElse(() => throw StateError('Could not load baseline'));
      final child = SubtaskEntity.create(
        userId: identity.userId,
        taskId: task.id,
        title: 'Added elsewhere',
        priority: Priority.medium,
        status: TaskStatus.pending,
        totalSpentTime: Duration.zero,
      );
      expect((await subs.create(child)).isRight(), isTrue);
      expect(
        (await tasks.update(
          baseline.task.copyWith(taskStatus: TaskStatus.done),
        )).isRight(),
        isTrue,
      );
      expect(
        (await tasks.saveChecked(
          baseline.task.copyWith(title: 'Stale'),
          [],
          expected: baseline,
        )).isLeft(),
        isTrue,
      );
      expect((await tasks.save(baseline.task, [])).isLeft(), isTrue);
      final stored = (await tasks.loadDraft(task.id))
          .getOrElse(() => throw StateError('Could not reload task'));
      expect(stored.task.title, 'Read');
      expect(stored.task.taskStatus, TaskStatus.done);
      expect(stored.subtasks.single.id, child.id);
    },
  );

  // A checked child status change is independent of the parent. Explicit
  // reopening keeps the same identities and normal completion queries agree.
  test(
    'complete and reopen exact task and child through checked save',
    () async {
      final task = draft();
      final child = SubtaskEntity.create(
        userId: identity.userId,
        taskId: task.id,
        title: 'Child',
        priority: Priority.medium,
        status: TaskStatus.pending,
        totalSpentTime: Duration.zero,
      );
      expect((await tasks.save(task, [child])).isRight(), isTrue);
      final first = (await tasks.loadDraft(task.id))
          .getOrElse(() => throw StateError('Could not load baseline'));
      expect(
        (await tasks.saveChecked(first.task, [
          first.subtasks.single.copyWith(status: TaskStatus.done),
        ], expected: first)).isRight(),
        isTrue,
      );
      final second = (await tasks.loadDraft(task.id))
          .getOrElse(() => throw StateError('Could not load baseline'));
      expect(second.task.taskStatus, TaskStatus.pending);
      expect(second.subtasks.single.status, TaskStatus.done);
      expect(
        (await tasks.saveChecked(
          second.task.copyWith(taskStatus: TaskStatus.done),
          [second.subtasks.single.copyWith(status: TaskStatus.pending)],
          expected: second,
        )).isRight(),
        isTrue,
      );
      final third = (await tasks.loadDraft(task.id))
          .getOrElse(() => throw StateError('Could not load baseline'));
      expect(third.task.taskStatus, TaskStatus.done);
      expect(third.subtasks.single.status, TaskStatus.pending);
      expect(third.subtasks.single.id, child.id);
      expect(
        (await tasks.saveChecked(
          third.task.copyWith(taskStatus: TaskStatus.pending),
          third.subtasks,
          expected: third,
        )).isRight(),
        isTrue,
      );
      expect((await tasks.getCompletedTasks()).getOrElse(() => []), isEmpty);
    },
  );

  // Historic late completion is still completion; no migration is required.
  test(
    'late completion is included consistently in task and child queries',
    () async {
      final task = draft().copyWith(taskStatus: TaskStatus.doneLate);
      final child = SubtaskEntity.create(
        userId: identity.userId,
        taskId: task.id,
        title: 'Late child',
        priority: Priority.medium,
        status: TaskStatus.doneLate,
        totalSpentTime: Duration.zero,
      );
      expect((await tasks.save(task, [child])).isRight(), isTrue);
      expect(TaskStatus.doneLate.isCompleted, isTrue);
      expect(TaskStatus.doneLate.isFinalized, isTrue);
      expect(
        (await tasks.getCompletedTasks()).getOrElse(() => []).single.id,
        task.id,
      );
      expect(
        (await subs.getCompletedsubtasks()).getOrElse(() => []).single.id,
        child.id,
      );
    },
  );

  // A route that loses authority at the final transaction check must not
  // leave the earlier task mutation or child insertion behind.
  test('revocation before commit rolls back the complete draft', () async {
    final task = draft();
    expect((await tasks.save(task, [])).isRight(), isTrue);
    final baseline = (await tasks.loadDraft(task.id))
        .getOrElse(() => throw StateError('Could not load baseline'));
    var checks = 0;
    final child = SubtaskEntity.create(
      userId: identity.userId,
      taskId: task.id,
      title: 'Never committed',
      priority: Priority.medium,
      status: TaskStatus.pending,
      totalSpentTime: Duration.zero,
    );
    expect(
      (await tasks.saveChecked(
        baseline.task.copyWith(title: 'Revoked'),
        [child],
        expected: baseline,
        current: () => ++checks < 3,
      )).isLeft(),
      isTrue,
    );
    final stored = (await tasks.loadDraft(task.id))
        .getOrElse(() => throw StateError('Could not load baseline'));
    expect(stored.task.title, 'Read');
    expect(stored.subtasks, isEmpty);
  });

  // Recording time while an editor is open does not change its editable
  // metadata baseline. Removing the newly referenced child still fails atomically.
  test(
    'recorded time does not conflict but protected child removal rolls back',
    () async {
      final task = draft();
      final child = SubtaskEntity.create(
        userId: identity.userId,
        taskId: task.id,
        title: 'Child with history',
        priority: Priority.medium,
        status: TaskStatus.pending,
        totalSpentTime: Duration.zero,
      );
      expect((await tasks.save(task, [child])).isRight(), isTrue);
      final baseline = (await tasks.loadDraft(task.id))
          .getOrElse(() => throw StateError('Could not load baseline'));
      // Synthetic closed manual interval; no running timer or real user data.
      await db.customStatement(
        "INSERT INTO time_sessions(id,owner_id,task_id,subtask_id,occurrence_id,state,source,created_at_ms) VALUES ('history',?,NULL,?,NULL,'stopped','manual',0)",
        [identity.userId, child.id],
      );
      await db.customStatement(
        "INSERT INTO time_segments(id,owner_id,session_id,started_at_ms,ended_at_ms) VALUES ('segment',?,'history',0,60000)",
        [identity.userId],
      );
      expect(
        (await tasks.saveChecked(
          baseline.task.copyWith(title: 'New title'),
          baseline.subtasks,
          expected: baseline,
        )).isRight(),
        isTrue,
      );
      final observed = (await tasks.loadDraft(task.id))
          .getOrElse(() => throw StateError('Could not load baseline'));
      expect(
        observed.subtasks.single.totalSpentTime,
        const Duration(minutes: 1),
      );
      expect(
        (await tasks.saveChecked(
          observed.task.copyWith(title: 'Must roll back'),
          [],
          expected: observed,
        )).isLeft(),
        isTrue,
      );
      final finalState = (await tasks.loadDraft(task.id))
          .getOrElse(() => throw StateError('Could not load final state'));
      expect(finalState.task.title, 'New title');
      expect(finalState.subtasks.single.id, child.id);
      expect(
        finalState.subtasks.single.totalSpentTime,
        const Duration(minutes: 1),
      );
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    },
  );

  // Isolate child-set conflicts from parent metadata conflicts so neither
  // detection path can be accidentally removed while the other still passes.
  test('checked save rejects a child-only membership change', () async {
    final task = draft();
    expect((await tasks.save(task, [])).isRight(), isTrue);
    final baseline = (await tasks.loadDraft(task.id))
        .getOrElse(() => throw StateError('Could not load baseline'));
    final child = SubtaskEntity.create(
      userId: identity.userId,
      taskId: task.id,
      title: 'Independent addition',
      priority: Priority.medium,
      status: TaskStatus.pending,
      totalSpentTime: Duration.zero,
    );
    expect((await subs.create(child)).isRight(), isTrue);
    expect(
      (await tasks.saveChecked(
        baseline.task.copyWith(title: 'Old draft'),
        [],
        expected: baseline,
      )).isLeft(),
      isTrue,
    );
    expect(
      (await subs.getByTaskId(task.id)).getOrElse(() => []).single.id,
      child.id,
    );
    expect((await tasks.getById(task.id)).getOrElse(() => null)!.title, 'Read');
  });

  test('observable records reflect committed edits and removals', () async {
    final events = StreamIterator(tasks.watchTasks());
    addTearDown(events.cancel);
    expect(await events.moveNext(), true);
    expect(events.current, isEmpty);
    final task = draft();
    expect((await tasks.create(task)).isRight(), true);
    expect(await events.moveNext(), true);
    expect(events.current.single.id, task.id);
    final stored = events.current.single;
    expect(
      (await tasks.update(stored.copyWith(title: 'New title'))).isRight(),
      true,
    );
    expect(await events.moveNext(), true);
    expect(events.current.single.title, 'New title');
    expect((await tasks.delete(task.id)).isRight(), true);
    expect(await events.moveNext(), true);
    expect(events.current, isEmpty);
  });
  test(
    'missing updates, foreign owners and multiple categories fail explicitly',
    () async {
      final task = draft();
      expect((await tasks.update(task)).isLeft(), true);
      expect(
        (await tasks.create(task.copyWith(userId: 'other'))).isLeft(),
        true,
      );
      expect(
        (await tasks.create(task.copyWith(categoryId: 'missing'))).isLeft(),
        true,
      );
      expect((await tasks.get()).getOrElse(() => []), isEmpty);
    },
  );
}
