// Dormant simulated loader: no repository data is loaded and delayed callbacks have no
// disposal guard. Active task lists use repository streams.
//
import 'package:flutter/foundation.dart';

/// Dormant simulated loader: no repository data is loaded and delayed callbacks have no
/// disposal guard. Active task lists use repository streams.
class TaskListViewModel extends ChangeNotifier {
  /// Whether the presentation is awaiting asynchronous work.
  bool _isLoading = false;

  /// Whether the is loading predicate below holds. This check alone does not authorize
  /// persistence or verify remote state.
  bool get isLoading => _isLoading;

  /// Simulates loading with a one-second delay and notifies listeners before/after it.
  /// No task query occurs, and disposal during the delay is not guarded.
  Future<void> loadTasks() async {
    _isLoading = true;
    notifyListeners();
    await Future.delayed(const Duration(seconds: 1));
    _isLoading = false;
    notifyListeners();
  }
}
