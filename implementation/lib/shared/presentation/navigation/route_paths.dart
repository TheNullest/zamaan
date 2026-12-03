/// Centralized route path constants for `go_router`.
///
/// Follows the same "constants class" convention used by [HiveBoxNames] and
/// [CollectionPaths]: a private constructor prevents instantiation, so this
/// class is used purely as a namespace for static values.
///
/// Using these constants instead of raw strings avoids typos when calling
/// `context.go(...)` or defining `GoRoute(path: ...)`, and gives autocomplete
/// support across the app.
///
/// Example:
/// ```dart
/// context.go(RoutePaths.tasks);
/// context.go('${RoutePaths.taskForm}?taskId=$taskId'); // update
/// context.go(RoutePaths.taskForm); // create
/// ```
abstract class RoutePaths {
  RoutePaths._();

  /// The initial/root route, shown before a local user exists.
  static const String root = '/';

  /// The main home screen (task list).
  static const String home = '/tasks';

  /// Task list screen.
  static const String tasks = '/tasks';

  /// Task form screen – handles both **create** (no `taskId`) and **update** (with `taskId`).
  ///
  /// Pass `taskId` as a query parameter to switch to update mode.
  /// Example: `context.go('${RoutePaths.taskForm}?taskId=abc123')`.
  static const String taskForm = '/tasks/form';

  static const String goals = '/goals/:kind/:id';
  static String goalsFor(String kind, String id) =>
      '/goals/${Uri.encodeComponent(kind)}/${Uri.encodeComponent(id)}';

  /// Returns the task form route with the given task id as a query
  /// parameter.
  ///
  /// Example: `RoutePaths.taskFormEdit('abc123')` -> `/tasks/form?id=abc123`.
  static String taskFormEdit(String taskId) => '$taskForm?id=$taskId';

  /// Projects list screen.
  static const String projects = '/projects';
  static const String organization = '/organization';

  /// Calendar view screen.
  static const String calendar = '/calendar';

  /// History/activity log screen.
  static const String history = '/history';
  static const String targetHistory = '/time-history/:kind/:id';
  static String historyFor(String kind, String id) =>
      '/time-history/${Uri.encodeComponent(kind)}/${Uri.encodeComponent(id)}';

  /// Reports/statistics screen.
  static const String reports = '/reports';

  /// Settings screen.
  static const String settings = '/settings';

  // ---------------------------------------------------------------------
  // Future routes (add as you build them):
  // static const String goals = '/goals';
  // static const String tags = '/tags';
  // static const String taskDetail = '/tasks/:id';  // optional detail page
  // ---------------------------------------------------------------------
}
