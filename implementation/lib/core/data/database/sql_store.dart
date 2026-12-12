// Binds SQL values, declares reactive dependencies and converts persistence failures.
// Feature repositories own business rules and transaction boundaries.
//
import 'package:dartz/dartz.dart';
import 'package:drift/drift.dart';
// The transported exception is public; only Drift's wire protocol is experimental.
// ignore: experimental_member_use
import 'package:drift/remote.dart' show DriftRemoteException;
import 'package:sqlite3/common.dart' show SqliteException;
import 'package:zamaan/core/error/exceptions/local_exception.dart';
import 'package:zamaan/core/utils/typedef.dart';

import 'zamaan_database.dart';
import 'workspace_generation.dart';

/// Shared SQL mechanics only; feature repositories enforce business behavior.
class SqlStore {
  /// Creates SqlStore from its explicit dependencies and values.
  ///
  /// [database]: SQLite connection/schema owner; composition must await disposal.
  /// [generation] optionally admits normal workflow work for one lifetime.
  /// Maintenance and isolated staging hold their own exclusive authority.
  SqlStore(this.database, {this.generation});

  /// SQLite connection/schema owner; composition must await disposal.
  final ZamaanDatabase database;

  /// Workflow generation enforced at normal SQL and result boundaries.
  final WorkspaceGeneration? generation;

  /// Admits a complete operation, including any post-commit cache publication.
  Future<T> run<T>(Future<T> Function() action) =>
      generation?.run(action) ?? action();

  /// Binds supported scalar SQL parameters; unsupported types are rejected rather than
  /// interpolated.
  Variable<Object> _variable(Object? value) => switch (value) {
    String v => Variable<String>(v),
    int v => Variable<int>(v),
    bool v => Variable<bool>(v),
    null => const Variable<String>(null),
    _ => throw ArgumentError('Unsupported database parameter'),
  };

  /// Creates a bound SELECT with explicit reactive dependency tables. Empty dependencies
  /// are intended for one-shot reads.
  Selectable<QueryRow> select(
    String sql, [
    List<Object?> args = const [],
    Set<String> tables = const {},
  ]) {
    final query = database.customSelect(
      sql,
      variables: args.map(_variable).toList(),
      readsFrom: database.allTables
          .where((t) => tables.contains(t.actualTableName))
          .toSet(),
    );
    final owner = generation;
    return owner == null ? query : _WorkspaceQuery(query, owner);
  }

  /// Executes a bound mutation, returning affected rows. Declared updates invalidate
  /// observers after commit.
  Future<int> write(String sql, List<Object?> args, Set<String> tables) => run(
    () => database.customUpdate(
      sql,
      variables: args.map(_variable).toList(),
      updates: database.allTables
          .where((t) => tables.contains(t.actualTableName))
          .toSet(),
    ),
  );

  /// Runs asynchronous local work atomically; an escaping exception rolls included writes
  /// back.
  Future<T> transaction<T>(Future<T> Function() action) =>
      run(() => database.transaction(action));

  /// Wraps successful work in Right and failures in sanitized local results, unwrapping
  /// transported SQLite exceptions.
  EResultFuture<T> attempt<T>(Future<T> Function() action) async {
    try {
      return Right(await run(action));
    } catch (error, stack) {
      Object cause = error;
      // Background-isolate failures may be nested. Classify the actual SQLite
      // cause while keeping raw SQL/transport diagnostics out of public messages.
      while (cause is DriftRemoteException) {
        cause = cause.remoteCause;
      }
      // Feature-level typed local rejections already contain public-safe text
      // and structured context. Do not collapse them to a generic SQL failure.
      if (cause is LocalException) return Left(cause);
      final message = switch (cause) {
        SqliteException e when e.resultCode == 19 =>
          'The operation conflicts with existing records or relationships.',
        SqliteException e when e.resultCode == 5 =>
          'The database is busy. Please retry.',
        ArgumentError e => e.message.toString(),
        StateError e => e.message,
        _ => 'Local persistence failed.',
      };
      return Left(LocalException(message: message, stackTrace: stack));
    }
  }
}

/// Retains the originating generation even when a query is observed later.
final class _WorkspaceQuery<T> with Selectable<T> {
  /// Wraps Drift's [query] with the original workflow [owner].
  _WorkspaceQuery(this.query, this.owner);

  /// Bound Drift query with its original reactive dependencies.
  final Selectable<T> query;

  /// Authority for reads and observer publication.
  final WorkspaceGeneration owner;

  /// Performs the read under the originating generation.
  @override
  Future<List<T>> get() => owner.run(query.get);

  /// Stops publication after maintenance revokes the original lifetime.
  @override
  Stream<List<T>> watch() => owner.watch(query.watch());
}
