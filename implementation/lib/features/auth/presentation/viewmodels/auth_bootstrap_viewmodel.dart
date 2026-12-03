import 'package:flutter/foundation.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/auth/domain/usecases/user/create_local_user_use_case.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';

class AuthBootstrapViewModel extends ChangeNotifier {
  final CreateLocalUserUseCase _createLocalUserUseCase;

  AuthBootstrapViewModel({required this._createLocalUserUseCase});

  bool _isLoading = false;
  bool _disposed = false;
  bool get isLoading => _isLoading;

  String? error;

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

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
