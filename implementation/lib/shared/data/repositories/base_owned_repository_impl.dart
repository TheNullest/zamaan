// lib/shared/data/repositories/base_owned_repository_impl.dart

import 'package:dartz/dartz.dart';
import 'package:meta/meta.dart';

import 'package:zamaan/core/error/exceptions/custom_auth_exception.dart';
import 'package:zamaan/core/error/exceptions/failure.dart';
import 'package:zamaan/core/utils/guard_either.dart';
import 'package:zamaan/core/utils/to_failure_either.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/shared/data/datasources/local/base_local_data_source.dart';
import 'package:zamaan/shared/data/mappers/base_data_mapper.dart';
import 'package:zamaan/shared/data/models/local/bases/base_owned_local_model.dart';
import 'package:zamaan/shared/domain/entities/base_owned_entity.dart';
import 'package:zamaan/shared/domain/enums/entity_type.dart';
import 'package:zamaan/shared/domain/repositories/base_repository.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

// Local‑only implementation of [BaseRepository] for offline‑first apps where
// every record is owned by the current authenticated user.
///
/// **Offline‑first behaviour:**
/// - All operations read/write exclusively to the local database.
/// - No remote sync is attempted – this is the responsibility of a separate
///   [SyncCoordinator] to be added when remote backend is available.
///
/// **User ownership enforcement:**
/// - Every operation first obtains the current user ID from [CurrentUserProvider].
/// - All local data source calls are filtered by that `userId`.
/// - Creating/updating an entity with a mismatched `userId` fails immediately.
///
/// **Error handling:**
/// - All exceptions are converted to [Failure] using [toFailureEither].
/// - Auth failures (no current user) return a [CustomAuthException].
///
/// **Type parameters:**
/// - `Entity`: The domain entity type (must extend [BaseOwnedEntity]).
/// - `LocalModel`: The local storage model type.
///   Must extend [BaseOwnedLocalModel] and is typically a Hive-owned model.
/// - `LocalDataSource`: The local data source used to persist `LocalModel`.
///
/// **Example concrete repository:**
/// ```dart
/// class TaskRepositoryImpl extends BaseOwnedRepositoryImpl<
///     TaskEntity,
///     TaskLocalModel,
///     TaskLocalDataSource>
///     implements TaskRepository {
///   TaskRepositoryImpl({
///     required super.localDataSource,
///     required super.dataMapper,
///     required super.currentUserProvider,
///   }) : super(entityType: EntityType.task);
///
///   @override
///   EResultFuture<List<TaskEntity>> getArchived() => queryEntities(
///     (userId) => localDataSource.getArchived(userId: userId),
///     errorMessage: 'Failed to get archived tasks',
///   );
/// }
/// ```
abstract class BaseOwnedRepositoryImpl<
  Entity extends BaseOwnedEntity,
  LocalModel extends BaseOwnedLocalModel,
  LocalDataSource extends BaseLocalDataSource<LocalModel>
