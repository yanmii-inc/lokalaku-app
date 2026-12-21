import 'config.dart';

bool _apiReady = false;

/// Whether the owned API is configured (routes depend on it).
bool get apiReady => _apiReady;

/// Validates the owned API endpoint from config. There is no SDK bootstrap;
/// repositories create their HTTP seams from the same endpoint.
Future<bool> ensureApiReady(AppConfig? config) async {
  _apiReady = config?.ownedApiBaseUrl?.isNotEmpty == true;
  return _apiReady;
}
