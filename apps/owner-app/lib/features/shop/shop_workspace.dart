// Responsive Shop workspace: Presence, Staffs and Account Settings views
// sharing the Counterline shell header and bottom nav / desktop rail.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/account_repository.dart';
import '../../data/profile_models.dart';
import '../../data/profile_repository.dart';
import '../../data/publish_repository.dart';
import '../../design_system/design_system.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/config_provider.dart';
import '../publish/publish_controller.dart';
import 'shop_account.dart';
import 'shop_components.dart';
import 'shop_presence.dart';
import 'shop_staffs.dart';

enum ShopSection { presence, staffs, account }

class ShopWorkspace extends ConsumerStatefulWidget {
  const ShopWorkspace({
    super.key,
    required this.businessId,
    required this.isOwner,
    required this.section,
    required this.onSectionChanged,
    this.accountBackSection = ShopSection.presence,
    this.tools,
  });

  final String businessId;
  final bool isOwner;
  final ShopSection section;
  final ValueChanged<ShopSection> onSectionChanged;
  final ShopSection accountBackSection;
  final Widget? tools;

  @override
  ConsumerState<ShopWorkspace> createState() => _ShopWorkspaceState();
}

class _ShopWorkspaceState extends ConsumerState<ShopWorkspace> {
  static const double _desktopBreakpoint = 840;

  final _form = ShopPresenceForm();
  bool _savingPresence = false;

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _savePresence(BusinessProfile base) async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _savingPresence = true);
    try {
      final updated = _form.applyTo(base);
      await ref.read(profileRepositoryProvider).save(widget.businessId, updated);
      ref.invalidate(profileProvider(widget.businessId));
      ref.invalidate(siteStateProvider(widget.businessId));
      SiteState? site;
      try {
        site = await ref.read(publishRepositoryProvider).load(widget.businessId);
      } catch (_) {
        site = null;
      }
      if (!mounted) return;
      final endpoints = ref.read(configProvider).valueOrNull?.endpoints;
      final url = (site?.isPublished ?? false)
          ? resolveSiteUrl(site, updated.slug, endpoints)
          : null;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.saved),
            action: url == null
                ? null
                : SnackBarAction(
                    label: l10n.viewSite,
                    onPressed: () => ref.read(siteUrlLauncherProvider)(url),
                  ),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.shopPresenceSaveError)));
    } finally {
      if (mounted) setState(() => _savingPresence = false);
    }
  }

  void _openAccount() => widget.onSectionChanged(ShopSection.account);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= _desktopBreakpoint;
        final accountProfile = ref.watch(accountProfileProvider).valueOrNull;
        final accountEmail = accountProfile?.email.trim() ?? '';
        final profileAsync = ref.watch(profileProvider(widget.businessId));
        final profile = profileAsync.valueOrNull;
        if (profile != null) _form.seed(profile, accountEmail: accountEmail);
        final businessName = (profile?.name.trim().isNotEmpty ?? false)
            ? profile!.name.trim()
            : l10n.unknownBusiness;
        final accountName = accountProfile?.displayName.trim() ?? '';
        final roleLabel = widget.isOwner ? l10n.roleOwnerLabel : l10n.roleStaffLabel;
        final initials = shopInitials(accountName.isNotEmpty ? accountName : roleLabel);
        final site = ref.watch(siteStateProvider(widget.businessId)).valueOrNull;
        final endpoints = ref.watch(configProvider).valueOrNull?.endpoints;
        final siteUrl = (site?.isPublished ?? false)
            ? resolveSiteUrl(site, profile?.slug, endpoints)
            : null;

        // Desktop has no separate Staffs destination: the compact staff card
        // lives inside the Presence column layout.
        final section = isDesktop && widget.section == ShopSection.staffs
            ? ShopSection.presence
            : widget.section;

        final Widget body;
        if (section == ShopSection.account) {
          body = ShopAccountView(
            businessId: widget.businessId,
            businessName: businessName,
            isDesktop: isDesktop,
            isOwner: widget.isOwner,
          );
        } else if (section == ShopSection.staffs) {
          body = ShopStaffsView(
            businessId: widget.businessId,
            isOwner: widget.isOwner,
            tools: widget.tools,
          );
        } else {
          body = profileAsync.when(
            loading: () => _PresenceStatusList(
              key: const Key('shop-presence-loading'),
              tools: widget.tools,
              child: const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (_, _) => _PresenceStatusList(
              key: const Key('shop-presence-error'),
              tools: widget.tools,
              child: Column(
                children: [
                  Text(
                    l10n.shopLoadError,
                    style: AppTypography.bodyMd.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppSecondaryButton(
                    key: const Key('shop-presence-retry'),
                    label: l10n.retry,
                    onPressed: () => ref.invalidate(profileProvider(widget.businessId)),
                  ),
                ],
              ),
            ),
            data: (data) => ShopPresenceView(
              businessId: widget.businessId,
              businessName: businessName,
              profile: data,
              form: _form,
              isDesktop: isDesktop,
              isOwner: widget.isOwner,
              onPinPicked: (result) => setState(() {
                _form.lat = result.lat;
                _form.lng = result.lng;
              }),
              staffSummary: isDesktop
                  ? ShopStaffSummaryCard(businessId: widget.businessId, isOwner: widget.isOwner)
                  : null,
              tools: widget.tools,
            ),
          );
        }

        return Column(
          children: [
            isDesktop
                ? _DesktopShopHeader(
                    section: section,
                    isOwner: widget.isOwner,
                    businessName: businessName,
                    domain: shopDomain(businessName),
                    initials: initials,
                    saving: _savingPresence,
                    canSave: profile != null,
                    siteUrl: siteUrl,
                    onViewSite: siteUrl == null
                        ? null
                        : () => ref.read(siteUrlLauncherProvider)(siteUrl),
                    onSave: profile == null ? null : () => _savePresence(profile),
                    onSectionChanged: widget.onSectionChanged,
                    onOpenAccount: _openAccount,
                  )
                : _MobileShopHeader(
                    section: section,
                    isOwner: widget.isOwner,
                    businessName: businessName,
                    domain: shopDomain(businessName),
                    initials: initials,
                    saving: _savingPresence,
                    canSave: profile != null,
                    siteUrl: siteUrl,
                    onViewSite: siteUrl == null
                        ? null
                        : () => ref.read(siteUrlLauncherProvider)(siteUrl),
                    onSave: profile == null ? null : () => _savePresence(profile),
                    onSectionChanged: widget.onSectionChanged,
                    onOpenAccount: _openAccount,
                    onBack: () => widget.onSectionChanged(widget.accountBackSection),
                    onAddStaff: () => showShopAddStaffFlow(context, ref, widget.businessId),
                  ),
            Expanded(child: body),
          ],
        );
      },
    );
  }
}

