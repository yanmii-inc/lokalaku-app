// Root navigation (TASK-MOB-002): auth state chooses login vs the
// membership gate; the gate loads memberships once per authentication and
// routes to business setup when there is nothing to activate (AC2). The
// locale preference (AC4) persists through the Storage abstraction and
// falls back to the config default.
//
// TASK-MOB-011: a captured invite deep link (raw token parked by main()'s
// link subscription) routes into the staff join path — sign in first, then
// confirm membership; afterwards the gate lands on the staff home.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth/auth_controller.dart';
import 'auth/auth_providers.dart';
import 'auth/membership_loader.dart';
import 'demo/demo_mode.dart';
import 'demo/demo_shell.dart';
import 'providers/config_provider.dart';
import 'screens/business_setup_screen.dart';
import 'screens/home_screen.dart';
import 'screens/invite_accept_screen.dart';
import 'screens/login_screen.dart';
import 'services/invite_link_source.dart';

class AppRoot extends ConsumerWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final inviteToken = ref.watch(pendingInviteTokenProvider);
    if (auth is Authenticated) {
      if (inviteToken != null) {
        return InviteAcceptScreen(token: inviteToken, userId: auth.userId);
      }
      return _MembershipGate(userId: auth.userId);
    }
    if (inviteToken != null) {
      return const InviteJoinScreen();
    }
    return const LoginScreen();
  }
}

class _MembershipGate extends ConsumerStatefulWidget {
  const _MembershipGate({required this.userId});
  final String userId;

  @override
  ConsumerState<_MembershipGate> createState() => _MembershipGateState();
}

class _MembershipGateState extends ConsumerState<_MembershipGate> {
  bool _requested = false;

  @override
  void initState() {
    super.initState();
    // One load per authentication; a ref.watch here would re-trigger on
    // every controller state update.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _requested) return;
      _requested = true;
      ref.read(membershipControllerProvider.notifier).load(widget.userId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(membershipControllerProvider);
    switch (state) {
      case MembershipsLoading():
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case MembershipsNone():
        return const BusinessSetupScreen();
      case MembershipsReady():
        // TASK-MOB-042: an active demo session gets the role-aware demo
        // shell; production memberships keep the existing home hub.
        final demo = ref.watch(demoSessionProvider);
        if (demo != null) {
          return DemoShell(
            key: ValueKey('demo-shell-${demo.generation}'),
            businessId: state.active.businessId,
            role: demo.role,
          );
        }
        return HomeScreen(active: state.active);
    }
  }
}

/// Locale preference (AC4): persisted via Storage; null = use the config
/// default locale.
class LocaleController extends AsyncNotifier<Locale?> {
  static const _key = 'locale.pref';

  @override
  Future<Locale?> build() async {
    final storage = await ref.watch(storageProvider.future);
    final saved = await storage.read(_key);
    if (saved != null && (saved == 'id' || saved == 'en')) {
      return Locale(saved);
    }
    return null;
  }

  Future<void> set(Locale locale) async {
    state = AsyncData(locale);
    final storage = await ref.watch(storageProvider.future);
    await storage.write(_key, locale.languageCode);
  }
}

final localeProvider = AsyncNotifierProvider<LocaleController, Locale?>(LocaleController.new);
