import '../models/admin_user.dart';
import '../services/api_client.dart';
import '../services/session_storage.dart';

/// Auth repository contract so ViewModels and widget tests stay decoupled from HTTP.
abstract interface class AuthRepository {
  Future<String> loadBaseUrl();
  Future<void> saveBaseUrl(String baseUrl);
  Future<AdminUser?> restoreSession();
  Future<AdminUser> signInWithCode(String code);
  Future<void> logout();
}

/// REST implementation backed by Nuxt Cloudflare Worker routes.
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository({required this._apiClient, required this._storage});

  final ApiClient _apiClient;
  final SessionStorage _storage;

  @override
  Future<String> loadBaseUrl() async {
    final url = await _storage.readBaseUrl();
    _apiClient.setBaseUrl(url);
    return url;
  }

  @override
  Future<void> saveBaseUrl(String baseUrl) async {
    await _storage.writeBaseUrl(baseUrl);
    _apiClient.setBaseUrl(baseUrl);
  }

  @override
  Future<AdminUser?> restoreSession() async {
    await loadBaseUrl();
    final token = await _storage.readToken();
    if (token == null) {
      _apiClient.setToken(null);
      return null;
    }

    _apiClient.setToken(token);
    try {
      final json = await _apiClient.getJsonMap('/api/auth/me');
      final user = AdminUser.fromJson(json);
      if (!user.isApprovedAdmin) {
        await logout();
        throw const ApiException(403, 'Only approved admins can use this app.');
      }
      return user;
    } on ApiException catch (err) {
      if (err.statusCode == 401 || err.statusCode == 403) {
        await _storage.writeToken(null);
        _apiClient.setToken(null);
      }
      if (err.statusCode == 401) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<AdminUser> signInWithCode(String code) async {
    final json = await _apiClient.postJson(
      '/api/auth/mobile-code/exchange',
      body: <String, dynamic>{'code': code.trim()},
      skipUnauthorizedCallback: true,
    );
    final result = MobileLoginResult.fromJson(json);
    if (!result.user.isApprovedAdmin) {
      throw const ApiException(403, 'Only approved admins can use this app.');
    }
    _apiClient.setToken(result.token);
    await _storage.writeToken(result.token);
    return result.user;
  }

  @override
  Future<void> logout() async {
    _apiClient.setToken(null);
    await _storage.writeToken(null);
  }
}
