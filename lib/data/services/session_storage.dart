import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/app_config.dart';

/// Persistence contract for auth token and configured backend base URL.
abstract interface class SessionStorage {
  Future<String?> readToken();
  Future<void> writeToken(String? token);
  Future<String> readBaseUrl();
  Future<void> writeBaseUrl(String baseUrl);
}

/// SharedPreferences-backed implementation used on Android/mobile.
class PrefsSessionStorage implements SessionStorage {
  PrefsSessionStorage([SharedPreferences? prefs]) : _prefs = prefs;

  static const _tokenKey = 'class_manager_admin_token';
  static const _baseUrlKey = 'class_manager_admin_base_url';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _instance() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  @override
  Future<String?> readToken() async {
    final prefs = await _instance();
    final token = prefs.getString(_tokenKey)?.trim();
    if (token == null || token.isEmpty) {
      return null;
    }
    return token;
  }

  @override
  Future<void> writeToken(String? token) async {
    final prefs = await _instance();
    if (token == null || token.trim().isEmpty) {
      await prefs.remove(_tokenKey);
      return;
    }
    await prefs.setString(_tokenKey, token.trim());
  }

  @override
  Future<String> readBaseUrl() async {
    final prefs = await _instance();
    return AppConfig.normalizeBaseUrl(
      prefs.getString(_baseUrlKey) ?? AppConfig.defaultBaseUrl,
    );
  }

  @override
  Future<void> writeBaseUrl(String baseUrl) async {
    final prefs = await _instance();
    await prefs.setString(_baseUrlKey, AppConfig.normalizeBaseUrl(baseUrl));
  }
}
