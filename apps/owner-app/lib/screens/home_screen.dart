// Home shell for a signed-in member: inbox entry (TASK-MOB-007), the
// profile editor (TASK-MOB-003), locale toggle (AC4), sign-out and the
// account-deletion entry point (AC3, route stub).
//
// TASK-MOB-011 (§6.12): the roster is role-gated. Owners get profile edit,
// generate, publish, insights, settings and the team screen; staff get the
// inbox + notification health check (skipping owner setup) plus the
// self-leave entry point. The server enforces permissions regardless.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app.dart';
import '../auth/auth_providers.dart';
import '../auth/membership_loader.dart';
import '../data/notification_repository.dart';
import '../data/team_repository.dart';
import '../demo/demo_mode.dart';
import '../features/generation/generation_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/publish/publish_screen.dart';
import '../features/settings/settings_screen.dart';
import '../l10n/app_localizations.dart';
import '../services/on_duty_service_monitor.dart';
import 'inbox_screen.dart';
import 'notification_health_screen.dart';
import 'profile_editor_screen.dart';
import 'team_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.active});

  final ActiveMembership active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final locale = ref.watch(localeProvider).value;
    final demoSession = ref.watch(demoSessionProvider);
    final isOwner = active.role == 'owner';

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          PopupMenuButton<String>(
            onSelected: (code) {
              ref.read(localeProvider.notifier).set(Locale(code));
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'id', child: Text('Bahasa Indonesia')),
              const PopupMenuItem(value: 'en', child: Text('English')),
            ],
            icon: Text((locale?.languageCode ?? 'id').toUpperCase()),
          ),
          PopupMenuButton<String>(
            onSelected: (action) {
              if (action == 'logout') {
                ref.read(authControllerProvider.notifier).signOut();
              }
              // 'delete_account' is the route stub (AC3); the confirmation
              // + edge-function flow ships with account management.
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'logout', child: Text(l10n.signOut)),
              PopupMenuItem(value: 'delete_account', child: Text(l10n.deleteAccount)),
            ],
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (demoSession != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    key: const Key('demo-banner'),
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'DEMO (${demoSession.role == DemoRole.owner ? 'Owner' : 'Staff'})',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          TextButton(
                            key: const Key('demo-reset'),
                            onPressed: () => ref.read(demoSessionProvider.notifier).reset(),
                            child: const Text('Reset Demo'),
                          ),
                          TextButton(
                            key: const Key('demo-exit'),
                            onPressed: () => ref.read(demoSessionProvider.notifier).exit(),
                            child: const Text('Exit Demo'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Text(active.businessId),
              _healthWarning(context, ref, l10n, active.businessId),
              // TASK-MOB-012 AC3: both roles can be on duty — availability is
              // per member, the server aggregates it for routing.
              OnDutyToggle(businessId: active.businessId),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('home-inbox'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => InboxScreen(businessId: active.businessId)),
                ),
                icon: const Icon(Icons.forum_outlined),
                label: Text(l10n.inboxTitle),
              ),
              const SizedBox(height: 16),
              // Staff land here with the notification health check one tap
              // away (§6.1: invite acceptance lands on inbox + health check).
              if (!isOwner)
                FilledButton.icon(
                  key: const Key('home-health'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => NotificationHealthScreen(businessId: active.businessId),
                    ),
                  ),
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: Text(l10n.healthTitle),
                ),
              // AC4: owner-only surfaces are hidden for staff — the server
              // enforces permissions regardless (§6.12).
              if (isOwner) ...[
                FilledButton.icon(
                  key: const Key('home-team'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => TeamScreen(businessId: active.businessId)),
                  ),
                  icon: const Icon(Icons.group_outlined),
                  label: Text(l10n.teamTitle),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const Key('home-edit-profile'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ProfileEditorScreen(businessId: active.businessId),
                    ),
                  ),
                  icon: const Icon(Icons.store),
                  label: Text(l10n.profileTitle),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const Key('home-generate'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GenerationScreen(businessId: active.businessId),
                    ),
                  ),
                  icon: const Icon(Icons.auto_awesome),
                  label: Text(l10n.generateTitle),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const Key('home-publish'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => PublishScreen(businessId: active.businessId)),
                  ),
                  icon: const Icon(Icons.public),
                  label: Text(l10n.publishTitle),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const Key('home-insights'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => InsightsScreen(businessId: active.businessId),
                    ),
                  ),
                  icon: const Icon(Icons.insights_outlined),
                  label: Text(l10n.insightsTitle),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const Key('home-settings'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SettingsScreen(businessId: active.businessId),
                    ),
                  ),
                  icon: const Icon(Icons.settings_outlined),
                  label: Text(l10n.settingsTitle),
                ),
              ],
              // AC5: staff self-leave (§6.12 "a staff member can also leave a
              // business by themselves"); the server's last-owner guard makes
              // this a staff-only surface.
              if (!isOwner) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  key: const Key('home-leave'),
                  onPressed: () => _confirmLeave(context, ref, l10n),
                  icon: const Icon(Icons.logout),
                  label: Text(l10n.leaveBusiness),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// AC5: self-leave with confirmation. After leaving, a staff account has
  /// no membership left — return to sign-in rather than the owner setup
  /// flow (memberships reload drives the gate; empty → sign out).
  Future<void> _confirmLeave(BuildContext context, WidgetRef ref, AppLocalizations l10n) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('leave-confirm-dialog'),
        title: Text(l10n.leaveConfirmTitle),
        content: Text(l10n.leaveConfirmBody),
        actions: [
          TextButton(
            key: const Key('leave-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('leave-confirm-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.leaveConfirmButton),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(teamRepositoryProvider).leaveBusiness(active.businessId);
    } catch (_) {
      // Last-owner guard or network: stay put and say so.
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.error)));
      }
      return;
    }
    await ref.read(membershipControllerProvider.notifier).reload();
    if (!context.mounted) return;
    if (ref.read(membershipControllerProvider) is! MembershipsReady) {
      await ref.read(authControllerProvider.notifier).signOut();
    }
  }

  /// AC4: persistent warning while the device is known-unhealthy; unknown
  /// states (no probe wired yet) stay quiet. Tap opens the health screen.
  Widget _healthWarning(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    String businessId,
  ) {
    final health = ref.watch(notificationHealthProvider(businessId));
    return health.maybeWhen(
      data: (h) => (h.isUnknown || h.isHealthy)
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Card(
                key: const Key('home-health-warning'),
                color: Theme.of(context).colorScheme.errorContainer,
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => NotificationHealthScreen(businessId: businessId),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.notification_important,
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            l10n.healthWarning,
                            style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
      orElse: () => const SizedBox.shrink(),
    );
  }
}

