// Notification health repository (TASK-MOB-008): device registration on
// the BACK-006 devices table (self-scoped RLS), test push through the
// push-dispatch edge function (action test_push, owner JWT), receipt
// reads, and the two whitelisted app events via log_app_event (migration
// 46). Platform probing sits behind [NotificationProbe] — the plugin
// implementation lands with TASK-OPS-004's Firebase project; until then
// the app runs [UnsupportedNotificationProbe] and the UI shows unknown.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';

import '../auth/auth_providers.dart';
import 'notification_models.dart';

/// Platform capabilities probe + settings deep-link launcher.
abstract class NotificationProbe {
  Future<DeviceProbe> probe();

  Future<bool> requestNotificationPermission();

  Future<void> openOem(OemAction action);
}

/// M001 default: reports unknown for everything. Swapped for the
/// plugin-backed probe once OPS-004 provisions the Firebase project.
class UnsupportedNotificationProbe implements NotificationProbe {
  const UnsupportedNotificationProbe();

  @override
  Future<DeviceProbe> probe() async =>
      const DeviceProbe(supported: false, brand: '', model: '', osVersion: '', platform: '');

  @override
  Future<bool> requestNotificationPermission() async => false;

  @override
  Future<void> openOem(OemAction action) async {}
}

/// FCM token front — firebase_messaging wiring arrives with OPS-004.
abstract class TokenSource {
  Future<String?> currentToken();
}

/// Backend half of notification health (interface for tests/fakes).
abstract class NotificationRepository {
  Future<DateTime?> lastPushOkAt(String userId);

  Future<bool> hasRegisteredToken(String userId);

  Future<bool> knowsToken(String userId, String token);

  Future<void> upsertDevice({
    required String userId,
    required String token,
    required String platform,
    required String model,
    required String osVersion,
  });

  Future<bool> sendTestPush(String userId);

  Future<void> logAppEvent(String businessId, String type, [Map<String, Object?> props = const {}]);
}

class SupabaseNotificationRepository implements NotificationRepository {
  SupabaseNotificationRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<DateTime?> lastPushOkAt(String userId) async {
    final rows = await _client
        .from('devices')
        .select('last_push_ok_at')
        .eq('user_id', userId)
        .order('last_push_ok_at', ascending: false, nullsFirst: false)
        .limit(1);
    if (rows.isEmpty) return null;
    final v = (rows.first as Map)['last_push_ok_at'];
    return v == null ? null : DateTime.parse(v as String).toUtc();
  }

  @override
  Future<bool> hasRegisteredToken(String userId) async {
    final rows = await _client.from('devices').select('id').eq('user_id', userId).limit(1);
    return rows.isNotEmpty;
  }

  @override
  Future<bool> knowsToken(String userId, String token) async {
    final rows = await _client
        .from('devices')
        .select('id')
        .eq('user_id', userId)
        .eq('fcm_token', token)
        .limit(1);
    return rows.isNotEmpty;
  }

  /// AC5: register/refresh the FCM token (devices.fcm_token is unique).
  @override
  Future<void> upsertDevice({
    required String userId,
    required String token,
    required String platform,
    required String model,
    required String osVersion,
  }) async {
    await _client.from('devices').upsert({
      'user_id': userId,
      'fcm_token': token,
      'platform': platform,
      'model': model,
      'os_version': osVersion,
      'last_seen_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'fcm_token');
  }

  /// AC3: §6.8 test push. Returns true when FCM accepted at least one of
  /// the caller's devices (the response's receipt is authoritative —
  /// push-dispatch also stamps devices.last_push_ok_at on ok).
  @override
  Future<bool> sendTestPush(String userId) async {
    final res = await _client.functions.invoke(
      'push-dispatch',
      body: {'action': 'test_push', 'user_id': userId},
    );
    final data = res.data as Map?;
    if (data == null) return false;
    final results = data['results'];
    if (results is Map) {
      return results.values.any((r) => r == 'ok');
    }
    return false;
  }

  /// Whitelisted app events only (token_refreshed /
  /// notification_health_failed) — migration 46 refuses anything else.
  @override
  Future<void> logAppEvent(
    String businessId,
    String type, [
    Map<String, Object?> props = const {},
  ]) async {
    await _client.rpc(
      'log_app_event',
      params: {'p_business_id': businessId, 'p_type': type, 'p_props': props},
    );
  }
}

final notificationProbeProvider = Provider<NotificationProbe>((ref) {
  if (ref.watch(demoSessionProvider) != null) {
    return DemoNotificationProbe();
  }
  return const UnsupportedNotificationProbe();
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  if (ref.watch(demoSessionProvider) != null) {
    return DemoNotificationRepository();
  }
  return SupabaseNotificationRepository(Supabase.instance.client);
});

/// AC5 bootstrap: on app start, register the current token and log
/// token_refreshed only when it actually changed (the devices table is the
/// memory). No-op without a token (token source not wired until OPS-004).
class NotificationBootstrap {
  NotificationBootstrap(this._repo, this._tokenSource);

  final NotificationRepository _repo;
  final TokenSource _tokenSource;

  /// Returns true when the token was new (a token_refreshed event fired).
  Future<bool> syncToken({
    required String userId,
    required String businessId,
    required String platform,
    required String model,
    required String osVersion,
  }) async {
    final token = await _tokenSource.currentToken();
    if (token == null || token.isEmpty) return false;
    final isNew = !(await _repo.knowsToken(userId, token));
    await _repo.upsertDevice(
      userId: userId,
      token: token,
      platform: platform,
      model: model,
      osVersion: osVersion,
    );
    if (isNew) {
      await _repo.logAppEvent(businessId, 'token_refreshed', {
        'platform': platform,
        'model': model,
      });
    }
    return isNew;
  }
}

/// Probe + receipt state for the health screen (and the home warning).
/// Unhealthy sessions log notification_health_failed once (with brand,
/// §12) — reachability quality is a first-class signal (PRD §1.3).
final notificationHealthProvider = FutureProvider.autoDispose.family<NotificationHealth, String>((
  ref,
  businessId,
) async {
  final probe = ref.watch(notificationProbeProvider);
  final repo = ref.watch(notificationRepositoryProvider);
  final userId = ref.watch(authUidProvider);
  final snapshot = await probe.probe();
  final lastOk = await repo.lastPushOkAt(userId);
  final health = NotificationHealth(probe: snapshot, lastPushOkAt: lastOk);
  if (health.isUnknown) return health;
  if (!health.isHealthy && !ref.read(healthFailureLoggedProvider)) {
    ref.read(healthFailureLoggedProvider.notifier).state = true;
    unawaited(
      repo.logAppEvent(businessId, 'notification_health_failed', {
        'brand': snapshot.oemBrand.name,
        'model': snapshot.model,
      }),
    );
  }
  return health;
});

/// Session flag: notification_health_failed is logged at most once per
/// session even if the health screen rebuilds unhealthy repeatedly.
final healthFailureLoggedProvider = StateProvider<bool>((ref) => false);
