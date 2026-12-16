part of 'recovery_engine.dart';

/// Immutable portable row in the owning section's fixed column order.
typedef _Row = List<Object?>;

/// A schema-owned scalar descriptor decoded from the literal v8 manifest.
final class _Column {
  /// Reads the name and type flags from a trusted manifest entry.
  _Column(String spec)
    : name = spec.replaceAll(RegExp(r'[#?]'), ''),
      integer = spec.contains('#'),
      nullable = spec.endsWith('?');

  /// Trusted SQL identifier.
  final String name;

  /// SQLite INTEGER rather than UTF-8 TEXT.
  final bool integer;

  /// Whether this individual scalar may be null.
  final bool nullable;
}

/// Uses a fixed v8 table, scalar schema and primary-key order for both paths.
final class _Section {
  /// Creates a mapping from trusted schema text.
  _Section(this.name, this.key, String fields)
    : columns = fields.split(' ').map(_Column.new).toList(growable: false);

  /// Trusted SQL table and authenticated section label.
  final String name;

  /// Stable SQLite primary-key ordering.
  final String key;

  /// Positional column schema used for reading and bound writes.
  final List<_Column> columns;

  /// Gets a column position for trusted dependency and validation code.
  int index(String name) => columns.indexWhere((column) => column.name == name);

  /// Validates storage shape and consumes the shared capture budget. Dates and
  /// relationships are checked separately against the complete staged graph.
  _Row check(List<Object?> values, _CaptureBudget budget) {
    budget.row();
    if (values.length != columns.length) {
      throw const _Rejected(RecoveryStatus.invalidBackup);
    }
    for (var i = 0; i < columns.length; i++) {
      final column = columns[i];
      final value = values[i];
      if (value == null
          ? !column.nullable
          : (column.integer ? value is! int : value is! String)) {
        throw const _Rejected(RecoveryStatus.invalidBackup);
      }
      if (value is String) budget.text(value);
      if (value is int &&
          column.name.endsWith('_ms') &&
          !_validTimestamp(value)) {
        throw const _Rejected(RecoveryStatus.invalidBackup);
      }
    }
    return List.unmodifiable(values);
  }

  /// Bound insert whose column names and placeholder count come from v8.
  String get insert =>
      'INSERT INTO $name(${columns.map((c) => c.name).join(',')})'
      ' VALUES(${List.filled(columns.length, '?').join(',')})';

  /// Incremental snapshot with bounded SQLite result batches. Oversized values
  /// are replaced with a non-text sentinel before crossing the driver boundary.
  Future<List<_Row>> capture(SqlStore sql, _CaptureBudget budget) async {
    final projection = columns
        .map((c) {
          if (c.integer) return c.name;
          return 'CASE WHEN length(CAST(${c.name} AS BLOB)) > '
              '${RecoveryLimits.textBytes} THEN zeroblob(0) ELSE ${c.name} END AS ${c.name}';
        })
        .join(',');
    final keys = key.split(',');
    final ordering = keys.map((column) => '$name.$column').join(',');
    final cursor = List.filled(keys.length, '?').join(',');
    final rows = <_Row>[];
    const page = 64;
    while (true) {
      // Seek through the primary-key index inside the pinned transaction.
      // OFFSET would repeatedly scan the already captured prefix.
      final anchor = rows.isEmpty
          ? const <Object?>[]
          : [for (final column in keys) rows.last[index(column)]];
      final batch = await sql.select(
        'SELECT $projection FROM $name '
        '${anchor.isEmpty ? '' : 'WHERE ($ordering)>($cursor) '}'
        'ORDER BY $ordering LIMIT ?',
        [...anchor, page],
      ).get();
      for (final item in batch) {
        final values = [for (final column in columns) item.data[column.name]];
        if (values.any((value) => value is Uint8List)) {
          throw const _Rejected(RecoveryStatus.limitExceeded);
        }
        rows.add(check(values, budget));
      }
      if (batch.length < page) return List.unmodifiable(rows);
    }
  }

