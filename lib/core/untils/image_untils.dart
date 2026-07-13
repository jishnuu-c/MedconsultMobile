import '../network/api_client.dart';

/// Resolves a possibly-relative or wrong-host photo path coming from the
/// backend into a full, NetworkImage-safe URL.
///
/// Two problems this fixes:
/// 1. Angular's plain <img [src]="..."> tolerates relative paths and
///    data-URIs; Flutter's NetworkImage does not — it needs a full
///    http(s):// URL or it silently fails to load (no error, no fallback,
///    just a blank avatar).
/// 2. The backend hardcodes photo URLs as "http://localhost:8080/...".
///    That works fine for the Angular web app (same machine as the
///    backend), but on a Flutter emulator/device "localhost" points at
///    the device itself, not the dev machine running the backend - so the
///    image request just fails with connection refused. We swap in the
///    same host:port the app already uses for API calls (ApiClient.baseUrl).
///
/// Returns null if there's no usable photo, so callers can fall back to
/// initials.
String? resolveProfilePhotoUrl(String? rawPhoto) {
  if (rawPhoto == null || rawPhoto.trim().isEmpty) return null;

  final photo = rawPhoto.trim();

  if (photo.startsWith('data:')) {
    // Not usable with NetworkImage; treat as unresolved so UI falls back.
    return null;
  }

  if (photo.startsWith('http://') || photo.startsWith('https://')) {
    final uri = Uri.tryParse(photo);
    final baseUri = Uri.tryParse(ApiClient.baseUrl);
    if (uri != null &&
        baseUri != null &&
        (uri.host == 'localhost' || uri.host == '127.0.0.1') &&
        uri.host != baseUri.host) {
      return uri
          .replace(
            host: baseUri.host,
            port: baseUri.hasPort ? baseUri.port : uri.port,
          )
          .toString();
    }
    return photo;
  }

  // Relative path from backend (e.g. "/uploads/xyz.jpg" or "uploads/xyz.jpg")
  final path = photo.startsWith('/') ? photo : '/$photo';
  return '${ApiClient.baseUrl}$path';
}

/// Resolves a possibly-relative or wrong-host file/image path coming from the
/// backend into a full, usable URL.
String? resolveFileUrl(String? rawUrl) {
  if (rawUrl == null || rawUrl.trim().isEmpty) return null;

  final url = rawUrl.trim();

  if (url.startsWith('http://') || url.startsWith('https://')) {
    final uri = Uri.tryParse(url);
    final baseUri = Uri.tryParse(ApiClient.baseUrl);
    if (uri != null &&
        baseUri != null &&
        (uri.host == 'localhost' || uri.host == '127.0.0.1') &&
        uri.host != baseUri.host) {
      return uri
          .replace(
            host: baseUri.host,
            port: baseUri.hasPort ? baseUri.port : uri.port,
          )
          .toString();
    }
    return url;
  }

  // Relative path from backend
  final path = url.startsWith('/') ? url : '/$url';
  return '${ApiClient.baseUrl}$path';
}

