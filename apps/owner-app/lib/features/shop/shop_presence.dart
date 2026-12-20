// Shop presence editor: mobile and desktop layouts matching Figma frames
// 36:3 (Shop Presence mobile) and 36:240 (Shop Presence desktop).
import 'package:flutter/material.dart';

import '../../data/profile_models.dart';
import '../../design_system/design_system.dart';
import '../../l10n/app_localizations.dart';
import '../../screens/map_pin_picker.dart';
import '../../screens/photos_screen.dart';
import 'shop_components.dart';

class ShopPresenceForm {
  final description = TextEditingController();
  final address = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final instagram = TextEditingController();
  final xThreads = TextEditingController();
  final websiteUrl = TextEditingController();

  double? lat;
  double? lng;
  bool seeded = false;

  void seed(BusinessProfile profile) {
    if (seeded) return;
    description.text = profile.description;
    address.text = profile.address;
    email.text = profile.email;
    phone.text = profile.contactPhone.isNotEmpty ? profile.contactPhone : profile.whatsapp;
    instagram.text = profile.instagram;
    xThreads.text = profile.xThreads;
    websiteUrl.text = profile.websiteUrl;
    lat = profile.lat;
    lng = profile.lng;
    seeded = true;
  }

  BusinessProfile applyTo(BusinessProfile base) {
    final phoneValue = phone.text.trim();
    return base.copyWith(
      description: description.text,
      address: address.text,
      lat: lat,
      lng: lng,
      email: email.text,
      instagram: instagram.text,
      xThreads: xThreads.text,
      websiteUrl: websiteUrl.text,
      contactPhone: phoneValue,
      whatsapp: phoneValue,
    );
  }

  void dispose() {
    description.dispose();
    address.dispose();
    email.dispose();
    phone.dispose();
    instagram.dispose();
    xThreads.dispose();
    websiteUrl.dispose();
  }
}

class ShopPresenceView extends StatelessWidget {
  const ShopPresenceView({
    super.key,
    required this.businessId,
    required this.businessName,
    required this.profile,
    required this.form,
    required this.isDesktop,
    required this.isOwner,
    required this.onPinPicked,
    this.staffSummary,
    this.tools,
  });

  final String businessId;
  final String businessName;
  final BusinessProfile profile;
  final ShopPresenceForm form;
  final bool isDesktop;
  final bool isOwner;
  final ValueChanged<MapPinResult> onPinPicked;
  final Widget? staffSummary;
  final Widget? tools;

