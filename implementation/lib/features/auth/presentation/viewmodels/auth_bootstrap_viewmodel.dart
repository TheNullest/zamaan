// Local profile creation with busy/disposal guards and ChangeNotifier presentation state.
//
import 'package:flutter/foundation.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/auth/domain/usecases/user/create_local_user_use_case.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';

/// Local profile creation with busy/disposal guards and ChangeNotifier presentation
/// state.
class AuthBootstrapViewModel extends ChangeNotifier {
  /// Retained create local user use case component of this auth bootstrap view model value.
  final CreateLocalUserUseCase _createLocalUserUseCase;

  /// Creates AuthBootstrapViewModel from its explicit dependencies and values.
  AuthBootstrapViewModel({required this._createLocalUserUseCase});

  /// Whether the presentation is awaiting asynchronous work.
  bool _isLoading = false;

  /// Lifecycle guard rejecting callbacks after disposal has started.
  bool _disposed = false;

  /// Whether the is loading predicate below holds. This check alone does not authorize
  /// persistence or verify remote state.
  bool get isLoading => _isLoading;

  /// User-visible failure; failed writes retain editable input.
  String? error;

  /// Creates/selects a local profile offline; rejects a second active profile instead of
  /// switching silently.
  Future<bool> createLocalUser({
    required String displayName,
    String? email,
  }) async {
    if (_isLoading || _disposed) return false;
    _isLoading = true;
    error = null;
    notifyListeners();

    final user = UserEntity.createLocal(displayName: displayName, email: email);

    try {
      final EResult<void> res = await _createLocalUserUseCase.call(user);
      final bool success = res.fold((l) => false, (r) => true);
      if (!success) {
        error = res.fold((l) => l.message, (_) => null);
      }
      return success;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Releases owned controllers/subscriptions before discarding this presentation owner.
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
