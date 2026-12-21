// Config model + thin interfaces (TASK-MOB-001).
// PRD §5.1: storage and API sit behind interfaces so they can be swapped later.
class AppConfig {
  const AppConfig({required this.endpoints, required this.featureFlags, this.defaultLocale = 'id'});

  factory AppConfig.fromJson(Map<String, dynamic> json) {
    final endpoints = (json['endpoints'] as Map<String, dynamic>? ?? const {});
    final flags = (json['feature_flags'] as Map<String, dynamic>? ?? const {});
    return AppConfig(
      endpoints: AppEndpoints.fromJson(endpoints),
      featureFlags: flags.map((k, v) => MapEntry(k, v == true)),
      defaultLocale: json['default_locale'] as String? ?? 'id',
    );
  }

  final AppEndpoints endpoints;
  final Map<String, bool> featureFlags;
  final String defaultLocale;

  String? get ownedApiBaseUrl => endpoints.ownedApiBaseUrl;

  Map<String, dynamic> toJson() => {
    'endpoints': endpoints.toJson(),
    'feature_flags': featureFlags,
    'default_locale': defaultLocale,
  };
}

class AppEndpoints {
  const AppEndpoints({
    this.configBaseUrl,
    this.ownedApiBaseUrl,
    this.assetsBaseUrl,
    this.realtimeUrl,
    this.turnUrl,
    this.siteBase,
    this.appLinkOrigin,
  });

  factory AppEndpoints.fromJson(Map<String, dynamic> json) => AppEndpoints(
    configBaseUrl: json['config_base_url'] as String?,
    ownedApiBaseUrl: (json['owned_api_base_url'] ?? json['rust_api_base_url']) as String?,
    assetsBaseUrl: json['assets_base_url'] as String?,
    realtimeUrl: json['realtime_url'] as String?,
    turnUrl: json['turn_url'] as String?,
    siteBase: json['site_base'] as String?,
    appLinkOrigin: json['app_link_origin'] as String?,
  );

  final String? configBaseUrl;

  /// Canonical Rust API base, normally `http://127.0.0.1:8080/api/v1` locally.
  final String? ownedApiBaseUrl;

  /// Public origin for processed site assets. The API may return complete
  /// asset URLs; this is only the fallback for legacy relative variants.
  final String? assetsBaseUrl;
  final String? realtimeUrl;
  final String? turnUrl;
  final String? siteBase;

  /// https origin magic links redirect back into (Android app link).
  final String? appLinkOrigin;

  Map<String, dynamic> toJson() => {
    if (configBaseUrl != null) 'config_base_url': configBaseUrl,
    if (ownedApiBaseUrl != null) 'owned_api_base_url': ownedApiBaseUrl,
    if (assetsBaseUrl != null) 'assets_base_url': assetsBaseUrl,
    if (realtimeUrl != null) 'realtime_url': realtimeUrl,
    if (turnUrl != null) 'turn_url': turnUrl,
    if (siteBase != null) 'site_base': siteBase,
    if (appLinkOrigin != null) 'app_link_origin': appLinkOrigin,
  };
}

/// Storage abstraction (PRD §5.1 rule 5). Swap SharedPreferences for
/// encrypted storage later without touching callers.
abstract class Storage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

/// API abstraction for config and future endpoints.
abstract class ApiClient {
  Future<Map<String, dynamic>> getJson(String url);
}
