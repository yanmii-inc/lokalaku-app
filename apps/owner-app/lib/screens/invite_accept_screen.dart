// Staff invite acceptance (TASK-MOB-011 AC2, PRD §6.1/§6.12). A deep link
// parks the raw token in pendingInviteTokenProvider and the auth gate routes
// here:
//   signed out -> InviteJoinScreen (magic-link sign-in, TASK-MOB-002 flow)
//   signed in  -> InviteAcceptScreen: confirm membership -> accept_invite RPC
//                 -> memberships reload -> the gate lands on the staff home
//                 (inbox + notification health), skipping owner setup.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import '../data/team_repository.dart';
import '../l10n/app_localizations.dart';
import '../services/invite_link_source.dart';
import 'login_screen.dart';

/// Signed-out half: explain the invite, then reuse the existing magic-link
/// screen. When sign-in completes, AppRoot swaps to the accept screen.
class InviteJoinScreen extends ConsumerWidget {
  const InviteJoinScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.inviteJoinTitle)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.group_add_outlined,
                  size: 56, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                l10n.inviteJoinBody,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('invite-join-signin'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                ),
                child: Text(l10n.inviteJoinSignIn),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Signed-in half: one confirmation creates the membership (server-side
/// accept_invite: single-use, 48 h expiry, rate-limited).
class InviteAcceptScreen extends ConsumerStatefulWidget {
  const InviteAcceptScreen({super.key, required this.token, required this.userId});

  final String token;
  final String userId;

  @override
  ConsumerState<InviteAcceptScreen> createState() => _InviteAcceptScreenState();
}

class _InviteAcceptScreenState extends ConsumerState<InviteAcceptScreen> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _confirm() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await ref.read(teamRepositoryProvider).acceptInvite(widget.token);
      // Refresh memberships so the gate routes to the staff home (inbox +
      // notification health) instead of owner setup, then release the
      // invite gate back to the normal home flow.
      await ref
          .read(membershipControllerProvider.notifier)
          .load(widget.userId);
      if (!mounted) return;
      ref.read(pendingInviteTokenProvider.notifier).state = null;
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  void _dismiss() {
    ref.read(pendingInviteTokenProvider.notifier).state = null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.inviteJoinTitle)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.how_to_reg_outlined,
                  size: 56, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                l10n.inviteAcceptTitle,
                key: const Key('invite-accept-title'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.inviteAcceptBody,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              if (_failed) ...[
                const SizedBox(height: 16),
                Text(
                  l10n.inviteAcceptFailed,
                  key: const Key('invite-accept-error'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              if (!_failed)
                FilledButton(
                  key: const Key('invite-accept-confirm'),
                  onPressed: _busy ? null : _confirm,
                  child: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.inviteAcceptButton),
                ),
              if (_failed)
                FilledButton(
                  key: const Key('invite-accept-dismiss'),
                  onPressed: _dismiss,
                  child: Text(l10n.inviteDismiss),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
