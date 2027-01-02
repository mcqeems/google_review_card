final class MapsUrlParser {
  const MapsUrlParser._();

  static final RegExp _urlPattern = RegExp(r'https?://[^\s]+');
  static final RegExp _slugPattern = RegExp(r'^[a-zA-Z0-9_-]{1,64}$');
  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  /// Extracts the first http(s) URL from raw pasted text (handles Android
  /// Google Maps Share snippets that include a place title before the link).
  static String extractUrl(String raw) {
    final trimmed = raw.trim();
    final match = _urlPattern.firstMatch(trimmed);
    return match?.group(0) ?? trimmed;
  }

  static Uri? parseSafeExternalUri(String raw) {
    final candidate = extractUrl(raw);
    final uri = Uri.tryParse(candidate);
    if (uri == null) return null;
    final isHttp = uri.scheme == 'http' || uri.scheme == 'https';
    return (isHttp && uri.host.isNotEmpty) ? uri : null;
  }

  static bool isValidHttpUrl(String raw) => parseSafeExternalUri(raw) != null;

  static bool isValidEmail(String raw) => _emailPattern.hasMatch(raw.trim());

  static bool isDirectReviewUrl(String raw) {
    final uri = parseSafeExternalUri(raw);
    if (uri == null) return false;
    final host = uri.host.toLowerCase();
    final path = uri.path.toLowerCase();
    return host.contains('google.') &&
        path.contains('writereview') &&
        (uri.queryParameters['placeid']?.trim().isNotEmpty ?? false);
  }

  static String? extractPlaceIdFromReviewUrl(String raw) {
    final uri = parseSafeExternalUri(raw);
    final placeId = uri?.queryParameters['placeid']?.trim();
    return (placeId == null || placeId.isEmpty) ? null : placeId;
  }

  /// Best-effort business name extraction from either `/maps/place/<Name>/...`
  /// or a multi-line Google Maps Android share snippet.
  static String? inferBusinessName(String rawInput) {
    final uri = parseSafeExternalUri(rawInput);
    if (uri != null) {
      final segments = uri.pathSegments;
      final placeIndex = segments.indexOf('place');
      if (placeIndex != -1 && placeIndex + 1 < segments.length) {
        final rawSegment = segments[placeIndex + 1];
        if (rawSegment.isNotEmpty && !rawSegment.startsWith('@')) {
          try {
            final decoded = Uri.decodeComponent(
              rawSegment.replaceAll('+', ' '),
            ).trim();
            if (decoded.isNotEmpty && !decoded.startsWith('data=')) {
              return decoded;
            }
          } catch (_) {
            // Fall through if percent-encoding is malformed.
          }
        }
      }
    }

    // Check if the user pasted a share snippet like "Kopi Senja\nhttps://maps.app.goo.gl/..."
    final lines = rawInput
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty && !line.startsWith('http'))
        .toList();
    if (lines.isNotEmpty) {
      final candidate = lines.first;
      if (candidate.length >= 2 && candidate.length <= 80) {
        return candidate;
      }
    }
    return null;
  }

  static String suggestCustomSlug(String businessName) {
    final normalized = businessName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (normalized.isEmpty) return 'toko-saya';
    return normalized.length > 40 ? normalized.substring(0, 40) : normalized;
  }

  static bool isValidCustomSlug(String slug) =>
      slug.isEmpty || _slugPattern.hasMatch(slug);
}
