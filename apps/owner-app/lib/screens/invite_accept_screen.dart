// Staff invite acceptance (TASK-MOB-011 AC2, PRD §6.1/§6.12). A deep link
// parks the raw token in pendingInviteTokenProvider and the auth gate routes
// here:
//   signed out -> InviteJoinScreen (magic-link sign-in, TASK-MOB-002 flow)
//   signed in  -> InviteAcceptScreen: confirm membership -> accept_invite RPC
//                 -> memberships reload -> the gate lands on the staff home
//                 (inbox + notification health), skipping owner setup.
//
// TASK-MOB-049: Counterline surfaces, Fraunces headings, pine primary actions
// and custom icons; all existing keys and flows stay unchanged.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import '../data/team_repository.dart';
import '../design_system/design_system.dart';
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
    final colors = context.counterlineColors;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.inviteJoinTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AppSurface(
                key: const Key('invite-join-card'),
                radius: AppRadii.xxl,
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: CounterlineIcon(
                          CounterlineIcons.team,
                          size: 30,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.inviteJoinBody,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyLg.copyWith(color: colors.onSurface),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppPrimaryButton(
                      key: const Key('invite-join-signin'),
                      label: l10n.inviteJoinSignIn,
                      onPressed: () => Navigator.of(
                        context,
                      ).push(MaterialPageRoute(builder: (_) => const LoginScreen())),
                    ),
                  ],
                ),
              ),
            ),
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
      await ref.read(membershipControllerProvider.notifier).load(widget.userId);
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
    final colors = context.counterlineColors;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.inviteJoinTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AppSurface(
                key: const Key('invite-accept-card'),
                radius: AppRadii.xxl,
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: CounterlineIcon(
                          CounterlineIcons.verified,
                          size: 30,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.inviteAcceptTitle,
                      key: const Key('invite-accept-title'),
                      textAlign: TextAlign.center,
                      style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      l10n.inviteAcceptBody,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMd.copyWith(color: colors.onSurfaceVariant),
                    ),
                    if (_failed) ...[
                      const SizedBox(height: AppSpacing.lg),
                      AppSurface(
                        tone: AppSurfaceTone.danger,
                        radius: AppRadii.md,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Text(
                          l10n.inviteAcceptFailed,
                          key: const Key('invite-accept-error'),
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMd.copyWith(color: colors.onErrorContainer),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    if (!_failed)
                      AppPrimaryButton(
                        key: const Key('invite-accept-confirm'),
                        label: l10n.inviteAcceptButton,
                        loading: _busy,
                        onPressed: _busy ? null : _confirm,
                      ),
                    if (_failed)
                      AppPrimaryButton(
                        key: const Key('invite-accept-dismiss'),
                        label: l10n.inviteDismiss,
                        onPressed: _dismiss,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
