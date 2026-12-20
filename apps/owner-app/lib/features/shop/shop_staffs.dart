// Shop staff surfaces: mobile Staffs tab, desktop compact Staffs card, and
// the shared Add Staff invite flow.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../auth/auth_providers.dart';
import '../../data/account_repository.dart';
import '../../data/team_models.dart';
import '../../data/team_repository.dart';
import '../../design_system/design_system.dart';
import '../../l10n/app_localizations.dart';
import '../../services/invite_sharer.dart';
import 'shop_components.dart';

Future<void> showShopAddStaffFlow(BuildContext context, WidgetRef ref, String businessId) async {
  final l10n = AppLocalizations.of(context)!;
  final created = await showDialog<String>(
    context: context,
    builder: (_) => _AddStaffDialog(businessId: businessId),
  );
  if (created == null) return;
  ref.invalidate(pendingInvitesProvider(businessId));
  if (!context.mounted) return;
  await _showInviteSheet(context, ref, l10n, created);
}

class _AddStaffDialog extends ConsumerStatefulWidget {
  const _AddStaffDialog({required this.businessId});

  final String businessId;

  @override
  ConsumerState<_AddStaffDialog> createState() => _AddStaffDialogState();
}

class _AddStaffDialogState extends ConsumerState<_AddStaffDialog> {
  final _nameController = TextEditingController();
  bool _creating = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _creating) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _creating = true);
    try {
      final token = await ref
          .read(teamRepositoryProvider)
          .createInvite(businessId: widget.businessId, invitedName: name);
      if (!mounted) return;
      Navigator.of(context).pop(token);
    } catch (_) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      key: const Key('invite-create-dialog'),
      title: Text(l10n.inviteCreateTitle),
      content: TextField(
        key: const Key('invite-name-field'),
        controller: _nameController,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.inviteNameLabel),
        textCapitalization: TextCapitalization.words,
        onSubmitted: (_) => _create(),
      ),
      actions: [
        TextButton(
          key: const Key('invite-cancel'),
          onPressed: _creating ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('invite-create-button'),
          onPressed: _creating ? null : _create,
          child: Text(l10n.inviteCreateButton),
        ),
      ],
    );
  }
}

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
                    size: 170,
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

class _StaffTone {
  const _StaffTone(this.background, this.foreground);
  final Color background;
  final Color foreground;
}

_StaffTone _avatarTone(BuildContext context, String role, int index) {
  final colors = context.counterlineColors;
  if (role == 'owner') {
    return _StaffTone(colors.surfaceVariant, Theme.of(context).colorScheme.primary);
  }
  return index.isEven
      ? _StaffTone(colors.secondaryContainer, colors.onSecondaryContainer)
      : _StaffTone(colors.tertiaryContainer, colors.onTertiaryContainer);
}

Future<void> _toggleMember(
  BuildContext context,
  WidgetRef ref,
  String businessId,
  TeamMember member,
  bool next,
) async {
  final l10n = AppLocalizations.of(context)!;
  try {
    await ref.read(teamRepositoryProvider).setOnDuty(businessId, next);
    ref.invalidate(myOnDutyProvider(businessId));
    ref.invalidate(teamMembersProvider(businessId));
    ref.invalidate(memberNamesProvider(businessId));
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.onDutyUpdateFailed)));
    }
    rethrow;
  }
}

class _MemberRow extends ConsumerWidget {
  const _MemberRow({
    required this.member,
    required this.index,
    required this.businessId,
    required this.compact,
    required this.online,
    required this.onToggle,
  });

  final TeamMember member;
  final int index;
  final String businessId;
  final bool compact;
  final bool online;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final currentUserId = ref.watch(currentUserIdProvider);
    final account = compact ? null : ref.watch(accountProfileProvider).valueOrNull;
    final roleLabel = member.role == 'owner' ? l10n.roleOwnerLabel : l10n.roleStaffLabel;
    final identifier = member.userId == currentUserId && (account?.email.isNotEmpty ?? false)
        ? account!.email
        : l10n.shopMemberIdentifier(shopHandle(member.displayName));
    final tone = _avatarTone(context, member.role, index);
    final avatarSize = compact ? 38.0 : 52.0;
    final selfId = currentUserId ?? member.userId;
    final canToggle = member.userId == selfId;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? AppSpacing.sm : AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: avatarSize,
            height: avatarSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: tone.background, shape: BoxShape.circle),
            child: Text(
              shopInitials(member.displayName),
              style: AppTypography.labelLg.copyWith(
                color: tone.foreground,
                fontFamily: AppTypography.displayFamily,
                fontSize: compact ? 13 : 16,
              ),
            ),
          ),
          SizedBox(width: compact ? AppSpacing.md : AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.displayName.isEmpty ? roleLabel : member.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (compact ? AppTypography.labelLg : AppTypography.titleMd).copyWith(
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  roleLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                ),
                if (!compact) ...[
                  const SizedBox(height: 2),
                  Text(
                    identifier,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.monoSm.copyWith(
                      color: colors.onSurfaceVariant,
                      fontFamily: AppTypography.bodyFamily,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          ShopStatusPill(
            pillKey: Key('staff-status-${member.userId}'),
            label: online ? l10n.statusOnline : l10n.shopStatusAway,
            online: online,
            onTap: canToggle
                ? () => onToggle(!online)
                : () {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(content: Text(l10n.shopCounterRouting)));
                  },
          ),
        ],
      ),
    );
  }
}