  @override
  Widget build(BuildContext context) {
    final brand = _PresenceBrandCard(
      businessId: businessId,
      businessName: businessName,
      form: form,
      isDesktop: isDesktop,
      isOwner: isOwner,
    );
    final address = _PresenceAddressCard(
      businessId: businessId,
      form: form,
      isDesktop: isDesktop,
      isOwner: isOwner,
      onPinPicked: onPinPicked,
    );
    final contact = _PresenceContactCard(form: form, isDesktop: isDesktop, isOwner: isOwner);

    if (!isDesktop) {
      return ListView(
        key: const Key('shop-presence-scroll'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.section,
        ),
        children: [
          brand,
          const SizedBox(height: AppSpacing.lg),
          address,
          const SizedBox(height: AppSpacing.lg),
          contact,
          if (tools != null) ...[const SizedBox(height: AppSpacing.lg), tools!],
        ],
      );
    }

    return SingleChildScrollView(
      key: const Key('shop-presence-scroll'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.section,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 58,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    brand,
                    const SizedBox(height: AppSpacing.lg),
                    address,
                    if (tools != null) ...[const SizedBox(height: AppSpacing.lg), tools!],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xl),
              Expanded(
                flex: 42,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    contact,
                    if (staffSummary != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      staffSummary!,
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PresenceBrandCard extends StatelessWidget {
  const _PresenceBrandCard({
    required this.businessId,
    required this.businessName,
    required this.form,
    required this.isDesktop,
    required this.isOwner,
  });

  final String businessId;
  final String businessName;
  final ShopPresenceForm form;
  final bool isDesktop;
  final bool isOwner;

  Future<void> _openPhotos(BuildContext context) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => PhotosScreen(businessId: businessId)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final heroHeight = isDesktop ? 220.0 : 190.0;
    final logoSize = isDesktop ? 88.0 : 78.0;

    return ShopCard(
      key: const Key('shop-brand-card'),
      padding: EdgeInsets.zero,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadii.xxl)),
                child: SizedBox(
                  height: heroHeight,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/shop/hero.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: colors.surfaceContainerLow,
                          alignment: Alignment.center,
                          child: CounterlineIcon(
                            CounterlineIcons.eyeglasses,
                            size: 48,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (isOwner)
                        Positioned(
                          top: AppSpacing.md,
                          right: AppSpacing.md,
                          child: ShopTonalPill(
                            key: const Key('shop-change-hero'),
                            label: isDesktop ? l10n.shopReplaceHero : l10n.shopChangeHero,
                            background: colors.surfaceContainerLowest.withValues(alpha: 0.94),
                            onPressed: () => _openPhotos(context),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  isDesktop ? 50 : 46,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isDesktop)
                      Row(
                        children: [
                          const SizedBox(width: 104),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  businessName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  shopDomain(businessName),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.bodySm.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isOwner) ...[
                            const SizedBox(width: AppSpacing.sm),
                            ShopTonalPill(
                              key: const Key('shop-change-logo'),
                              label: l10n.shopUploadLogo,
                              onPressed: () => _openPhotos(context),
                            ),
                          ],
                        ],
                      )
                    else if (isOwner)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          ShopTonalPill(
                            key: const Key('shop-change-logo'),
                            label: l10n.shopChangeLogo,
                            onPressed: () => _openPhotos(context),
                          ),
                        ],
                      ),
                    if (isDesktop) const SizedBox(height: AppSpacing.md),
                    ShopLabeledField(
                      label: l10n.shopShortDescription,
                      controller: form.description,
                      fieldKey: const Key('shop-description-field'),
                      maxLines: 3,
                      minLines: 2,
                      readOnly: !isOwner,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            left: AppSpacing.lg,
            top: heroHeight - logoSize * 0.5,
            child: Container(
              key: const Key('shop-logo'),
              width: logoSize,
              height: logoSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                shape: BoxShape.circle,
                border: Border.all(color: colors.surfaceContainerLowest, width: 4),
                boxShadow: [
                  BoxShadow(
                    color: scheme.onSurface.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: CounterlineIcon(
                CounterlineIcons.eyeglasses,
                size: logoSize * 0.45,
                color: scheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PresenceAddressCard extends StatelessWidget {
  const _PresenceAddressCard({
    required this.businessId,
    required this.form,
    required this.isDesktop,
    required this.isOwner,
    required this.onPinPicked,
  });

  final String businessId;
  final ShopPresenceForm form;
  final bool isDesktop;
  final bool isOwner;
  final ValueChanged<MapPinResult> onPinPicked;

  Future<void> _pickPin(BuildContext context) async {
    final result = await Navigator.of(context).push<MapPinResult>(
      MaterialPageRoute(
        builder: (_) => MapPinPickerScreen(initialLat: form.lat, initialLng: form.lng),
      ),
    );
    if (result != null) onPinPicked(result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final coords = shopFormatCoordinates(form.lat, form.lng, l10n);

    return ShopCard(
      key: const Key('shop-address-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          isDesktop
              ? Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.shopAddressMapLocation,
                        style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        coords,
                        key: const Key('shop-coordinates'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: AppTypography.monoSm.copyWith(color: colors.onSurface),
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.shopAddressLocation,
                        style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      l10n.shopPinned,
                      style: AppTypography.monoSm.copyWith(color: scheme.primary),
                    ),
                  ],
                ),
          const SizedBox(height: AppSpacing.md),
          ShopLabeledField(
            label: l10n.shopStreetAddress,
            controller: form.address,
            fieldKey: const Key('shop-address-field'),
            readOnly: !isOwner,
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            decoration: BoxDecoration(
              color: colors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppRadii.xl),
              border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.7)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: isDesktop ? 180 : 150,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/shop/map.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: colors.surfaceContainerLow,
                          alignment: Alignment.center,
                          child: CounterlineIcon(
                            CounterlineIcons.pin,
                            size: 40,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                      Center(
                        child: CounterlineIcon(
                          CounterlineIcons.pin,
                          key: const Key('shop-map-pin'),
                          size: isDesktop ? 46 : 40,
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.sm,
                    AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.7)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: isDesktop
                            ? Text(
                                l10n.shopMapVisibleNote,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodySm.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              )
                            : Text(
                                coords,
                                key: const Key('shop-coordinates'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.monoSm.copyWith(color: colors.onSurface),
                              ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      TextButton(
                        key: const Key('shop-adjust-pin'),
                        onPressed: isOwner ? () => _pickPin(context) : null,
                        style: TextButton.styleFrom(
                          foregroundColor: scheme.primary,
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                          textStyle: AppTypography.labelLg.copyWith(fontWeight: FontWeight.w600),
                        ),
                        child: Text(isDesktop ? l10n.shopAdjustMapPin : l10n.shopAdjustPin),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PresenceContactCard extends StatelessWidget {
  const _PresenceContactCard({required this.form, required this.isDesktop, required this.isOwner});

  final ShopPresenceForm form;
  final bool isDesktop;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    return ShopCard(
      key: const Key('shop-contact-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.shopContactSocial,
            style: AppTypography.titleMd.copyWith(color: colors.onSurface),
          ),
          const SizedBox(height: AppSpacing.md),
          ShopLabeledField(
            label: l10n.emailLabel,
            controller: form.email,
            fieldKey: const Key('shop-email-field'),
            keyboardType: TextInputType.emailAddress,
            readOnly: !isOwner,
          ),
          const SizedBox(height: AppSpacing.md),
          ShopLabeledField(
            label: l10n.shopPhoneWhatsApp,
            controller: form.phone,
            fieldKey: const Key('shop-phone-field'),
            keyboardType: TextInputType.phone,
            readOnly: !isOwner,
          ),
          const SizedBox(height: AppSpacing.md),
          ShopLabeledField(
            label: l10n.shopInstagram,
            controller: form.instagram,
            fieldKey: const Key('shop-instagram-field'),
            readOnly: !isOwner,
          ),
          const SizedBox(height: AppSpacing.md),
          ShopLabeledField(
            label: l10n.shopXThreads,
            controller: form.xThreads,
            fieldKey: const Key('shop-x-field'),
            readOnly: !isOwner,
          ),
          if (isDesktop) ...[
            const SizedBox(height: AppSpacing.md),
            ShopLabeledField(
              label: l10n.shopWebsiteUrl,
              controller: form.websiteUrl,
              fieldKey: const Key('shop-website-field'),
              keyboardType: TextInputType.url,
              readOnly: !isOwner,
            ),
          ],
        ],
      ),
    );
  }
}
