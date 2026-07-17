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
/// ```
abstract class RoutePaths {
  RoutePaths._();

  /// The initial/root route, shown before a local user exists.
  /// (Named `root` instead of `default`, since `default` is a reserved
  /// keyword in Dart and cannot be used as an identifier.)
  static const String root = '/';

  /// Task list / task center.
  static const String tasks = '/tasks';

  // ---------------------------------------------------------------------
  // Add more route paths here as new screens/features are built, e.g.:
  // static const String goals = '/goals';
  // static const String tags = '/tags';
  // static const String taskDetail = '/tasks/:id';
  // ---------------------------------------------------------------------
}
