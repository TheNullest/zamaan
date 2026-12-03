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
      expect(
        (await tasks.save(persisted.copyWith(title: 'Edit'), [
          children.single.copyWith(title: ''),
        ])).isLeft(),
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