>
    implements BaseRepository<Entity> {
  /// Creates a local‑only owned repository.
  ///
  /// - [localDataSource]: the Hive data source for `LocalModel`.
  /// - [dataMapper]: converts between [Entity] and [LocalModel] (remote model is
  ///   unused – pass `void` or ignore the third type parameter).
  /// - [currentUserProvider]: provides the current user's ID.
  /// - [entityType]: a stable name like `'task'` or `'goal'` used in error messages.
  BaseOwnedRepositoryImpl({
    required LocalDataSource localDataSource,
    required BaseDataMapper<Entity, LocalModel, void> dataMapper,
    required CurrentUserProvider currentUserProvider,
    required EntityType entityType,
  }) : _localDataSource = localDataSource,
       _dataMapper = dataMapper,
       _currentUserProvider = currentUserProvider,
       _entityType = entityType;

  final LocalDataSource _localDataSource;
  final BaseDataMapper<Entity, LocalModel, void> _dataMapper;
  final CurrentUserProvider _currentUserProvider;
  final EntityType _entityType;

  /// Returns the [EntityType] for this repository, used in error messages.
  @protected
  EntityType get entityType => _entityType;

  /// Returns the local data source for accessing `LocalModel` data from Hive.
  @protected
  LocalDataSource get localDataSource => _localDataSource;

  /// Returns the data mapper for converting between [Entity] and [LocalModel].
  @protected
  BaseDataMapper<Entity, LocalModel, void> get dataMapper => _dataMapper;

  /// Returns the current user ID or a [CustomAuthException] if none.
  ///
  /// Internal helper used by all public methods.
  @protected
  EResult<String> currentUserId() {
    final userId = _currentUserProvider.userId;
    if (userId.isEmpty) {
      return Left(
        CustomAuthException(
          message: 'No current user available for $_entityType operations.',
          stackTrace: StackTrace.current,
        ),
      );
    }
    return Right(userId);
  }

  /// Runs [action] with the current user ID, converting thrown objects and a
  /// missing current user into a [Failure].
  ///
  /// [errorMessage] provides the context appended to unexpected failures; the
  /// entity type is appended automatically.
  @protected
  EResultFuture<T> guardWithUser<T>(
    EResultFuture<T> Function(String userId) action, {
    required String errorMessage,
  }) => guardEither<T>(
    () => currentUserId().fold((failure) async => Left(failure), action),
    customMessage: '$errorMessage $_entityType',
  );

  /// Runs the user‑scoped [query] and maps its models into domain entities.
  ///
  /// Concrete repositories use this for their entity‑specific queries, e.g.
  /// `getByTaskId` or `getByStatus`.
  @protected
  EResultFuture<List<Entity>> queryEntities(
    EResultFuture<List<LocalModel>> Function(String userId) query, {
    required String errorMessage,
  }) => guardWithUser<List<Entity>>(
    (userId) async => (await query(userId)).map(_dataMapper.toEntitiesFromLocal),
    errorMessage: errorMessage,
  );

  /// Asserts that [entity] belongs to [userId].
  ///
  /// Returns a [CustomAuthException] if the `entity.userId` does not match.
  EResult<void> _ensureOwnership(Entity entity, String userId) {
    if (entity.userId != userId) {
      return Left(
        CustomAuthException(
          message: 'Entity $_entityType does not belong to current user.',
          stackTrace: StackTrace.current,
        ),
      );
    }
    return const Right(null);
  }

  /// Asserts that every entity in [entities] belongs to [userId].
  EResult<void> _ensureOwnershipOfAll(Iterable<Entity> entities, String userId) {
    for (final entity in entities) {
      final check = _ensureOwnership(entity, userId);
      if (check.isLeft()) return check;
    }
    return const Right(null);
  }

  /// Persists [entities] with [write] after verifying they belong to [userId].
  EResultFutureVoid _writeOwned(
    List<Entity> entities,
    String userId,
    EResultFutureVoid Function(List<LocalModel> models) write,
  ) async {
    final ownership = _ensureOwnershipOfAll(entities, userId);
    if (ownership.isLeft()) {
      return ownership.fold(Left.new, (_) => const Right(null));
    }

    final localResult = await write(_dataMapper.toLocalModels(entities));
    return localResult.fold(Left.new, (_) => const Right(null));
  }

  @override
  EResultFuture<String> create(Entity entity) => guardWithUser<String>((userId) async {
    final result = await _writeOwned(
      [entity],
      userId,
      (models) => _localDataSource.create(models.single),
    );
    return result.fold(Left.new, (_) => Right(entity.id));
  }, errorMessage: 'Failed to create');

  @override
  EResultFutureVoid update(Entity entity) => guardWithUser<void>(
    (userId) => _writeOwned([entity], userId, (models) => _localDataSource.update(models.single)),
    errorMessage: 'Failed to update',
  );

  @override
  EResultFutureVoid delete(String id) => guardWithUser<void>(
    (userId) => _localDataSource.delete(id: id, userId: userId),
    errorMessage: 'Failed to delete',
  );

  @override
  EResultFuture<List<Entity>> get() => queryEntities(
    (userId) => _localDataSource.get(userId: userId),
    errorMessage: 'Failed to get list of',
  );

  @override
  EResultFuture<Entity?> getById(String id) => guardWithUser<Entity?>(
    (userId) async => (await _localDataSource.getById(
      id: id,
      userId: userId,
    )).map((model) => model == null ? null : _dataMapper.toEntityFromLocal(model)),
    errorMessage: 'Failed to get by ID',
  );

  @override
  EResultFuture<List<Entity>> getByIds(List<String> ids) => queryEntities(
    (userId) => _localDataSource.getByIds(ids: ids, userId: userId),
    errorMessage: 'Failed to get by IDs',
  );

  @override
  EResultFutureVoid deleteBatch(List<String> ids) => guardWithUser<void>(
    (userId) => _localDataSource.deleteBatch(ids: ids, userId: userId),
    errorMessage: 'Failed to delete batch of',
  );

  @override
  EResultFutureVoid createBatch(List<Entity> entities) => guardWithUser<void>(
    (userId) => _writeOwned(entities, userId, _localDataSource.createBatch),
    errorMessage: 'Failed to create batch of',
  );

  @override
  EResultFutureVoid updateBatch(List<Entity> entities) => guardWithUser<void>(
    (userId) => _writeOwned(entities, userId, _localDataSource.updateBatch),
    errorMessage: 'Failed to update batch of',
  );

  @override
  EResultFuture<bool> exists(String id) => guardWithUser<bool>(
    (userId) => _localDataSource.exists(id: id, userId: userId),
    errorMessage: 'Failed to check existence of',
  );
}
