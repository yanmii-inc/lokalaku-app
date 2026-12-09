// Config model + thin interfaces (TASK-MOB-001).
// PRD §5.1: storage and API sit behind interfaces so they can be swapped later.
class AppConfig {
  const AppConfig({
    required this.endpoints,
    required this.featureFlags,
    this.defaultLocale = 'id',
  });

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

  String? get supabaseUrl => endpoints.supabaseUrl;
  String? get supabasePublishableKey => endpoints.supabaseAnonKey;

  Map<String, dynamic> toJson() => {
        'endpoints': endpoints.toJson(),
        'feature_flags': featureFlags,
        'default_locale': defaultLocale,
      };
}

class AppEndpoints {
  const AppEndpoints({
    this.configBaseUrl,
    this.supabaseUrl,
    this.supabaseAnonKey,
    this.realtimeUrl,
    this.turnUrl,
    this.siteBase,
    this.appLinkOrigin,
  });

  factory AppEndpoints.fromJson(Map<String, dynamic> json) => AppEndpoints(
        configBaseUrl: json['config_base_url'] as String?,
        supabaseUrl: json['supabase_url'] as String?,
        supabaseAnonKey: json['supabase_anon_key'] as String?,
        realtimeUrl: json['realtime_url'] as String?,
        turnUrl: json['turn_url'] as String?,
        siteBase: json['site_base'] as String?,
        appLinkOrigin: json['app_link_origin'] as String?,
      );

  final String? configBaseUrl;
  final String? supabaseUrl;
  final String? supabaseAnonKey;
  final String? realtimeUrl;
  final String? turnUrl;
  final String? siteBase;

  /// https origin magic links redirect back into (Android app link).
  final String? appLinkOrigin;

  Map<String, dynamic> toJson() => {
        if (configBaseUrl != null) 'config_base_url': configBaseUrl,
        if (supabaseUrl != null) 'supabase_url': supabaseUrl,
        if (supabaseAnonKey != null) 'supabase_anon_key': supabaseAnonKey,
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