class _PresenceStatusList extends StatelessWidget {
  const _PresenceStatusList({super.key, required this.child, this.tools});

  final Widget child;
  final Widget? tools;

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('shop-presence-scroll'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.section,
      ),
      children: [
        ShopCard(child: child),
        if (tools != null) ...[const SizedBox(height: AppSpacing.lg), tools!],
      ],
    );
  }
}

class _MobileShopHeader extends StatelessWidget {
  const _MobileShopHeader({
    required this.section,
    required this.isOwner,
    required this.businessName,
    required this.domain,
    required this.initials,
    required this.saving,
    required this.canSave,
    this.siteUrl,
    this.onViewSite,
    required this.onSave,
    required this.onSectionChanged,
    required this.onOpenAccount,
    required this.onBack,
    required this.onAddStaff,
  });

  final ShopSection section;
  final bool isOwner;
  final String businessName;
  final String domain;
  final String initials;
  final bool saving;
  final bool canSave;
  final String? siteUrl;
  final VoidCallback? onViewSite;
  final VoidCallback? onSave;
  final ValueChanged<ShopSection> onSectionChanged;
  final VoidCallback onOpenAccount;
  final VoidCallback onBack;
  final VoidCallback onAddStaff;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final isAccount = section == ShopSection.account;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(bottom: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.55))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isAccount)
            Row(
              children: [
                SizedBox(
                  width: 48,
                  height: 48,
                  child: IconButton(
                    key: const Key('shop-account-back'),
                    onPressed: onBack,
                    tooltip: l10n.backLabel,
                    style: IconButton.styleFrom(
                      backgroundColor: colors.surfaceContainerLow,
                      foregroundColor: colors.onSurface,
                    ),
                    icon: const Icon(Icons.chevron_left, size: 26),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.shopAccountTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headlineLg.copyWith(color: colors.onSurface),
                      ),
                      Text(
                        l10n.shopAccountSubtitleMobile,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.shopTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headlineLg.copyWith(color: colors.onSurface),
                      ),
                      Text(
                        section == ShopSection.staffs ? businessName : domain,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (section == ShopSection.presence && siteUrl != null) ...[
                  ShopTonalPill(
                    key: const Key('shop-view-site'),
                    label: l10n.viewSite,
                    icon: Icons.open_in_new,
                    onPressed: onViewSite,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                if (section == ShopSection.presence && isOwner) ...[
                  ShopPrimaryPill(
                    key: const Key('shop-save-presence'),
                    label: l10n.save,
                    loading: saving,
                    onPressed: canSave ? onSave : null,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                if (section == ShopSection.staffs && isOwner) ...[
                  ShopPrimaryPill(
                    key: const Key('shop-add-staff-header'),
                    label: l10n.shopAddStaff,
                    icon: Icons.add,
                    onPressed: onAddStaff,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                ShopAvatarButton(
                  key: const Key('shop-account-avatar'),
                  initials: initials,
                  size: 42,
                  semanticLabel: l10n.shopAccountAvatarLabel,
                  onTap: onOpenAccount,
                ),
              ],
            ),
          if (!isAccount) ...[
            const SizedBox(height: AppSpacing.sm),
            ShopSegmentedControl(
              selectedIndex: section == ShopSection.staffs ? 1 : 0,
              options: [
                (label: l10n.shopTabPresence, key: const Key('shop-tab-presence')),
                (label: l10n.shopTabStaffs, key: const Key('shop-tab-staffs')),
              ],
              onChanged: (index) =>
                  onSectionChanged(index == 0 ? ShopSection.presence : ShopSection.staffs),
            ),
          ],
          if (isAccount) const SizedBox.shrink(),
          if (!isAccount) const SizedBox(height: AppSpacing.xs),
        ],
      ),
    );
  }
}

class _DesktopShopHeader extends StatelessWidget {
  const _DesktopShopHeader({
    required this.section,
    required this.isOwner,
    required this.businessName,
    required this.domain,
    required this.initials,
    required this.saving,
    required this.canSave,
    this.siteUrl,
    this.onViewSite,
    required this.onSave,
    required this.onSectionChanged,
    required this.onOpenAccount,
  });

  final ShopSection section;
  final bool isOwner;
  final String businessName;
  final String domain;
  final String initials;
  final bool saving;
  final bool canSave;
  final String? siteUrl;
  final VoidCallback? onViewSite;
  final VoidCallback? onSave;
  final ValueChanged<ShopSection> onSectionChanged;
  final VoidCallback onOpenAccount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final isAccount = section == ShopSection.account;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(bottom: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.55))),
      ),
      child: isAccount
          ? Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.shopAccountTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
                      ),
                      Text(
                        l10n.shopAccountSubtitleDesktop,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                ShopTonalPill(
                  key: const Key('shop-back-to-presence'),
                  label: l10n.shopAccountShopPresence,
                  onPressed: () => onSectionChanged(ShopSection.presence),
                ),
              ],
            )
          : Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.shopPresenceTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
                      ),
                      Text(
                        l10n.shopPresenceSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                SizedBox(
                  width: 196,
                  child: ShopSegmentedControl(
                    selectedIndex: 0,
                    options: [
                      (label: l10n.shopTabPresence, key: const Key('shop-desktop-tab-presence')),
                      (label: l10n.shopAccountNav, key: const Key('shop-desktop-tab-account')),
                    ],
                    onChanged: (index) =>
                        onSectionChanged(index == 0 ? ShopSection.presence : ShopSection.account),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                if (siteUrl != null) ...[
                  ShopTonalPill(
                    key: const Key('shop-view-site'),
                    label: l10n.viewSite,
                    icon: Icons.open_in_new,
                    onPressed: onViewSite,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                if (isOwner)
                  ShopPrimaryPill(
                    key: const Key('shop-save-presence'),
                    label: l10n.shopSaveChanges,
                    loading: saving,
                    onPressed: canSave ? onSave : null,
                  ),
              ],
            ),
    );
  }
}
