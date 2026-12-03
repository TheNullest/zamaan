// Legacy mutable collection-name constants. Production Drift uses explicit SQL schema names
// instead.
//
/// Legacy mutable collection-name constants. Production Drift uses explicit SQL schema
/// names instead.
abstract class CollectionPaths {
  /// Legacy mutable collection identifier 'categories'; not a production Drift table mapping.
  static String categories = 'categories';

  /// Legacy mutable collection identifier 'goals'; not a production Drift table mapping.
  static String goals = 'goals';

  /// Legacy mutable collection identifier 'meaurement_units'; not a production Drift table mapping.
  static String customeCustomeMeasurementUnits = 'meaurement_units';

  /// Legacy mutable collection identifier 'schedule_constraints'; not a production Drift table mapping.
  static String scheduleConstraints = 'schedule_constraints';

  /// Legacy mutable collection identifier 'time_ranges'; not a production Drift table mapping.
  static String timeRanges = 'time_ranges';

  /// Legacy mutable collection identifier 'date_ranges'; not a production Drift table mapping.
  static String dateRanges = 'date_ranges';

  /// Legacy mutable collection identifier 'schedule_constraints'; not a production Drift table mapping. Retains the shared schedule_constraints alias from the legacy draft.
  static String scheduledDayTimes = 'schedule_constraints';

  /// Legacy mutable collection identifier 'schedule_constraints'; not a production Drift table mapping. Retains the shared schedule_constraints alias from the legacy draft.
  static String scheduledIntervals = 'schedule_constraints';

  /// Legacy mutable collection identifier 'schedule_constraints'; not a production Drift table mapping. Retains the shared schedule_constraints alias from the legacy draft.
  static String scheduledOccurrences = 'schedule_constraints';

  /// Legacy mutable collection identifier 'sub_tasks'; not a production Drift table mapping.
  static String subTasks = 'sub_tasks';

  /// Legacy mutable collection identifier 'tags'; not a production Drift table mapping.
  static String tags = 'tags';

  /// Legacy mutable collection identifier 'task_activities'; not a production Drift table mapping.
  static String taskActivities = 'task_activities';

  /// Legacy mutable collection identifier 'tasks'; not a production Drift table mapping.
  static String tasks = 'tasks';
}
