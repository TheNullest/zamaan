// Adapts local profile changes to router refresh notifications; cancels its subscription on
// disposal.
//
// lib/presentation/navigation/router_refresh_notifier.dart
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

/// Presentation-layer adapter that listens to [CurrentUserProvider.userChanges]
/// and exposes a [ChangeNotifier] for GoRouter's `refreshListenable`.
///
/// This keeps the data layer pure while allowing the router to react to
/// local profile changes; remote authentication is not implemented.
class RouterRefreshNotifier extends ChangeNotifier {
  /// Retained provider component of this router refresh notifier value.
  final CurrentUserProvider _provider;

  /// Owned observation cancelled on retry/disposal to prevent late emissions.
  StreamSubscription<UserEntity?>? _subscription;

  /// Creates RouterRefreshNotifier from its explicit dependencies and values. Construction
  /// starts the repository observations/initial load shown below; the owning provider must
  /// dispose it.
  RouterRefreshNotifier(this._provider) {
    _subscription = _provider.userChanges.listen((_) {
      // Whenever the user changes, notify GoRouter to re-evaluate redirects.
      notifyListeners();
    });
  }

  /// Whether a local profile exists; the legacy name does not imply a remote login.
  bool get isLoggedIn => _provider.currentUser != null;

  /// Releases owned controllers/subscriptions before discarding this presentation owner.
  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
