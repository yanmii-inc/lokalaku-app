// Bootstrap helpers (TASK-MOB-001): keeps Supabase init out of main so tests
// can exercise config handling without initializing the SDK.
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';

bool _initialized = false;

/// Whether Supabase is live (routes depend on it).
bool get supabaseReady => _initialized;

/// Initializes Supabase from the fetched config. Returns false when config is
/// missing (offline first run) — the app then shows the retry screen.
Future<bool> ensureSupabaseInitialized(AppConfig? config) async {
  if (_initialized) return true;
  final url = config?.supabaseUrl;
  final key = config?.supabasePublishableKey;
  if (url == null || key == null) return false;
  await Supabase.initialize(url: url, publishableKey: key);
  _initialized = true;
  return true;
}
