/// Compile-time environment configuration supplied via `--dart-define`.
///
/// Defaults:
/// - `USE_MOCK=false` (connected to the live Render + NeonDB backend).
/// - `API_BASE_URL=https://voice-management.onrender.com/api/v1`.
/// - `ENABLE_PROPOSED=false` (debug-only override honoured only when
///   `USE_MOCK=true` and `kDebugMode` is true).
abstract final class AppEnv {
  /// Switch between mock and real Dio repositories.
  static const bool useMock = bool.fromEnvironment(
    'USE_MOCK',
    defaultValue: false,
  );

  /// Backend API v1 base URL (no trailing slash).
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://voice-management.onrender.com/api/v1',
  );

  /// Debug-only toggle enabling all `x-proposed` feature flags when
  /// `USE_MOCK=true`. Ignored in release/profile builds and real backend mode.
  static const bool enableProposed = bool.fromEnvironment(
    'ENABLE_PROPOSED',
    defaultValue: false,
  );

  /// Resolves relative backend media paths (e.g. `/uploads/...`) against the
  /// backend origin derived from [apiBaseUrl]. Leaves absolute URLs unchanged.
  static String? resolveMediaUrl(String? rawUrl) {
    if (rawUrl == null) return null;
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      final parsed = Uri.tryParse(apiBaseUrl);
      if (parsed != null && parsed.hasScheme && parsed.host.isNotEmpty) {
        return '${parsed.origin}$trimmed';
      }
      final fallbackOrigin = apiBaseUrl.replaceFirst(RegExp(r'/api/v\d+/?$'), '');
      return '$fallbackOrigin$trimmed';
    }
    return trimmed;
  }
}
