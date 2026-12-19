// Account settings: personal staff profile, session sign-out and account
// deletion for mobile (Figma frame 36:425) and desktop (36:520).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_providers.dart';
import '../../data/account_repository.dart';
import '../../data/team_models.dart';
import '../../data/team_repository.dart';
import '../../design_system/design_system.dart';
import '../../l10n/app_localizations.dart';
import 'shop_components.dart';

class ShopAccountView extends ConsumerStatefulWidget {
  const ShopAccountView({
    super.key,
    required this.businessId,
    required this.businessName,
    required this.isDesktop,
    required this.isOwner,
  });

  final String businessId;
  final String businessName;
  final bool isDesktop;
  final bool isOwner;

  @override
  ConsumerState<ShopAccountView> createState() => _ShopAccountViewState();
}

class _ShopAccountViewState extends ConsumerState<ShopAccountView> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _seeded = false;
  bool _saving = false;
  bool _deleting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _seed(AccountProfile account, TeamMember? member) {
    if (_seeded) return;
    final name = account.displayName.trim().isNotEmpty
        ? account.displayName.trim()
        : (member?.displayName.trim() ?? '');
    _nameController.text = name;
    _emailController.text = account.email.trim();
    _phoneController.text = account.phone.trim();
    _seeded = true;
  }

  TeamMember? _currentMember(List<TeamMember> members) {
    final uid = ref.watch(currentUserIdProvider);
    if (uid == null) return null;
    for (final m in members) {
      if (m.userId == uid) return m;
    }
    return null;
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.shopProfileNameRequired)));
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(accountRepositoryProvider)
          .save(displayName: name, phone: _phoneController.text.trim());
      ref.invalidate(accountProfileProvider);
      ref.invalidate(teamMembersProvider(widget.businessId));
      ref.invalidate(memberNamesProvider(widget.businessId));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.saved)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.shopProfileSaveError)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    await ref.read(authControllerProvider.notifier).signOut();
  }

  Future<void> _deleteAccount() async {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('shop-delete-confirm-dialog'),
        title: Text(l10n.shopDeleteConfirmTitle),
        content: Text(l10n.shopDeleteConfirmBody),
        actions: [
          TextButton(
            key: const Key('shop-delete-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('shop-delete-confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.shopDeleteConfirmButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(accountRepositoryProvider).deleteAccount();
    } on LastOwnerMustDeleteBusinessException {
      if (mounted) {
        setState(() => _deleting = false);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.shopDeleteLastOwner)));
      }
      return;
    } catch (_) {
      if (mounted) {
        setState(() => _deleting = false);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.shopDeleteError)));
      }
      return;
    }
    if (mounted) setState(() => _deleting = false);
    await _signOut();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final accountAsync = ref.watch(accountProfileProvider);
    final members =
        ref.watch(teamMembersProvider(widget.businessId)).valueOrNull ?? const <TeamMember>[];
    final member = _currentMember(members);
    final account = accountAsync.valueOrNull;
    if (account != null) _seed(account, member);

    final displayName = (account?.displayName.trim().isNotEmpty ?? false)
        ? account!.displayName.trim()
        : (member?.displayName.trim().isNotEmpty == true ? member!.displayName.trim() : '');
    final roleLabel = widget.isOwner ? l10n.roleOwnerLabel : l10n.roleStaffLabel;
    final subtitle = '$roleLabel · ${widget.businessName}';
    final initials = shopInitials(
      displayName.isNotEmpty
          ? displayName
          : (widget.isOwner ? l10n.roleOwnerLabel : l10n.roleStaffLabel),
    );

    final profileCard = accountAsync.when(
      loading: () => const ShopCard(
        key: Key('shop-profile-card'),
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (_, _) => ShopCard(
        key: const Key('shop-profile-card'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.shopAccountLoadError,
              style: AppTypography.bodyMd.copyWith(
                color: context.counterlineColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: AppSecondaryButton(
                label: l10n.retry,
                onPressed: () => ref.invalidate(accountProfileProvider),
              ),
            ),
          ],
        ),
      ),
      data: (data) => _ProfileCard(
        key: const Key('shop-profile-card'),
        isDesktop: widget.isDesktop,
        initials: initials,
        displayName: displayName.isEmpty ? roleLabel : displayName,
        subtitle: subtitle,
        emailController: _emailController,
        nameController: _nameController,
        phoneController: _phoneController,
        saving: _saving,
        onSave: _save,
      ),
    );

    final sessionCard = _SessionCard(
      key: const Key('shop-session-card'),
      isDesktop: widget.isDesktop,
      onSignOut: _signOut,
    );

    final deleteCard = _DeleteAccountCard(
      key: const Key('shop-delete-card'),
      isDesktop: widget.isDesktop,
      businessName: widget.businessName,
      deleting: _deleting,
      onDelete: _deleteAccount,
    );

    if (!widget.isDesktop) {
      return ListView(
        key: const Key('shop-account-scroll'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.section,
        ),
        children: [
          profileCard,
          const SizedBox(height: AppSpacing.lg),
          sessionCard,
          const SizedBox(height: AppSpacing.lg),
          deleteCard,
        ],
      );
    }

    return SingleChildScrollView(
      key: const Key('shop-account-scroll'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.section,
      ),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 716),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              profileCard,
              const SizedBox(height: AppSpacing.lg),
              sessionCard,
              const SizedBox(height: AppSpacing.lg),
              deleteCard,
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    super.key,
    required this.isDesktop,
    required this.initials,
    required this.displayName,
    required this.subtitle,
    required this.emailController,
    required this.nameController,
    required this.phoneController,
    required this.saving,
    required this.onSave,
  });

  final bool isDesktop;
  final String initials;
  final String displayName;
  final String subtitle;
  final TextEditingController emailController;
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final saveButton = ShopPrimaryPill(
      key: const Key('shop-save-profile'),
      label: l10n.shopSaveProfile,
      loading: saving,
      expand: !isDesktop,
      onPressed: onSave,
    );
    final avatar = Container(
      width: isDesktop ? 64 : 62,
      height: isDesktop ? 64 : 62,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        shape: BoxShape.circle,
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Text(
        initials,
        style: AppTypography.headlineMd.copyWith(
          color: colors.primary,
          fontFamily: AppTypography.displayFamily,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    final identity = Row(
      children: [
        avatar,
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMd.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
        if (isDesktop) ...[const SizedBox(width: AppSpacing.md), saveButton],
      ],
    );
    final nameField = ShopLabeledField(
      label: l10n.shopFullName,
      controller: nameController,
      fieldKey: const Key('shop-profile-name-field'),
    );
    final emailField = ShopLabeledField(
      label: l10n.emailLabel,
      controller: emailController,
      fieldKey: const Key('shop-profile-email-field'),
      readOnly: true,
    );
    final phoneField = ShopLabeledField(
      label: l10n.shopPhoneNumber,
      controller: phoneController,
      fieldKey: const Key('shop-profile-phone-field'),
      keyboardType: TextInputType.phone,
      monospace: true,
    );

    return ShopCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          identity,
          if (isDesktop) ...[
            const SizedBox(height: AppSpacing.lg),
            Divider(height: 1, thickness: 1, color: colors.outlineVariant.withValues(alpha: 0.6)),
            const SizedBox(height: AppSpacing.lg),
          ] else ...[
            const SizedBox(height: AppSpacing.lg),
          ],
          nameField,
          const SizedBox(height: AppSpacing.md),
          if (isDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: emailField),
                const SizedBox(width: AppSpacing.lg),
                Expanded(child: phoneField),
              ],
            )
          else ...[
            emailField,
            const SizedBox(height: AppSpacing.md),
            phoneField,
            const SizedBox(height: AppSpacing.lg),
            saveButton,
          ],
        ],
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({super.key, required this.isDesktop, required this.onSignOut});

  final bool isDesktop;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final button = ShopTonalPill(
      key: const Key('shop-sign-out'),
      label: l10n.signOut,
      icon: Icons.logout,
      expand: !isDesktop,
      onPressed: onSignOut,
    );
    final body = l10n.shopSessionMobileBody;
    if (isDesktop) {
      return ShopCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.signOut,
                    style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.shopSessionDesktopBody,
                    style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            button,
          ],
        ),
      );
    }
    return ShopCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.shopSession, style: AppTypography.headlineMd.copyWith(color: colors.onSurface)),
          const SizedBox(height: AppSpacing.xs),
          Text(body, style: AppTypography.bodyMd.copyWith(color: colors.onSurfaceVariant)),
          const SizedBox(height: AppSpacing.lg),
          button,
        ],
      ),
    );
  }
}