/// "Saya siap menerima panggilan" (TASK-MOB-012 AC3, PRD §6.5): optimistic
/// on-duty toggle for both roles. The switch flips immediately, the server
/// write (business_members.on_duty, migration 52 grant) is the truth — on
/// success the provider is refetched and the persistent notification is
/// started/stopped; on failure the switch rolls back and a snack says so.
/// Renders nothing while the flag is loading or failed, so the home hub
/// never depends on it.
class OnDutyToggle extends ConsumerStatefulWidget {
  const OnDutyToggle({super.key, required this.businessId});

  final String businessId;

  @override
  ConsumerState<OnDutyToggle> createState() => _OnDutyToggleState();
}

class _OnDutyToggleState extends ConsumerState<OnDutyToggle> {
  /// Non-null while a write is in flight — it wins over the provider so the
  /// switch reflects the tap before the server answers.
  bool? _optimistic;

  /// Last value the server reported; keeps the switch steady through the
  /// post-write refetch (no shrink flash) and across invalidations.
  bool? _lastKnown;
  bool _monitorChecked = false;

  String get _businessId => widget.businessId;

  @override
  void initState() {
    super.initState();
    // A member who was already on duty when the app opens still needs the
    // persistent notification (process restarts lose the service).
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncMonitor());
  }

  Future<void> _syncMonitor() async {
    if (_monitorChecked || !mounted) return;
    _monitorChecked = true;
    try {
      // Await the read: at post-frame time the provider is usually still
      // loading, so valueOrNull would see nothing.
      final on = await ref.read(myOnDutyProvider(_businessId).future);
      if (!mounted || !on) return;
      final l10n = AppLocalizations.of(context);
      await ref.read(onDutyServiceMonitorProvider).start(title: l10n?.onDutyReady ?? 'Lokalaku');
    } catch (_) {
      // The flag is unreachable (offline/signed out) — no notification
      // either; the health screen is the place that surfaces this.
    }
  }

  Future<void> _toggle(bool value) async {
    if (_optimistic != null) return; // one write at a time
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final monitor = ref.read(onDutyServiceMonitorProvider);
    setState(() => _optimistic = value);
    try {
      await ref.read(teamRepositoryProvider).setOnDuty(_businessId, value);
      // The server state is authoritative (a teammate or admin may have
      // flipped it meanwhile) — reread before showing it again.
      ref.invalidate(myOnDutyProvider(_businessId));
      await ref.read(myOnDutyProvider(_businessId).future);
      if (!mounted) return;
      setState(() => _optimistic = null);
      _monitorChecked = true;
      if (value) {
        await monitor.start(title: l10n.onDutyReady);
      } else {
        await monitor.stop();
      }
    } catch (_) {
      if (!mounted) return;
      // Rollback: with the optimistic override gone the switch shows the
      // last server state again.
      setState(() => _optimistic = null);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.onDutyUpdateFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final duty = ref.watch(myOnDutyProvider(_businessId));
    final serverValue = duty.valueOrNull;
    if (serverValue != null) _lastKnown = serverValue;
    final shown = _optimistic ?? _lastKnown;
    // First load, or the flag is unreachable (signed out / offline): the
    // home hub must not depend on the toggle.
    if (shown == null || duty.hasError) {
      return const SizedBox.shrink();
    }
    return SwitchListTile(
      key: const Key('home-on-duty'),
      value: shown,
      // One in-flight write at a time — the optimistic value is shown.
      onChanged: _optimistic != null ? null : _toggle,
      title: Text(l10n.onDutyReady),
      secondary: Icon(
        shown ? Icons.notifications_active : Icons.notifications_off,
        color: shown ? Theme.of(context).colorScheme.primary : null,
      ),
    );
  }
}
