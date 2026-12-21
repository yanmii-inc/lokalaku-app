// Providers wiring auth + memberships to the owned API (TASK-MOB-002). Every
// dependency sits behind an interface so tests override these providers.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import '../providers/config_provider.dart';
import 'auth_controller.dart';
import 'auth_gateway.dart';
import 'membership_loader.dart';

/// https origin the magic link redirects back into (the Android app link).
const String kDefaultAppLinkOrigin = 'https://app.lokalaku.id';

/// Current user id for caller-pinned writes.
final authUidProvider = Provider<String>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return demo.userId;
  final ownedUser = ref.watch(rustUserIdProvider);
  if (ownedUser != null) return ownedUser;
  throw StateError('authUidProvider read while signed out');
});

/// Safe nullable variant for screens that can render before/without an auth
/// session (shell previews, tests, demo entry).
final currentUserIdProvider = Provider<String?>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return demo.userId;
  final auth = ref.watch(authControllerProvider);
  if (auth is Authenticated) return auth.userId;
  final ownedUser = ref.watch(rustUserIdProvider);
  if (ownedUser != null) return ownedUser;
  return null;
});

final rustUserIdProvider = StateProvider<String?>((ref) => null);

final authGatewayProvider = Provider<AuthGateway>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) {
    return DemoAuthGateway(
      userId: demo.userId,
      onSignOut: () => ref.read(demoSessionProvider.notifier).exit(),
    );
  }
  final ownedApi = ref.watch(configProvider).valueOrNull?.ownedApiBaseUrl;
  if (ownedApi != null && ownedApi.isNotEmpty) {
    return RustAuthGateway(
      baseUrl: ownedApi,
      onToken: (token, userId) {
        ref.read(rustSessionTokenProvider.notifier).state = token;
        ref.read(rustUserIdProvider.notifier).state = userId;
      },
    );
  }
  return const NoopAuthGateway();
});

final membershipLoaderProvider = Provider<MembershipLoader>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) {
    return (String userId) async => [
      BusinessMembership(businessId: 'demo-biz-1', role: demo.role.name),
    ];
  }
  final ownedApi = ref.watch(configProvider).valueOrNull?.ownedApiBaseUrl;
  if (ownedApi != null && ownedApi.isNotEmpty) {
    final api = ref.watch(rustApiClientProvider);
    if (api == null) return (String userId) async => const [];
    return (String userId) async {
      final profile = await api.get('/auth/me');
      return [
        for (final membership in (profile['memberships'] as List<dynamic>? ?? const []))
          BusinessMembership(
            businessId: membership['business_id'] as String,
            role: membership['role'] as String,
          ),
      ];
    };
  }
  return (String userId) async => const [];
});

final authControllerProvider = StateNotifierProvider<AuthController, AuthUi>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) {
    return DemoAuthController(
      gateway: ref.watch(authGatewayProvider),
      redirectOrigin: kDefaultAppLinkOrigin,
      userId: demo.userId,
    );
  }
  final config = ref.watch(configProvider).valueOrNull;
  return AuthController(
    gateway: ref.watch(authGatewayProvider),
    redirectOrigin: config?.endpoints.appLinkOrigin ?? kDefaultAppLinkOrigin,
  );
});

class MembershipController extends StateNotifier<MembershipUi> {
  MembershipController(this._loader) : super(const MembershipsLoading());

  final MembershipLoader _loader;
  String? _userId;

  Future<void> load(String userId) async {
    _userId = userId;
    await _refresh();
  }

  /// Re-fetch for the last-loaded user (e.g. right after create_business
  /// so the gate re-routes to home without a restart).
  Future<void> reload() => _refresh();

  Future<void> _refresh() async {
    final userId = _userId;
    if (userId == null) return;
    try {
      final items = await _loader(userId);
      state = items.isEmpty ? const MembershipsNone() : MembershipsReady(items);
    } catch (_) {
      // Never dead-end: setup screen offers the next step.
      state = const MembershipsNone();
    }
  }
}

final membershipControllerProvider = StateNotifierProvider<MembershipController, MembershipUi>(
  (ref) => MembershipController(ref.watch(membershipLoaderProvider)),
);
