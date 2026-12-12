import 'dart:convert';

import 'package:zamaan/core/data/database/sql_store.dart';

import '../../task_center/domain/entities/schedule/recurrence_rule.dart';
import '../../task_center/domain/entities/schedule/schedule_edit.dart';
import '../domain/reminder_intent.dart';

/// Reads and validates the same portable values at reminder and schedule write
/// boundaries. The caller owns the transaction for any consequent mutation.
final class ReminderSettingsSql {
  /// Uses the shared SQLite connection [sql].
  const ReminderSettingsSql(this.sql);

  /// Shared connection and bound-query mechanics.
  final SqlStore sql;

  /// Encodes canonical definitions with a format version for portable storage.
  static String encode(List<ReminderDefinition> value) => jsonEncode([
    1,
    [for (final definition in value) definition.props],
  ]);

  /// Reads the current version and validates every configuration field.
  /// An absent row means an empty definition set. Unknown formats fail closed.
  static List<ReminderDefinition> decode(String? value) {
    if (value == null) return const [];
    final decoded = jsonDecode(value) as List<dynamic>;
    if (decoded.length != 2 || decoded[0] != 1) {
      throw StateError('Unsupported reminder settings format.');
    }
    return distinctReminderDefinitions(
      (decoded[1] as List<dynamic>).map((entry) {
        final fields = entry as List<dynamic>;
        return ReminderDefinition(
          ReminderTrigger.values.byName(fields[0] as String),
          minutes: fields[1] as int,
          zone: fields[2] as String?,
        );
      }),
    );
  }

  /// Reads canonical defaults for a particular owned [schedule].
  Future<String?> defaults(String owner, String schedule) async =>
      (await sql.select(
        'SELECT configuration FROM reminder_schedule_settings WHERE owner_id=? AND schedule_id=?',
        [owner, schedule],
      ).getSingleOrNull())?.read<String>('configuration');

  /// Reads explicit override mode and definitions for an owned [occurrence].
  Future<ReminderOverride> overrideFor(String owner, String occurrence) async {
    final row = await sql.select(
      'SELECT mode,configuration FROM reminder_occurrence_settings WHERE owner_id=? AND occurrence_id=?',
      [owner, occurrence],
    ).getSingleOrNull();
    return row == null
        ? ReminderOverride(ReminderOverrideMode.inherit)
        : ReminderOverride(
            ReminderOverrideMode.values.byName(row.read<String>('mode')),
            decode(row.read<String>('configuration')),
          );
  }

  /// Rejects series edits that would silently reinterpret schedule defaults.
  Future<void> checkDefaults(
    String owner,
    String schedule,
    ScheduleShape shape,
  ) async => checkShape(decode(await defaults(owner, schedule)), shape);

  /// Rechecks the complete effective configuration immediately before a move
  /// or restoration publishes a new placement within the same transaction.
  Future<void> checkPlacement(
    String owner,
    String schedule,
    String occurrence,
    ScheduleShape shape,
  ) async {
    final settings = await overrideFor(owner, occurrence);
    checkShape(
      settings.effective(decode(await defaults(owner, schedule))),
      shape,
      occurrence: occurrence,
    );
  }

  /// Converts incompatible portable intent into a typed schedule-edit failure.
  static void checkShape(
    Iterable<ReminderDefinition> definitions,
    ScheduleShape shape, {
    String? occurrence,
  }) {
    try {
      for (final definition in definitions) {
        definition.validateShape(shape);
      }
    } on ArgumentError {
      throw ScheduleEditFailure(
        ScheduleEditError.invalid,
        'Update the incompatible reminder configuration before changing the schedule shape.',
        occurrenceId: occurrence,
      );
    }
  }
}
