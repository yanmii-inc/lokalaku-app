// Shared Counterline building blocks for the Shop & Account screens.
import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';
import '../../l10n/app_localizations.dart';

String shopInitials(String name) {
  final source = name.trim();
  if (source.isEmpty) return '?';
  final parts = source.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.length == 1) return parts.first.characters.first.toUpperCase();
  return (parts.first.characters.first + parts[1].characters.first).toUpperCase();
}

String shopHandle(String name) {
  final raw = name.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '');
  return raw.isEmpty ? 'staff' : raw;
}

String shopDomain(String businessName) {
  final slug = businessName.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '');
  return '${slug.isEmpty ? 'mitra' : slug}.counterline.app';
}

String shopFormatCoordinates(double? lat, double? lng, AppLocalizations l10n) {
  if (lat == null || lng == null) return l10n.shopPinNotSet;
  final latHemisphere = lat >= 0 ? 'N' : 'S';
  final lngHemisphere = lng >= 0 ? 'E' : 'W';
  return '${lat.abs().toStringAsFixed(4)}° $latHemisphere, '
      '${lng.abs().toStringAsFixed(4)}° $lngHemisphere';
}

class ShopCard extends StatelessWidget {
  const ShopCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.danger = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final colors = context.counterlineColors;
    return AppSurface(
      tone: danger ? AppSurfaceTone.danger : AppSurfaceTone.base,
      radius: AppRadii.xxl,
      padding: padding,
      child: DefaultTextStyle.merge(
        style: AppTypography.bodyMd.copyWith(color: colors.onSurface),
        child: child,
      ),
    );
  }
}

class ShopLabeledField extends StatelessWidget {
  const ShopLabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.fieldKey,
    this.keyboardType,
    this.maxLines = 1,
    this.minLines,
    this.readOnly = false,
    this.enabled = true,
    this.onChanged,
    this.hintText,
    this.monospace = false,
  });

  final String label;
  final TextEditingController controller;
  final Key? fieldKey;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? minLines;
  final bool readOnly;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final String? hintText;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AppRadii.lg);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodySm.copyWith(
            color: colors.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextField(
          key: fieldKey,
          controller: controller,
          readOnly: readOnly,
          enabled: enabled,
          keyboardType: keyboardType,
          maxLines: maxLines,
          minLines: minLines,
          onChanged: onChanged,
          style: monospace
              ? AppTypography.monoMd.copyWith(
                  color: (readOnly || !enabled) ? colors.onSurfaceVariant : colors.onSurface,
                )
              : AppTypography.bodyLg.copyWith(
                  color: (readOnly || !enabled) ? colors.onSurfaceVariant : colors.onSurface,
                ),
          cursorColor: scheme.primary,
          decoration: InputDecoration(
            hintText: hintText,
            filled: true,
            fillColor: colors.surfaceContainerLow,
            contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.45)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.45)),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.45)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: scheme.primary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class ShopPrimaryPill extends StatelessWidget {
  const ShopPrimaryPill({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final child = loading
        ? SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: scheme.onPrimary),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 6)],
              Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
          );
    final button = FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        disabledBackgroundColor: scheme.surfaceContainer,
        disabledForegroundColor: scheme.onSurfaceVariant,
        shape: const StadiumBorder(),
        textStyle: AppTypography.labelLg,
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      child: child,
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class ShopTonalPill extends StatelessWidget {
  const ShopTonalPill({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.foreground,
    this.background,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? foreground;
  final Color? background;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = context.counterlineColors;
    final button = OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        foregroundColor: foreground ?? colors.onSurface,
        backgroundColor: background ?? colors.surfaceContainerLow,
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.7)),
        shape: const StadiumBorder(),
        textStyle: AppTypography.labelLg,
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 6)],
          Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class ShopStatusPill extends StatelessWidget {
  const ShopStatusPill({
    super.key,
    required this.label,
    required this.online,
    this.onTap,
    this.pillKey,
  });

  final String label;
  final bool online;
  final VoidCallback? onTap;
  final Key? pillKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final foreground = online ? scheme.primary : colors.onSurfaceVariant;
    final background = online ? colors.surfaceVariant : colors.surfaceContainerLow;
    final visual = Container(
      key: pillKey,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.full),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: online ? 0.3 : 0.65)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.monoSm.copyWith(color: foreground, fontWeight: FontWeight.w600),
      ),
    );
    if (onTap == null) return visual;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.full),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(child: visual),
        ),
      ),
    );
  }
}

class ShopAvatarButton extends StatelessWidget {
  const ShopAvatarButton({
    super.key,
    required this.initials,
    this.onTap,
    this.size = 48,
    this.semanticLabel,
  });

  final String initials;
  final VoidCallback? onTap;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final avatar = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        shape: BoxShape.circle,
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Text(
        initials,
        style: AppTypography.labelLg.copyWith(
          color: scheme.primary,
          fontFamily: AppTypography.displayFamily,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    if (onTap == null) return avatar;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Tooltip(
        message: semanticLabel ?? '',
        excludeFromSemantics: true,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(child: avatar),
          ),
        ),
      ),
    );
  }
}

class ShopSegmentedControl extends StatelessWidget {
  const ShopSegmentedControl({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
    this.keyPrefix = 'shop-tab',
  });

  final List<({String label, Key key})> options;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadii.full),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == selectedIndex,
                child: InkWell(
                  key: options[i].key,
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  onTap: () => onChanged(i),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i == selectedIndex
                            ? colors.surfaceContainerLowest
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadii.full),
                        border: i == selectedIndex
                            ? Border.all(color: colors.outlineVariant.withValues(alpha: 0.7))
                            : null,
                      ),
                      child: Text(
                        options[i].label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelLg.copyWith(
                          color: i == selectedIndex ? scheme.primary : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ShopHeaderActionSlot extends StatelessWidget {
  const ShopHeaderActionSlot({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      child: Center(child: child),
    );
  }
}