  /// Orders self-linked sections without recursion, including long legal
  /// chains. Other sections already use the manifest's stable key order.
  List<int>? dependencyOrder(List<_Row> rows) {
    if (name != 'schedule_segments' && name != 'goal_progress') return null;
    final segments = name == 'schedule_segments';
    final id = index(segments ? 'revision' : 'id');
    final prior = index(segments ? 'replaces_revision' : 'correction_of');
    final scope = segments ? index('schedule_id') : id;
    final children = <(Object?, Object?), List<int>>{};
    final ordered = <int>[];
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      if (row[prior] == null) {
        ordered.add(i);
      } else {
        final parent = (segments ? row[scope] : null, row[prior]);
        (children[parent] ??= []).add(i);
      }
    }
    for (var i = 0; i < ordered.length; i++) {
      final row = rows[ordered[i]];
      final key = (segments ? row[scope] : null, row[id]);
      ordered.addAll(children.remove(key) ?? const []);
    }
    if (ordered.length != rows.length) {
      throw const _Rejected(RecoveryStatus.invalidBackup);
    }
    return List.unmodifiable(ordered);
  }
}

/// DateTime's native millisecond range, also used by the normal row readers.
bool _validTimestamp(int value) =>
    value >= -8640000000000000 && value <= 8640000000000000;

/// Accounts for text and a bounded row overhead while copying from SQLite or
/// JSON. Final canonical UTF-8 encoding independently enforces the byte limit.
final class _CaptureBudget {
  /// Number of copied records, shared across every section.
  int _rows = 0;

  /// Captured text and estimated structural overhead before encoding.
  int _bytes = 0;

  /// Reserves one row and its delimiters before allocating immutable storage.
  void row() {
    if (++_rows > RecoveryLimits.rows) {
      throw const _Rejected(RecoveryStatus.limitExceeded);
    }
    _addBytes(8);
  }

  /// Checks Unicode and charges exact UTF-8 bytes for each text scalar.
  void text(String value) {
    if (value.length > RecoveryLimits.textBytes) {
      throw const _Rejected(RecoveryStatus.limitExceeded);
    }
    _checkUnicode(value);
    final bytes = utf8.encode(value).length;
    if (bytes > RecoveryLimits.textBytes) {
      throw const _Rejected(RecoveryStatus.limitExceeded);
    }
    _addBytes(bytes);
  }

  /// Applies the cumulative raw capture ceiling.
  void _addBytes(int bytes) {
    _bytes += bytes;
    if (_bytes > RecoveryLimits.payloadBytes) {
      throw const _Rejected(RecoveryStatus.limitExceeded);
    }
  }
}

/// Installation-wide portable values acquired under one SQLite snapshot.
final class _Dataset {
  /// Uses immutable [rows] in manifest order and an authenticated [selection].
  const _Dataset(this.capturedAt, this.selection, this.rows);

  /// UTC capture timestamp, relevant only to the archive summary.
  final int capturedAt;

  /// Saved source selection, or null if no selection was stored.
  final String? selection;

  /// Organized according to the closed v10 manifest.
  final List<List<_Row>> rows;

  /// Supplies all local profiles without exposing private task or time details.
  List<_Row> get profiles => rows.first;

  /// Computes only the exceptional self-link permutations. Returning indices
  /// from the validation isolate avoids retaining a second candidate copy.
  List<List<int>?> dependencyIndices() => List.unmodifiable([
    for (var i = 0; i < _sections.length; i++)
      _sections[i].dependencyOrder(rows[i]),
  ]);

  /// Resolves precomputed insert/delete order with the original immutable rows.
  List<List<_Row>> ordered(List<List<int>?> dependencies) => List.unmodifiable([
    for (var i = 0; i < rows.length; i++)
      if (dependencies[i] case final indices?)
        List<_Row>.unmodifiable(indices.map((index) => rows[i][index]))
      else
        rows[i],
  ]);

