import 'package:flutter/foundation.dart';

import '../../data/models/admin_user.dart';
import '../../data/repositories/auth_repository.dart';

/// Manages admin authentication state, session restore, and `/app` code exchange.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel({required this._authRepository});

  final AuthRepository _authRepository;

  AdminUser? _user;
  bool _isRestoring = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  String _baseUrl = '';

  AdminUser? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isRestoring => _isRestoring;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String get baseUrl => _baseUrl;

  Future<void> initialize() async {
    _isRestoring = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _baseUrl = await _authRepository.loadBaseUrl();
      _user = await _authRepository.restoreSession();
    } catch (err) {
      _user = null;
      _errorMessage = err.toString();
    } finally {
      _isRestoring = false;
      notifyListeners();
    }
  }

  Future<bool> signInWithCode(String code, {String? customBaseUrl}) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (customBaseUrl != null) {
        await _authRepository.saveBaseUrl(customBaseUrl);
        _baseUrl = await _authRepository.loadBaseUrl();
      }
      _user = await _authRepository.signInWithCode(code);
      return true;
    } catch (err) {
      _errorMessage = err.toString();
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _authRepository.logout();
    _user = null;
    _errorMessage = null;
    notifyListeners();
  }

  void handleUnauthorized() {
    if (_user == null) {
      return;
    }
    _authRepository.logout();
    _user = null;
    _errorMessage = 'Session expired. Request a new /app code in Telegram.';
    notifyListeners();
  }
}
