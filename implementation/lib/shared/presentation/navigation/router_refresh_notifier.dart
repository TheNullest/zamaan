// lib/presentation/navigation/router_refresh_notifier.dart
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

/// Presentation-layer adapter that listens to [CurrentUserProvider.userChanges]
/// and exposes a [ChangeNotifier] for GoRouter's `refreshListenable`.
///
/// This keeps the data layer pure while allowing the router to react to
/// authentication changes.
class RouterRefreshNotifier extends ChangeNotifier {
  final CurrentUserProvider _provider;
  StreamSubscription<UserEntity?>? _subscription;

  RouterRefreshNotifier(this._provider) {
    _subscription = _provider.userChanges.listen((_) {
      // Whenever the user changes, notify GoRouter to re-evaluate redirects.
      notifyListeners();
    });
  }

  /// Returns whether the user is logged in.
  bool get isLoggedIn => _provider.currentUser != null;

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
