// Repository-injected base operation. Delegates storage/failures through contracts without
// resolving dependencies.
//
import 'package:zamaan/core/utils/typedef.dart';

/// Repository-injected base operation. Delegates storage/failures through contracts
/// without resolving dependencies.
abstract class UseCaseWithParams<Repo, ResultType, Params> {
  /// Creates UseCaseWithParams from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  UseCaseWithParams(Repo repository) : _repository = repository;

  /// Injected persistence contract; workflows do not resolve it globally.
  final Repo _repository;

  /// Injected repository instance; no dependency lookup occurs in this accessor.
  Repo get repository => _repository;

  /// Executes the use case through its injected contract and returns its asynchronous
  /// success/failure result.
  EResultFuture<ResultType> call(Params params);
}

/// Repository-injected base operation. Delegates storage/failures through contracts
/// without resolving dependencies.
abstract class UseCaseWithParamsAndMultipleRepos<ResultType, Params> {
  /// Executes the use case through its injected contract and returns its asynchronous
  /// success/failure result.
  EResultFuture<ResultType> call(Params params);
}

/// Repository-injected base operation. Delegates storage/failures through contracts
/// without resolving dependencies.
abstract class UseCaseWithoutParams<Repo, ResultType> {
  /// Creates UseCaseWithoutParams from its explicit dependencies and values.
  ///
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  UseCaseWithoutParams(Repo repository) : _repository = repository;

  /// Injected persistence contract; workflows do not resolve it globally.
  final Repo _repository;

  /// Injected repository instance; no dependency lookup occurs in this accessor.
  Repo get repository => _repository;

  /// Executes the use case through its injected contract and returns its asynchronous
  /// success/failure result.
  EResultFuture<ResultType> call();
}

/// Repository-injected base operation. Delegates storage/failures through contracts
/// without resolving dependencies.
abstract class UseCaseWithoutParamsWithMultipleRepos<ResultType> {
  /// Executes the use case through its injected contract and returns its asynchronous
  /// success/failure result.
  EResultFuture<ResultType> call();
}
