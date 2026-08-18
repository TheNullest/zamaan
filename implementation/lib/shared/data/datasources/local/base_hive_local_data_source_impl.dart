// lib/shared/data/datasources/base_hive_local_data_source_impl.dart
import 'package:hive_ce/hive.dart';
import 'package:meta/meta.dart';
import 'package:zamaan/core/utils/guard_either.dart';
import 'package:zamaan/core/utils/to_failure_either.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/shared/data/datasources/local/base_local_data_source.dart';
import 'package:zamaan/shared/data/models/local/bases/hive/base_hive_owned_model.dart';

/// Base Hive implementation of [BaseLocalDataSource].
///
/// Provides a reusable local persistence layer for Hive-backed models that
/// extend [BaseHiveOwnedModel]. It is intended for local-first data sources
/// where Hive is the source of truth for on-device state and every operation
/// is modeled as an explicit result.
///
/// This implementation enforces per-user isolation by validating the
/// model's [BaseHiveOwnedModel.ownerId] whenever it reads or removes records.
/// The `get`, `getById`, `getByIds`, `delete`, `deleteBatch`, and `exists`
/// methods all verify that returned or deleted models belong to the provided
/// [userId].
///
/// The Hive [Box] is keyed by model ID, and insert/update operations are
/// performed with `put`/`putAll`. The `create`, `update`, and `upsertBatch`
/// implementations all delegate to Hive's put semantics, so they behave as upserts
/// at the storage layer. This is a deliberate simplification for local cache
/// persistence.
///
/// Exceptions thrown by Hive are caught and converted through [toFailureEither]
/// into the error side of an [EResultFuture], allowing caller code to handle
/// storage failures without relying on exceptions.
///
/// Subclasses implementing entity-specific queries should build them on
/// [queryOwned] so owner filtering and failure conversion stay in one place:
/// ```dart
/// @override
/// EResultFuture<List<SubTaskHiveModel>> getByTaskId({
///   required String taskId,
///   required String userId,
/// }) => queryOwned(userId: userId, where: (model) => model.taskId == taskId);
/// ```
abstract class BaseHiveLocalDataSourceImpl<Model extends BaseHiveOwnedModel>
    implements BaseLocalDataSource<Model> {
  final Box<Model> box;

  /// Creates a Hive-backed local data source using the provided [box].
  ///
  /// The [box] must store models of type [Model] and is used for all persistence
  /// operations in this data source.
  BaseHiveLocalDataSourceImpl({required this.box});

  /// Returns every model owned by [userId], optionally narrowed by [where].
  @protected
  EResultFuture<List<Model>> queryOwned({
    required String userId,
    bool Function(Model model)? where,
  }) => guardValue(
    () => box.values
        .where((model) => model.ownerId == userId && (where?.call(model) ?? true))
        .toList(),
  );

  /// Returns the model stored under [id] when it is owned by [userId].
  Model? _ownedById({required String id, required String userId}) {
    final model = box.get(id);
    return model != null && model.ownerId == userId ? model : null;
  }

  @override
  EResultFuture<List<Model>> get({required String userId}) => queryOwned(userId: userId);

  @override
  EResultFuture<Model?> getById({required String id, required String userId}) =>
      guardValue(() => _ownedById(id: id, userId: userId));

  @override
  EResultFuture<List<Model>> getByIds({required List<String> ids, required String userId}) =>
      guardValue(
        () => ids.map((id) => _ownedById(id: id, userId: userId)).whereType<Model>().toList(),
      );

  @override
  EResultFutureVoid create(Model model) => guardValue(() => box.put(model.id, model));

  @override
  EResultFutureVoid createBatch(List<Model> models) =>
      guardValue(() => box.putAll({for (final model in models) model.id: model}));

  @override
  EResultFutureVoid update(Model model) => create(model);

  @override
  EResultFutureVoid updateBatch(List<Model> models) => createBatch(models);

  @override
  EResultFutureVoid delete({required String id, required String userId}) =>
      deleteBatch(ids: [id], userId: userId);

  @override
  EResultFutureVoid deleteBatch({required List<String> ids, required String userId}) => guardValue(
    () => box.deleteAll(ids.where((id) => _ownedById(id: id, userId: userId) != null)),
  );

  @override
  EResultFutureVoid upsertBatch(List<Model> models) => createBatch(models);

  @override
  EResultFuture<bool> exists({required String id, required String userId}) =>
      guardValue(() => _ownedById(id: id, userId: userId) != null);
}
