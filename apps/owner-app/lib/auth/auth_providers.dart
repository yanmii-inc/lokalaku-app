// Providers wiring auth + memberships to Supabase (TASK-MOB-002). Every
// dependency sits behind an interface so tests override these providers.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../bootstrap.dart';
import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import '../providers/config_provider.dart';
import 'auth_controller.dart';
import 'auth_gateway.dart';
import 'membership_loader.dart';

/// https origin the magic link redirects back into (the Android app link;
/// must be allow-listed in Supabase Auth and served with assetlinks.json).
const String kDefaultAppLinkOrigin = 'https://app.lokalaku.id';

/// Current user id for RLS-pinned writes (messages.sender_user_id must
/// equal auth.uid() per the BACK-002 insert policy).
final authUidProvider = Provider<String>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return demo.userId;
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) {
    throw StateError('authUidProvider read while signed out');
  }
  return user.id;
});

/// Safe nullable variant for screens that can render before/without an auth
/// session (shell previews, tests, demo entry).
final currentUserIdProvider = Provider<String?>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return demo.userId;
  if (supabaseReady) {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) return user.id;
  }
  final auth = ref.watch(authControllerProvider);
  if (auth is Authenticated) return auth.userId;
  return null;
});

final authGatewayProvider = Provider<AuthGateway>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) {
    return DemoAuthGateway(
      userId: demo.userId,
      onSignOut: () => ref.read(demoSessionProvider.notifier).exit(),
    );
  }
  if (!supabaseReady) return const NoopAuthGateway();
  return SupabaseAuthGateway(Supabase.instance.client);
});

final membershipLoaderProvider = Provider<MembershipLoader>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) {
    return (String userId) async => [
      BusinessMembership(businessId: 'demo-biz-1', role: demo.role.name),
    ];
  }
  if (!supabaseReady) return (String userId) async => const [];
  final client = Supabase.instance.client;
  return (String userId) async {
    final rows = await client
        .from('business_members')
        .select('business_id, role')
        .eq('user_id', userId)
        .eq('status', 'active');
    return rows
        .map<BusinessMembership>(
          (r) =>
              BusinessMembership(businessId: r['business_id'] as String, role: r['role'] as String),
        )
        .toList();
  };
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