  /// Compares the exact portable authoritative scope and selection.
  bool sameData(_Dataset other, {required String? selection}) {
    if (selection != other.selection) return false;
    for (var i = 0; i < rows.length; i++) {
      final a = rows[i];
      final b = other.rows[i];
      if (a.length != b.length) return false;
      for (var j = 0; j < a.length; j++) {
        for (var k = 0; k < a[j].length; k++) {
          if (a[j][k] != b[j][k]) return false;
        }
      }
    }
    return true;
  }
}

/// Verifies that every v10 persisted column has a prescribed recovery treatment.
/// Views and SQLite sequence state are classified explicitly. SQL definitions,
/// indexes and triggers always belong to the destination schema.
Future<void> verifyRecoverySchema(SqlStore sql) async {
  final expected = <String, Set<String>>{
    for (final section in _sections)
      section.name: section.columns.map((c) => c.name).toSet(),
  };
  for (final entry in _omitted.entries) {
    (expected[entry.key] ??= {}).addAll(entry.value);
  }
  final objects = await sql
      .select("SELECT name FROM sqlite_schema WHERE type IN ('table','view')")
      .get();
  if (objects.length != expected.length) {
    throw const _Rejected(RecoveryStatus.incompatibleBackup);
  }
  for (final entry in expected.entries) {
    final columns = await sql.select(
      'SELECT name, type, "notnull" AS required FROM pragma_table_info(?)',
      [entry.key],
    ).get();
    if (columns.length != entry.value.length ||
        columns.any((row) => !entry.value.contains(row.read<String>('name')))) {
      throw const _Rejected(RecoveryStatus.incompatibleBackup);
    }
    final section = _sections.where((s) => s.name == entry.key).firstOrNull;
    for (final column in section?.columns ?? const <_Column>[]) {
      final recorded = columns.singleWhere(
        (r) => r.read<String>('name') == column.name,
      );
      if (recorded.read<String>('type') !=
              (column.integer ? 'INTEGER' : 'TEXT') ||
          (recorded.read<int>('required') == 0) != column.nullable) {
        throw const _Rejected(RecoveryStatus.incompatibleBackup);
      }
    }
  }
}

/// Snapshots all approved rows and selection. The caller retains the transaction
/// through this entire capture, so no page can see a different writer commit.
Future<_Dataset> _capture(SqlStore sql, int stamp) async {
  await _checkTimers(sql);
  final selection = await sql
      .select(
        'SELECT CASE WHEN length(CAST(profile_id AS BLOB)) > '
        '${RecoveryLimits.textBytes} THEN zeroblob(0) ELSE profile_id END AS profile_id '
        'FROM local_profile_selection WHERE singleton_id=1',
      )
      .getSingleOrNull();
  final budget = _CaptureBudget();
  final value = selection?.data['profile_id'];
  if (value is Uint8List) throw const _Rejected(RecoveryStatus.limitExceeded);
  final id = value as String?;
  if (id != null) budget.text(id);
  return _Dataset(
    stamp,
    id,
    List.unmodifiable([
      for (final section in _sections) await section.capture(sql, budget),
    ]),
  );
}

/// Refuses running or open state across the installation, regardless of which
/// owner is selected or whether the ordinary timer can currently be stopped.
Future<void> _checkTimers(SqlStore sql) async {
  final active = await sql
      .select(
        "SELECT 1 FROM time_sessions WHERE state='running' "
        'UNION ALL SELECT 1 FROM time_segments WHERE ended_at_ms IS NULL LIMIT 1',
      )
      .getSingleOrNull();
  if (active != null) throw const _Rejected(RecoveryStatus.runningTimer);
}

