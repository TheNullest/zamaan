// Behavior verification for drift organization. Synthetic fixtures isolate rollback,
// mapping, integrity and lifecycle assertions from production data.
//
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/enums/enums.dart';
import 'package:zamaan/features/task_center/domain/entities/project.dart';
import 'package:zamaan/features/task_center/domain/entities/category.dart';
import 'package:zamaan/features/task_center/domain/entities/tag.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_project_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_category_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_tag_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_records.dart';

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
  // Arrange only synthetic records/connections. Assertions below exercise the
  // named success/failure scenarios; teardown must never remove live user data.
  test('organization repositories round-trip relationships and refuse destructive deletes', () async {
    final db = ZamaanDatabase(NativeDatabase.memory());
    await db.initialize();
    final sql = SqlStore(db);
    final identity = DriftLocalIdentity(sql);
    await identity.createLocalUser(
      UserEntity.createLocal(displayName: 'Local'),
    );
    final projects = DriftProjectRepository(sql, identity),
        categories = DriftCategoryRepository(sql, identity),
        tags = DriftTagRepository(sql, identity);
    final tasks = DriftTaskRepository(DriftTaskRecords(sql, identity));
    try {
      final project = ProjectEntity.create(
        userId: identity.userId,
        title: 'Project',
        colorCode: 0,
        iconCode: 1,
      );
      final category = CategoryEntity.create(
        userId: identity.userId,
        title: 'Area',
        colorCode: 0,
        iconCode: 1,
      );
      final tag = TagEntity.create(
        userId: identity.userId,
        title: 'Label',
        colorCode: 0,
        iconCode: 1,
      );
      expect((await projects.create(project)).isRight(), true);
      expect((await categories.create(category)).isRight(), true);
      expect((await tags.create(tag)).isRight(), true);
      final task = TaskEntity.create(
        userId: identity.userId,
        title: 'Task',
        colorCode: 0,
        iconCode: 1,
        priority: Priority.medium,
        categoryId: category.id,
        projectId: project.id,
        fixedTagIds: [tag.id],
        archived: false,
        taskStatus: TaskStatus.pending,
      );
      expect((await tasks.create(task)).isRight(), true);
      expect(
        (await tasks.getByProject(project.id))
            .getOrElse(() => [])
            .single
            .categoryId,
        category.id,
      );
      expect(
        (await tasks.getByTag(tag.id)).getOrElse(() => []).single.id,
        task.id,
      );
      expect((await projects.delete(project.id)).isLeft(), true);
      expect((await categories.delete(category.id)).isLeft(), true);
      expect((await tags.delete(tag.id)).isLeft(), true);
      expect(
        (await projects.update(project.copyWith(title: 'Renamed'))).isRight(),
        true,
      );
      expect(
        (await projects.getById(project.id)).getOrElse(() => null)!.title,
        'Renamed',
      );
      expect((await tasks.delete(task.id)).isRight(), true);
      expect((await projects.delete(project.id)).isRight(), true);
      expect((await categories.delete(category.id)).isRight(), true);
      expect((await tags.delete(tag.id)).isRight(), true);
    } finally {
      await identity.dispose();
      await db.close();
    }
  });
}
