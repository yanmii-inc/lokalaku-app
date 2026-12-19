// Owner team screen (TASK-MOB-011 AC1/AC3, PRD §6.12): "Tambah staf" → name
// → single-use invite link + QR (48 h, revocable) through the Android share
// sheet; member list with role / on-duty / last-active / notification
// health / light activity (replies + median first-reply); removal with an
// immediate-effect confirmation. Owner-only surfaces are gated server-side;
// the staff role never reaches this screen (home gating).
//
// TASK-MOB-049: Counterline tonal cards, badges, pill controls and typography
// tokens. All keys, copy and repository contracts are unchanged.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/team_models.dart';
import '../data/team_repository.dart';
import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';
import '../services/invite_sharer.dart';

class TeamScreen extends ConsumerWidget {
  const TeamScreen({super.key, required this.businessId});

  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final members = ref.watch(teamMembersProvider(businessId));
    final invites = ref.watch(pendingInvitesProvider(businessId));
    final colors = context.counterlineColors;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.teamTitle)),
      // A roster fits a screen (server cap: 5 members, D-11): one scrollable
      // Column keeps every row in the tree, so tests find rows without
      // scrolling and small screens just scroll.
      body: SingleChildScrollView(
        key: const Key('team-list'),
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPrimaryButton(
              key: const Key('team-add-staff'),
              label: l10n.teamAddStaff,
              icon: Icons.person_add_alt,
              onPressed: () => _showCreateInviteDialog(context, ref, l10n),
            ),
            const SizedBox(height: AppSpacing.xl),
            invites.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => AppEmptyState(
                key: const Key('team-invites-error'),
                counterlineIcon: CounterlineIcons.team,
                title: l10n.error,
                message: '$e',
                action: AppSecondaryButton(
                  key: const Key('team-invites-retry'),
                  label: l10n.retry,
                  onPressed: () => ref.invalidate(pendingInvitesProvider(businessId)),
                ),
              ),
              data: (items) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (items.isNotEmpty) ...[
                    Text(
                      l10n.invitePendingTitle,
                      style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    for (final invite in items) _inviteCard(invite, l10n, localeName, context, ref),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ],
              ),
            ),
            Text(
              l10n.teamMembersTitle,
              style: AppTypography.titleMd.copyWith(color: colors.onSurface),
            ),
            const SizedBox(height: AppSpacing.sm),
            members.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => AppEmptyState(
                key: const Key('team-members-error'),
                counterlineIcon: CounterlineIcons.team,
                title: l10n.error,
                message: '$e',
                action: AppSecondaryButton(
                  key: const Key('team-members-retry'),
                  label: l10n.retry,
                  onPressed: () => ref.invalidate(teamMembersProvider(businessId)),
                ),
              ),
              data: (items) =>
                  Column(children: [for (final m in items) _memberTile(context, ref, l10n, m)]),
            ),
            const SizedBox(height: AppSpacing.section),
          ],
        ),
      ),
    );
  }

  Widget _inviteCard(
    PendingInvite invite,
    AppLocalizations l10n,
    String localeName,
    BuildContext context,
    WidgetRef ref,
  ) {
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final name = invite.invitedName.isEmpty ? l10n.roleStaff : invite.invitedName;
    return Padding(
      key: Key('invite-${invite.id}'),
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppSurface(
        tone: AppSurfaceTone.base,
        radius: AppRadii.card,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        child: Row(
          children: [
            AppAvatar(name: name, size: 36),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelLg.copyWith(color: colors.onSurface),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.inviteExpiresAt(_when(invite.expiresAt, localeName)),
                    style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            TextButton(
              key: Key('invite-revoke-${invite.id}'),
              onPressed: () => _confirmRevoke(context, ref, l10n, invite),
              style: TextButton.styleFrom(
                foregroundColor: scheme.secondary,
                minimumSize: const Size(48, 36),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              ),
              child: Text(l10n.inviteRevoke),
            ),
          ],
        ),
      ),
    );
  }

  Widget _memberTile(BuildContext context, WidgetRef ref, AppLocalizations l10n, TeamMember m) {
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final activity = m.activity;
    final median = activity.medianFirstReplySeconds;
    final colors = context.counterlineColors;
    final healthText = switch (m.notificationHealth) {
      MemberNotificationHealth.ok => l10n.notifHealthOk,
      MemberNotificationHealth.problem => l10n.notifHealthProblem,
      MemberNotificationHealth.unknown => l10n.notifHealthUnknown,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppSurface(
        key: Key('member-${m.userId}'),
        radius: AppRadii.card,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppAvatar(name: m.displayName.isEmpty ? l10n.memberNoName : m.displayName, size: 40),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          m.displayName.isEmpty ? l10n.memberNoName : m.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      AppStatusBadge(
                        key: Key('member-role-${m.userId}'),
                        label: m.isOwner ? l10n.roleOwner : l10n.roleStaff,
                        tone: AppStatusTone.positive,
                        counterlineIcon: CounterlineIcons.team,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      AppStatusBadge(
                        label: m.onDuty ? l10n.onDuty : l10n.offDuty,
                        tone: m.onDuty ? AppStatusTone.positive : AppStatusTone.neutral,
                        counterlineIcon: m.onDuty
                            ? CounterlineIcons.checkCircle
                            : CounterlineIcons.waitingLine,
                      ),
                      AppStatusBadge(
                        label: healthText,
                        key: Key('member-health-${m.userId}'),
                        tone: switch (m.notificationHealth) {
                          MemberNotificationHealth.ok => AppStatusTone.positive,
                          MemberNotificationHealth.problem => AppStatusTone.danger,
                          MemberNotificationHealth.unknown => AppStatusTone.neutral,
                        },
                        counterlineIcon: CounterlineIcons.bell,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    median == null
                        ? l10n.memberReplies(activity.repliesSent)
                        : '${l10n.memberReplies(activity.repliesSent)} · '
                              '${l10n.memberMedianFirstReply(_medianLabel(median, l10n))}',
                    style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    activity.lastActiveAt == null
                        ? l10n.lastActiveNever
                        : l10n.lastActiveAt(_when(activity.lastActiveAt!, localeName)),
                    style: AppTypography.monoSm.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (!m.isOwner)
              IconButton(
                key: Key('member-remove-${m.userId}'),
                tooltip: l10n.memberRemove,
                icon: const Icon(Icons.person_remove_outlined),
                onPressed: () => _confirmRemove(context, ref, l10n, m),
              ),
          ],
        ),
      ),
    );
  }

  static String _when(DateTime utc, String localeName) =>
      DateFormat.yMd(localeName).add_Hm().format(utc.toLocal());

  /// < 90 s shows as seconds, anything longer rounds to minutes.
  static String _medianLabel(int seconds, AppLocalizations l10n) =>
      seconds < 90 ? l10n.insightsSeconds(seconds) : l10n.insightsMinutes((seconds / 60).round());

  Future<void> _showCreateInviteDialog(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final nameController = TextEditingController();
    final created = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          key: const Key('invite-create-dialog'),
          title: Text(l10n.inviteCreateTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('invite-name-field'),
                controller: nameController,
                decoration: InputDecoration(labelText: l10n.inviteNameLabel),
                textCapitalization: TextCapitalization.words,
              ),
            ],
          ),
          actions: [
            TextButton(
              key: const Key('invite-cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('invite-create-button'),
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) {
                  setDialogState(() {});
                  return;
                }
                try {
                  final token = await ref
                      .read(teamRepositoryProvider)
                      .createInvite(businessId: businessId, invitedName: name);
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop(token);
                  }
                } catch (_) {
                  // Cap reached or owner-only RPC refused — say so instead
                  // of failing silently.
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }
                  if (context.mounted) {
                    _snack(context, l10n.error);
                  }
                }
              },
              child: Text(l10n.inviteCreateButton),
            ),
          ],
        ),
      ),
    );
    if (created == null) return;
    ref.invalidate(pendingInvitesProvider(businessId));
    if (!context.mounted) return;
    await _showInviteSheet(context, ref, l10n, created);
  }

  /// AC1: the invite URL + QR (same URL encoded) + Android share sheet.
  Future<void> _showInviteSheet(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    String token,
  ) async {
    final url = buildInviteUrl(ref.read(inviteLinkOriginProvider), token);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final colors = sheetContext.counterlineColors;
        return Padding(
          key: const Key('invite-link-sheet'),
          padding: const EdgeInsets.all(AppSpacing.xl),
          // Small screens: the QR + link + actions scroll instead of clipping.
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CounterlineIcon(
                      CounterlineIcons.team,
                      size: 20,
                      color: Theme.of(sheetContext).colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.inviteLinkTitle,
                        style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.inviteLinkExpiry,
                  style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: AppSpacing.md),
                AppSurface(
                  tone: AppSurfaceTone.quiet,
                  radius: AppRadii.md,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: SelectableText(
                    url,
                    key: const Key('invite-link-url'),
                    style: AppTypography.monoSm.copyWith(color: colors.onSurface),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: QrImageView(
                      key: const Key('invite-qr'),
                      data: url,
                      version: QrVersions.auto,
                      size: 180,
                      backgroundColor: Colors.white,
                      semanticsLabel: l10n.inviteQrLabel,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppPrimaryButton(
                  key: const Key('invite-share'),
                  label: l10n.inviteShare,
                  icon: Icons.share_outlined,
                  onPressed: () =>
                      ref.read(inviteSharerProvider).share(url, subject: l10n.inviteLinkTitle),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppSecondaryButton(
                  key: const Key('invite-done'),
                  label: l10n.inviteDone,
                  expand: true,
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmRevoke(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    PendingInvite invite,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('revoke-confirm-dialog'),
        title: Text(l10n.inviteRevokeConfirmTitle),
        content: Text(l10n.inviteRevokeConfirmBody),
        actions: [
          TextButton(
            key: const Key('revoke-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('revoke-confirm-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.inviteRevokeConfirmButton),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(teamRepositoryProvider).revokeInvite(invite.id);
      ref.invalidate(pendingInvitesProvider(businessId));
    } catch (_) {
      if (context.mounted) _snack(context, l10n.error);
    }
  }

  /// AC3: removal confirms the §6.12 immediate effect before calling
  /// remove_member (access, devices, sessions, alerts — all stop at once).
  Future<void> _confirmRemove(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    TeamMember m,
  ) async {
    final name = m.displayName.isEmpty ? l10n.memberNoName : m.displayName;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('remove-confirm-dialog'),
        title: Text(l10n.memberRemoveConfirmTitle(name)),
        content: Text(l10n.memberRemoveConfirmBody(name)),
        actions: [
          TextButton(
            key: const Key('remove-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('remove-confirm-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.memberRemove),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(teamRepositoryProvider).removeMember(businessId: businessId, userId: m.userId);
      ref.invalidate(teamMembersProvider(businessId));
    } catch (_) {
      if (context.mounted) _snack(context, l10n.error);
    }
  }

  static void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
