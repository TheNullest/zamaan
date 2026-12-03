import 'package:dartz/dartz.dart';
import 'package:drift/drift.dart';
// The transported exception is public; only Drift's wire protocol is experimental.
// ignore: experimental_member_use
import 'package:drift/remote.dart' show DriftRemoteException;
import 'package:sqlite3/common.dart' show SqliteException;
import 'package:zamaan/core/error/exceptions/local_exception.dart';
import 'package:zamaan/core/utils/typedef.dart';

import 'zamaan_database.dart';

/// Shared SQL mechanics only; feature repositories enforce business behavior.
class SqlStore {
  SqlStore(this.database);
  final ZamaanDatabase database;

  Variable<Object> _variable(Object? value) => switch (value) {
    String v => Variable<String>(v),
    int v => Variable<int>(v),
    bool v => Variable<bool>(v),
    null => const Variable<String>(null),
    _ => throw ArgumentError('Unsupported database parameter'),
  };

  Selectable<QueryRow> select(
    String sql, [
    List<Object?> args = const [],
    Set<String> tables = const {},
  ]) => database.customSelect(
    sql,
    variables: args.map(_variable).toList(),
    readsFrom: database.allTables
        .where((t) => tables.contains(t.actualTableName))
        .toSet(),
  );

  Future<int> write(String sql, List<Object?> args, Set<String> tables) =>
      database.customUpdate(
        sql,
        variables: args.map(_variable).toList(),
        updates: database.allTables
            .where((t) => tables.contains(t.actualTableName))
            .toSet(),
      );

  Future<T> transaction<T>(Future<T> Function() action) =>
      database.transaction(action);

  EResultFuture<T> attempt<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } catch (error, stack) {
      Object cause = error;
      while (cause is DriftRemoteException) {
        cause = cause.remoteCause;
      }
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
