// Demo-only tab bodies for the role shell (TASK-MOB-042, slices S5–S7).
//
// Everything here reads demo fixtures through the existing repositories and
// providers; nothing writes to a production service. The screens are
// intentionally thin: they summarise readiness, coverage, and account
// options, and push the existing detail screens for edits.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app.dart';
import '../auth/auth_providers.dart';
import '../auth/membership_loader.dart';
import '../data/profile_repository.dart';
import '../data/publish_repository.dart';
import '../data/team_repository.dart';
import '../design_system/design_system.dart';
import '../features/calls/on_call_screen.dart';
import '../features/calls/voice_call_controller.dart';
import '../features/generation/generation_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/publish/publish_screen.dart';
import '../features/settings/settings_screen.dart';
import '../l10n/app_localizations.dart';
import '../screens/home_screen.dart';
import '../screens/notification_health_screen.dart';
import '../screens/photos_screen.dart';
import '../screens/profile_editor_screen.dart';
import '../screens/team_screen.dart';
import 'demo_mode.dart';
import 'demo_shell.dart';
import 'demo_site_preview.dart';

/// Demo-only reads so the hub can show publish readiness without starting a
/// controller. The site state read is a pure read of the overridden demo
/// repository; site content is shared with the publish preview.
final demoSiteStateProvider = FutureProvider.autoDispose.family<SiteState?, String>(
  (ref, businessId) => ref.watch(publishRepositoryProvider).load(businessId),
);

void _push(BuildContext context, Widget page) {
  pushAppDetail<void>(context, (_) => page);
}

// ===== Bisnis (owner) =====

class BusinessTab extends ConsumerWidget {
  const BusinessTab({super.key, required this.businessId});

  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final role = ref.watch(demoSessionProvider)?.role;
    if (role != null && role != DemoRole.owner) {
      return const OwnerOnlyNotice();
    }

    final profile = ref.watch(profileProvider(businessId));
    final content = ref.watch(demoSiteContentProvider(businessId));
    final site = ref.watch(demoSiteStateProvider(businessId));