class _StaffMemberList extends StatelessWidget {
  const _StaffMemberList({
    required this.businessId,
    required this.members,
    required this.compact,
    required this.optimistic,
    required this.onToggle,
  });

  final String businessId;
  final List<TeamMember> members;
  final bool compact;
  final Map<String, bool> optimistic;
  final void Function(TeamMember member, bool next) onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.counterlineColors;
    return Column(
      children: [
        for (var i = 0; i < members.length; i++) ...[
          _MemberRow(
            member: members[i],
            index: i,
            businessId: businessId,
            compact: compact,
            online: optimistic[members[i].userId] ?? members[i].onDuty,
            onToggle: (next) => onToggle(members[i], next),
          ),
          if (i < members.length - 1)
            Divider(height: 1, thickness: 1, color: colors.outlineVariant.withValues(alpha: 0.65)),
        ],
      ],
    );
  }
}

/// Mobile Staffs tab (Figma frame 36:126).
class ShopStaffsView extends ConsumerStatefulWidget {
  const ShopStaffsView({super.key, required this.businessId, required this.isOwner, this.tools});

  final String businessId;
  final bool isOwner;
  final Widget? tools;

  @override
  ConsumerState<ShopStaffsView> createState() => _ShopStaffsViewState();
}

class _ShopStaffsViewState extends ConsumerState<ShopStaffsView> {
  final Map<String, bool> _optimistic = {};

  Future<void> _toggle(TeamMember member, bool next) async {
    final key = member.userId;
    setState(() => _optimistic[key] = next);
    try {
      await _toggleMember(context, ref, widget.businessId, member, next);
    } catch (_) {
      if (mounted) setState(() => _optimistic.remove(key));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final membersAsync = ref.watch(teamMembersProvider(widget.businessId));
    final members = membersAsync.valueOrNull ?? const <TeamMember>[];
    final onlineCount = members.where((m) => _optimistic[m.userId] ?? m.onDuty).length;

    return ListView(
      key: const Key('shop-staffs-scroll'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.section,
      ),
      children: [
        ShopCard(
          key: const Key('shop-counter-team-card'),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.shopCounterTeam,
                      style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.shopTeamSummary(members.length, onlineCount),
                      style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: colors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppRadii.full),
                ),
                child: Text(
                  l10n.shopOnlineCount(onlineCount),
                  key: const Key('shop-online-count'),
                  style: AppTypography.monoSm.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ShopCard(
          key: const Key('shop-staff-list-card'),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
          child: membersAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Column(
                children: [
                  Text(
                    l10n.shopTeamLoadError,
                    style: AppTypography.bodyMd.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppSecondaryButton(
                    label: l10n.retry,
                    onPressed: () => ref.invalidate(teamMembersProvider(widget.businessId)),
                  ),
                ],
              ),
            ),
            data: (list) => list.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                    child: Center(
                      child: Text(
                        l10n.shopNoStaff,
                        style: AppTypography.bodyMd.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ),
                  )
                : _StaffMemberList(
                    businessId: widget.businessId,
                    members: list,
                    compact: false,
                    optimistic: _optimistic,
                    onToggle: _toggle,
                  ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          key: const Key('shop-counter-routing-card'),
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadii.xxl),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.shopCounterRouting,
                style: AppTypography.labelLg.copyWith(color: colors.onSurface),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.shopCounterRoutingBody,
                style: AppTypography.bodyMd.copyWith(color: colors.onSurfaceVariant, height: 1.45),
              ),
            ],
          ),
        ),
        if (widget.tools != null) ...[const SizedBox(height: AppSpacing.lg), widget.tools!],
      ],
    );
  }
}

/// Compact Staffs card shown in the right column of desktop Presence.
class ShopStaffSummaryCard extends ConsumerStatefulWidget {
  const ShopStaffSummaryCard({super.key, required this.businessId, required this.isOwner});

  final String businessId;
  final bool isOwner;

  @override
  ConsumerState<ShopStaffSummaryCard> createState() => _ShopStaffSummaryCardState();
}

class _ShopStaffSummaryCardState extends ConsumerState<ShopStaffSummaryCard> {
  final Map<String, bool> _optimistic = {};

  Future<void> _toggle(TeamMember member, bool next) async {
    final key = member.userId;
    setState(() => _optimistic[key] = next);
    try {
      await _toggleMember(context, ref, widget.businessId, member, next);
    } catch (_) {
      if (mounted) setState(() => _optimistic.remove(key));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final membersAsync = ref.watch(teamMembersProvider(widget.businessId));
    final members = membersAsync.valueOrNull ?? const <TeamMember>[];

    return ShopCard(
      key: const Key('shop-staff-summary-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.shopTabStaffs,
                  style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                ),
              ),
              if (widget.isOwner)
                ShopTonalPill(
                  key: const Key('shop-add-staff'),
                  label: l10n.shopAddStaff,
                  icon: Icons.add,
                  foreground: colors.primary,
                  background: colors.surfaceVariant,
                  onPressed: () => showShopAddStaffFlow(context, ref, widget.businessId),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.shopDesktopTeamSummary(members.length),
            style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.sm),
          membersAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text(
                l10n.shopTeamLoadError,
                style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
            data: (list) => list.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                    child: Text(
                      l10n.shopNoStaff,
                      style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                    ),
                  )
                : _StaffMemberList(
                    businessId: widget.businessId,
                    members: list,
                    compact: true,
                    optimistic: _optimistic,
                    onToggle: _toggle,
                  ),
          ),
        ],
      ),
    );
  }
}