class _DeleteAccountCard extends StatelessWidget {
  const _DeleteAccountCard({
    super.key,
    required this.isDesktop,
    required this.businessName,
    required this.deleting,
    required this.onDelete,
  });

  final bool isDesktop;
  final String businessName;
  final bool deleting;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final body = isDesktop
        ? l10n.shopDeleteAccountBodyDesktop(businessName)
        : l10n.shopDeleteAccountBodyMobile(businessName);
    final button = Opacity(
      opacity: deleting ? 0.6 : 1,
      child: ShopTonalPill(
        key: const Key('shop-delete-account'),
        label: l10n.shopDeleteAccount,
        expand: !isDesktop,
        foreground: colors.onErrorContainer,
        background: colors.errorContainer,
        onPressed: deleting ? null : onDelete,
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.xxl),
        border: Border.all(color: colors.error.withValues(alpha: 0.4)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: isDesktop
              ? Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.shopDeleteAccount,
                            style: AppTypography.titleMd.copyWith(color: colors.error),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            body,
                            style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    button,
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.shopDeleteAccount,
                      style: AppTypography.headlineMd.copyWith(color: colors.error),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      body,
                      style: AppTypography.bodyMd.copyWith(color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    button,
                  ],
                ),
        ),
      ),
    );
  }
}