    return ListView(
      key: const Key('business-tab'),
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        profile.when(
          loading: () => const AppSurface(
            child: SizedBox(height: 72, child: Center(child: CircularProgressIndicator())),
          ),
          error: (_, __) => AppSurface(
            tone: AppSurfaceTone.danger,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.error),
                const SizedBox(height: AppSpacing.sm),
                AppSecondaryButton(
                  label: l10n.retry,
                  onPressed: () => ref.invalidate(profileProvider(businessId)),
                ),
              ],
            ),
          ),
          data: (p) => AppSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: Theme.of(context).textTheme.titleMedium),
                if (p.category.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(p.category, style: Theme.of(context).textTheme.bodySmall),
                ],
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    AppStatusBadge(
                      label: isBusinessOpen(p, DateTime.now())
                          ? l10n.previewOpenNow
                          : l10n.previewClosed,
                      tone: isBusinessOpen(p, DateTime.now())
                          ? AppStatusTone.positive
                          : AppStatusTone.neutral,
                      icon: isBusinessOpen(p, DateTime.now())
                          ? Icons.check_circle_outline
                          : Icons.schedule,
                    ),
                    AppStatusBadge(
                      label: _reachabilityLabel(context, ref, l10n, businessId),
                      tone: AppStatusTone.neutral,
                      icon: Icons.groups_outlined,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.businessReadiness, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        AppSurface(
          key: const Key('business-readiness'),
          child: Column(
            children: [
              profile.when(
                loading: () => const _ReadinessRow(done: false, label: '…', pending: true),
                error: (_, __) =>
                    _ReadinessRow(done: false, label: l10n.businessReadinessProfileMissing),
                data: (p) => Column(
                  children: [
                    _ReadinessRow(
                      done: p.isComplete,
                      label: p.isComplete
                          ? l10n.businessReadinessProfile
                          : l10n.businessReadinessProfileMissing,
                    ),
                    _ReadinessRow(
                      done: p.hours.isNotEmpty && p.lat != null && p.lng != null,
                      label: l10n.businessReadinessHours,
                    ),
                  ],
                ),
              ),
              content.when(
                loading: () => const _ReadinessRow(done: false, label: '…', pending: true),
                error: (_, __) =>
                    _ReadinessRow(done: false, label: l10n.businessReadinessContentMissing),
                data: (c) => _ReadinessRow(
                  done: c != null,
                  label: c == null
                      ? l10n.businessReadinessContentMissing
                      : l10n.businessReadinessContent,
                ),
              ),
              site.when(
                loading: () => const _ReadinessRow(done: false, label: '…', pending: true),
                error: (_, __) => _ReadinessRow(done: false, label: l10n.siteStatusFailed),
                data: (s) => _ReadinessRow(
                  done: s?.isPublished ?? false,
                  label: _siteStatusLabel(l10n, s),
                  failed: s?.buildStatus == 'failed',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _NavRow(
          key: const Key('business-row-profile'),
          icon: Icons.storefront_outlined,
          label: l10n.profileTitle,
          onTap: () => _push(context, ProfileEditorScreen(businessId: businessId)),
        ),
        _NavRow(
          key: const Key('business-row-photos'),
          icon: Icons.photo_library_outlined,
          label: l10n.businessServicesPhotos,
          onTap: () => _push(context, PhotosScreen(businessId: businessId)),
        ),
        _NavRow(
          key: const Key('business-row-content'),
          icon: Icons.auto_awesome,
          label: l10n.businessContent,
          onTap: () => _push(context, GenerationScreen(businessId: businessId)),
        ),
        _NavRow(
          key: const Key('business-row-publish'),
          icon: Icons.public,
          label: l10n.businessPublish,
          onTap: () => _push(context, PublishScreen(businessId: businessId)),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  String _siteStatusLabel(AppLocalizations l10n, SiteState? site) {
    if (site == null) return l10n.siteStatusDraft;
    if (site.buildStatus == 'failed') return l10n.siteStatusFailed;
    if (site.buildStatus == 'building' || site.buildStatus == 'queued') {
      return l10n.siteStatusBuilding;
    }
    return site.isPublished ? l10n.siteStatusPublished : l10n.siteStatusDraft;
  }
}

/// Reachability is "at least one member is on duty", never "the shop is open".
String _reachabilityLabel(
  BuildContext context,
  WidgetRef ref,
  AppLocalizations l10n,
  String businessId,
) {
  final members = ref.watch(teamMembersProvider(businessId)).valueOrNull;
  if (members == null) return l10n.teamReachabilityNone;
  return members.any((m) => m.onDuty) ? l10n.teamReachabilityReady : l10n.teamReachabilityNone;
}

class _ReadinessRow extends StatelessWidget {
  const _ReadinessRow({
    required this.done,
    required this.label,
    this.failed = false,
    this.pending = false,
  });

  final bool done;
  final String label;
  final bool failed;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final icon = pending
        ? Icons.more_horiz
        : failed
        ? Icons.error_outline
        : done
        ? Icons.check_circle_outline
        : Icons.radio_button_unchecked;
    final color = failed
        ? AppColors.error
        : done
        ? AppColors.forest
        : AppColors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: done || failed ? AppColors.ink : AppColors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

// ===== Tim (owner) =====

class TeamTab extends ConsumerWidget {
  const TeamTab({super.key, required this.businessId});

  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final role = ref.watch(demoSessionProvider)?.role;
    if (role != null && role != DemoRole.owner) {
      return const OwnerOnlyNotice();
    }

    final members = ref.watch(teamMembersProvider(businessId));
    final invites = ref.watch(pendingInvitesProvider(businessId));

    return ListView(
      key: const Key('team-tab'),
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        // Duty is daily operational state for both roles; the owner sees it
        // here, staff have the Ketersediaan destination.
        OnDutyToggle(businessId: businessId),
        const SizedBox(height: AppSpacing.xs),
        Text(
          _reachabilityLabel(context, ref, l10n, businessId),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.teamMembersTitle, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        members.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, __) => AppSurface(
            tone: AppSurfaceTone.danger,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.error),
                const SizedBox(height: AppSpacing.sm),
                AppSecondaryButton(
                  label: l10n.retry,
                  onPressed: () => ref.invalidate(teamMembersProvider(businessId)),
                ),
              ],
            ),
          ),
          data: (list) {
            if (list.isEmpty) {
              return Text(l10n.teamReachabilityNone);
            }
            return Column(
              children: [
                for (final m in list)
                  ListTile(
                    key: Key('team-member-${m.userId}'),
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      child: Text(m.displayName.isEmpty ? '?' : m.displayName[0].toUpperCase()),
                    ),
                    title: Text(m.displayName, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                      '${m.role == 'owner' ? l10n.demoRoleOwner : l10n.demoRoleStaff}'
                      ' · ${m.onDuty ? l10n.onDuty : l10n.offDuty}',
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        invites.maybeWhen(
          data: (list) => list.isEmpty
              ? const SizedBox.shrink()
              : Text(
                  l10n.teamPendingInvitesCount(list.length),
                  key: const Key('team-pending-invites'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
          orElse: () => const SizedBox.shrink(),
        ),
        const SizedBox(height: AppSpacing.md),
        AppPrimaryButton(
          key: const Key('team-manage'),
          label: l10n.teamManage,
          icon: Icons.group_add_outlined,
          onPressed: () => _push(context, TeamScreen(businessId: businessId)),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

// ===== Ketersediaan (staff) =====

class AvailabilityTab extends ConsumerStatefulWidget {
  const AvailabilityTab({super.key, required this.businessId});

  final String businessId;

  @override
  ConsumerState<AvailabilityTab> createState() => _AvailabilityTabState();
}

class _AvailabilityTabState extends ConsumerState<AvailabilityTab> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ListView(
      key: const Key('availability-tab'),
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(l10n.availabilityBody, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: AppSpacing.sm),
        OnDutyToggle(businessId: widget.businessId),
        const SizedBox(height: AppSpacing.xs),
        Text(
          _reachabilityLabel(context, ref, l10n, widget.businessId),
          key: const Key('availability-reachability'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.lg),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.notifications_active_outlined),
          title: Text(l10n.healthTitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _push(context, NotificationHealthScreen(businessId: widget.businessId)),
        ),
        const SizedBox(height: AppSpacing.md),
        AppSecondaryButton(
          key: const Key('availability-leave'),
          label: l10n.leaveBusiness,
          icon: Icons.logout,
          expand: true,
          onPressed: _confirmLeave,
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  Future<void> _confirmLeave() async {
    final l10n = AppLocalizations.of(context)!;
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
    if (ok != true || !mounted) return;
    try {
      await ref.read(teamRepositoryProvider).leaveBusiness(widget.businessId);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.error)));
      return;
    }
    await ref.read(membershipControllerProvider.notifier).reload();
    if (!mounted) return;
    if (ref.read(membershipControllerProvider) is! MembershipsReady) {
      await ref.read(authControllerProvider.notifier).signOut();
    }
  }
}

// ===== Lainnya =====

class MoreTab extends ConsumerWidget {
  const MoreTab({super.key, required this.businessId, required this.isOwner});

  final String businessId;
  final bool isOwner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final locale = ref.watch(localeProvider).valueOrNull;
    final demoSession = ref.watch(demoSessionProvider);

    return ListView(
      key: const Key('more-tab'),
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (isOwner)
          _NavRow(
            key: const Key('more-insights'),
            icon: Icons.insights_outlined,
            label: l10n.insightsTitle,
            onTap: () => _push(context, InsightsScreen(businessId: businessId)),
          ),
        _NavRow(
          key: const Key('more-health'),
          icon: Icons.notifications_active_outlined,
          label: l10n.healthTitle,
          onTap: () => _push(context, NotificationHealthScreen(businessId: businessId)),
        ),
        // Demo-only On-Call preview for TASK-MOB-050. Demo mode is already
        // opt-in and offline; production entry points stay behind
        // voiceCallsEnabledProvider (feature flag + device gate).
        if (demoSession != null)
          _NavRow(
            key: const Key('more-on-call-demo'),
            icon: Icons.phone_in_talk_outlined,
            label: l10n.callOnCallDemo,
            onTap: () => _openOnCallDemo(context, ref),
          ),
        if (isOwner)
          _NavRow(
            key: const Key('more-settings'),
            icon: Icons.settings_outlined,
            label: l10n.settingsTitle,
            onTap: () => _push(context, SettingsScreen(businessId: businessId)),
          ),
        const Divider(height: AppSpacing.xl),
        Text(l10n.moreAccountLanguage, style: Theme.of(context).textTheme.titleMedium),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.language),
          title: Text(l10n.moreLanguage),
          trailing: PopupMenuButton<String>(
            key: const Key('more-language'),
            onSelected: (code) {
              ref.read(localeProvider.notifier).set(Locale(code));
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'id', child: Text('Bahasa Indonesia')),
              PopupMenuItem(value: 'en', child: Text('English')),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Text((locale?.languageCode ?? 'id').toUpperCase()),
            ),
          ),
        ),
        ListTile(
          key: const Key('more-sign-out'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.logout),
          title: Text(l10n.signOut),
          onTap: () => ref.read(authControllerProvider.notifier).signOut(),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  /// Builds a local incoming call from the demo fixtures and opens the
  /// full-screen On-Call preview. No network or signaling is involved.
  void _openOnCallDemo(BuildContext context, WidgetRef ref) {
    final demo = ref.read(demoSessionProvider);
    if (demo == null) return;
    final store = demo.store;
    final profile = store.profile;
    final conversation = store.conversations.isNotEmpty ? store.conversations.first : null;
    final pending = store.callbacks.where((c) => c.isNew).toList();
    final callback = pending.isNotEmpty ? pending.first : null;
    final visitorId = conversation?.visitorId ?? 'demo-call-visitor';
    final visitorName = conversation?.visitorName ?? 'Pengunjung Contoh 1';
    final verified = (conversation?.visitorContact ?? '').trim().isNotEmpty;
    final topic = profile.services.isNotEmpty ? profile.services.first.name : profile.category;
    final visits = store.conversations.where((c) => c.visitorId == visitorId).length;
    final next = callback == null
        ? null
        : VoiceCallNext(
            visitorId: callback.visitorId ?? 'demo-call-next',
            visitorName: callback.name,
            verified: callback.phone.trim().isNotEmpty,
            topic: callback.note ?? '',
            visits: 0,
            waitingSeconds: 60,
          );
    final call = VoiceCallSession(
      id: 'demo-call-1',
      businessId: businessId,
      businessName: profile.name,
      visitorId: visitorId,
      visitorName: visitorName,
      visitorVerified: verified,
      topic: topic,
      visits: visits,
      counterNote: topic.isEmpty ? profile.category : topic,
      queueCount: pending.length,
      nextCaller: next,
    );
    ref.read(voiceCallControllerProvider.notifier).startIncoming(call);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OnCallScreen()));
  }
}
