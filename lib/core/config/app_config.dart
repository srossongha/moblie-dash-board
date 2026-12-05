/// Static defaults and helpers for connecting to the Nuxt Cloudflare Worker API.
class AppConfig {
  const AppConfig._();

  static const String defaultBaseUrl =
      'https://dashboard.sanghakh122333.workers.dev';

  static String normalizeBaseUrl(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isEmpty) {
      return defaultBaseUrl;
    }
    return trimmed;
  }
}