/// Clears selection first, then deletes in reverse FK and self-link order.
/// Every affected row count is checked and every mutation declares its table.
Future<void> _delete(
  SqlStore sql,
  _Dataset original,
  List<List<_Row>> order,
) async {
  final selection = await sql.write('DELETE FROM local_profile_selection', [], {
    'local_profile_selection',
  });
  if (selection != (original.selection == null ? 0 : 1)) {
    throw const _Rejected(RecoveryStatus.destinationChanged);
  }
  for (var i = _sections.length - 1; i >= 0; i--) {
    final section = _sections[i];
    final rows = order[i];
    if (section.name == 'schedule_segments' ||
        section.name == 'goal_progress') {
      final keys = section.key.split(',');
      final before = await _changedRows(sql);
      await _writeBatches(
        sql,
        section.name,
        UpdateKind.delete,
        'DELETE FROM ${section.name} WHERE ${keys.map((key) => '$key=?').join(' AND ')}',
        rows.reversed.map(
          (row) => [for (final key in keys) row[section.index(key)]],
        ),
      );
      if (await _changedRows(sql) - before != rows.length) {
        throw const _Rejected(RecoveryStatus.destinationChanged);
      }
    } else {
      final count = await sql.write('DELETE FROM ${section.name}', [], {
        section.name,
      });
      if (count != rows.length) {
        throw const _Rejected(RecoveryStatus.destinationChanged);
      }
    }
  }
}

/// Inserts a preordered graph under enabled foreign keys. Fault injection is
/// available only through the engine's explicitly supplied test boundary.
Future<void> _insert(
  SqlStore sql,
  List<List<_Row>> order,
  String? selection, {
  Future<void> Function(RecoveryCheckpoint)? checkpoint,
}) async {
  final before = await _changedRows(sql);
  var expected = selection == null ? 0 : 1;
  for (var i = 0; i < _sections.length; i++) {
    final section = _sections[i];
    expected += order[i].length;
    await _writeBatches(
      sql,
      section.name,
      UpdateKind.insert,
      section.insert,
      order[i],
    );
    if (checkpoint != null) {
      await checkpoint(RecoveryCheckpoint.sectionInserted);
    }
  }
  if (selection != null &&
      await sql.write(
            'INSERT INTO local_profile_selection(singleton_id,profile_id) VALUES(1,?)',
            [selection],
            {'local_profile_selection'},
          ) !=
          1) {
    throw const _Rejected(RecoveryStatus.invalidBackup);
  }
  if (await _changedRows(sql) - before != expected) _invalid();
}

/// Counts all effects on this transaction's sole connection. Both the count
/// and exact readback must agree with the explicit replacement plan.
Future<int> _changedRows(SqlStore sql) async =>
    (await sql.select('SELECT total_changes() AS count').getSingle()).read<int>(
      'count',
    );

/// Submits bounded batches of ordered, bound statements to the existing
/// transaction, including Drift's table invalidation for each affected section.
Future<void> _writeBatches(
  SqlStore sql,
  String table,
  UpdateKind kind,
  String statement,
  Iterable<_Row> rows,
) async {
  final updates = [TableUpdate(table, kind: kind)];
  final iterator = rows.iterator;
  while (iterator.moveNext()) {
    final chunk = <_Row>[iterator.current];
    while (chunk.length < 128 && iterator.moveNext()) {
      chunk.add(iterator.current);
    }
    await sql.database.batch((batch) {
      for (final row in chunk) {
        batch.customStatement(statement, row, updates);
      }
    });
  }
}

/// Checks the real SQLite connection and entire resulting FK graph.
Future<void> _verifyForeignKeys(SqlStore sql) async {
  if ((await sql.select('PRAGMA foreign_keys').getSingle()).read<int>(
            'foreign_keys',
          ) !=
          1 ||
      await sql
              .select('SELECT 1 FROM pragma_foreign_key_check LIMIT 1')
              .getSingleOrNull() !=
          null) {
    throw const _Rejected(RecoveryStatus.invalidBackup);
  }
}
