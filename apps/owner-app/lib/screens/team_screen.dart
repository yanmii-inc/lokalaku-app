// Owner team screen (TASK-MOB-011 AC1/AC3, PRD §6.12): "Tambah staf" → name
// → single-use invite link + QR (48 h, revocable) through the Android share
// sheet; member list with role / on-duty / last-active / notification
// health / light activity (replies + median first-reply); removal with an
// immediate-effect confirmation. Owner-only surfaces are gated server-side;
// the staff role never reaches this screen (home gating).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/team_models.dart';
import '../data/team_repository.dart';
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

    return Scaffold(
      appBar: AppBar(title: Text(l10n.teamTitle)),
      // A roster fits a screen (server cap: 5 members, D-11): one scrollable
      // Column keeps every row in the tree, so tests find rows without
      // scrolling and small screens just scroll.
      body: SingleChildScrollView(
        key: const Key('team-list'),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              key: const Key('team-add-staff'),
              onPressed: () => _showCreateInviteDialog(context, ref, l10n),
              icon: const Icon(Icons.person_add_alt),
              label: Text(l10n.teamAddStaff),
            ),
            const SizedBox(height: 24),
            invites.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (items) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (items.isNotEmpty) ...[
                    Text(l10n.invitePendingTitle,
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    for (final invite in items)
                      ListTile(
                        key: Key('invite-${invite.id}'),
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.link),
                        title: Text(
                          invite.invitedName.isEmpty
                              ? l10n.roleStaff
                              : invite.invitedName,
                        ),
                        subtitle: Text(l10n.inviteExpiresAt(_when(
                          invite.expiresAt,
                          localeName,
                        ))),
                        trailing: TextButton(
                          key: Key('invite-revoke-${invite.id}'),
                          onPressed: () =>
                              _confirmRevoke(context, ref, l10n, invite),
                          child: Text(l10n.inviteRevoke),
                        ),
                      ),
                    const SizedBox(height: 24),
                  ],
                ],
              ),
            ),
            Text(l10n.teamMembersTitle,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            members.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (items) => Column(
                children: [
                  for (final m in items) _memberTile(context, ref, l10n, m),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _memberTile(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    TeamMember m,
  ) {
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final activity = m.activity;
    final median = activity.medianFirstReplySeconds;
    return Padding(
      key: Key('member-${m.userId}'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            child: Text(
              m.displayName.isEmpty ? '?' : m.displayName[0].toUpperCase(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        m.displayName.isEmpty
                            ? l10n.memberNoName
                            : m.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      m.isOwner ? l10n.roleOwner : l10n.roleStaff,
                      key: Key('member-role-${m.userId}'),
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(m.onDuty ? l10n.onDuty : l10n.offDuty),
                Text(
                  switch (m.notificationHealth) {
                    MemberNotificationHealth.ok => l10n.notifHealthOk,
                    MemberNotificationHealth.problem =>
                      l10n.notifHealthProblem,
                    MemberNotificationHealth.unknown =>
                      l10n.notifHealthUnknown,
                  },
                  key: Key('member-health-${m.userId}'),
                ),
                Text(
                  median == null
                      ? l10n.memberReplies(activity.repliesSent)
                      : '${l10n.memberReplies(activity.repliesSent)} · '
                          '${l10n.memberMedianFirstReply(_medianLabel(median, l10n))}',
                ),
                Text(
                  activity.lastActiveAt == null
                      ? l10n.lastActiveNever
                      : l10n.lastActiveAt(
                          _when(activity.lastActiveAt!, localeName)),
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
    );
  }

  static String _when(DateTime utc, String localeName) =>
      DateFormat.yMd(localeName).add_Hm().format(utc.toLocal());

  /// < 90 s shows as seconds, anything longer rounds to minutes.
  static String _medianLabel(int seconds, AppLocalizations l10n) => seconds < 90
      ? l10n.insightsSeconds(seconds)
      : l10n.insightsMinutes((seconds / 60).round());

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
                decoration:
                    InputDecoration(labelText: l10n.inviteNameLabel),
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
                  final token = await ref.read(teamRepositoryProvider)
                      .createInvite(
                        businessId: businessId,
                        invitedName: name,
                      );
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
      builder: (sheetContext) => Padding(
        key: const Key('invite-link-sheet'),
        padding: const EdgeInsets.all(24),
        // Small screens: the QR + link + actions scroll instead of clipping.
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.inviteLinkTitle,
                  style: Theme.of(sheetContext).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(l10n.inviteLinkExpiry),
              const SizedBox(height: 16),
              SelectableText(
                url,
                key: const Key('invite-link-url'),
                style: Theme.of(sheetContext).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  color: Colors.white,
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
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('invite-share'),
                onPressed: () => ref
                    .read(inviteSharerProvider)
                    .share(url, subject: l10n.inviteLinkTitle),
                icon: const Icon(Icons.share_outlined),
                label: Text(l10n.inviteShare),
              ),
              const SizedBox(height: 8),
              TextButton(
                key: const Key('invite-done'),
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: Text(l10n.inviteDone),
              ),
            ],
          ),
        ),
      ),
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
      await ref.read(teamRepositoryProvider).removeMember(
            businessId: businessId,
            userId: m.userId,
          );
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
