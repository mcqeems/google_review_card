/// Compile-time application configuration loaded via `--dart-define`
/// or `--dart-define-from-file=.env`.
///
/// Temporary placeholder defaults are intentionally non-functional so real
/// API requests fail cleanly until you configure your backend & Kutt servers.
final class AppConfig {
  const AppConfig._();

  static const String backendBaseUrlPlaceholder =
      'http://YOUR_BACKEND_HOST:3000';
  static const String kuttBaseUrlPlaceholder = 'https://YOUR_KUTT_DOMAIN_HERE';
  static const String kuttApiKeyPlaceholder = 'YOUR_KUTT_API_KEY_HERE';

  static const String backendBaseUrl = String.fromEnvironment(
    'BACKEND_BASE_URL',
    defaultValue: backendBaseUrlPlaceholder,
  );

  static const String kuttBaseUrl = String.fromEnvironment(
    'KUTT_BASE_URL',
    defaultValue: kuttBaseUrlPlaceholder,
  );

  static const String kuttApiKey = String.fromEnvironment(
    'KUTT_API_KEY',
    defaultValue: kuttApiKeyPlaceholder,
  );

  static const String productmateBaseUrl = String.fromEnvironment(
    'PRODUCTMATE_BASE_URL',
    defaultValue: 'https://productmate.com',
  );

  static String get normalizedBackendBaseUrl =>
      backendBaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');

  static String get normalizedKuttBaseUrl =>
      kuttBaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');

  static String get normalizedProductmateBaseUrl =>
      productmateBaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');

  /// Display-friendly host prefix for optional custom slug preview.
  static String get kuttHostLabel {
    final uri = Uri.tryParse(normalizedKuttBaseUrl);
    if (uri != null && uri.host.isNotEmpty) {
      return uri.hasPort ? '${uri.host}:${uri.port}' : uri.host;
    }
    return normalizedKuttBaseUrl
        .replaceFirst(RegExp(r'^https?://'), '')
        .replaceFirst(RegExp(r'/+$'), '');
  }

  static bool get isBackendUsingPlaceholder =>
      normalizedBackendBaseUrl.isEmpty ||
      normalizedBackendBaseUrl == backendBaseUrlPlaceholder;

  static bool get isKuttUsingPlaceholder =>
      normalizedKuttBaseUrl.isEmpty ||
      normalizedKuttBaseUrl == kuttBaseUrlPlaceholder ||
      kuttApiKey.trim().isEmpty ||
      kuttApiKey.trim() == kuttApiKeyPlaceholder;

  static Uri backendEndpoint(String path) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$normalizedBackendBaseUrl$cleanPath');
  }

  static Uri productmateEndpoint() =>
      Uri.parse('$normalizedProductmateBaseUrl/api/v1/google-review-link');

  static Uri kuttEndpoint(String path) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$normalizedKuttBaseUrl$cleanPath');
  }
}
