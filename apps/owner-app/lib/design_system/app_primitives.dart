// Reusable UI primitives for the owner-app (TASK-MOB-043 / TASK-MOB-044).
//
// Scope is deliberately small: buttons, pill toggles, tonal cards with
// hairline rings, verified/unverified badges, avatars, text fields, and empty
// states. All colours resolve from the active light/dark ColorScheme so the
// same primitive works in both Counterline themes. Screens compose these;
// they carry no business logic, data access, or localized copy of their own.
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'counterline_icons.dart';

/// Tonal surface used for grouped content. Prefer one surface per section;
/// do not nest surfaces inside cards without a clear hierarchy.
enum AppSurfaceTone { base, quiet, attention, danger }

class AppSurface extends StatelessWidget {
  const AppSurface({
    super.key,
    required this.child,
    this.tone = AppSurfaceTone.base,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.radius = AppRadii.card,
  });

  final Widget child;
  final AppSurfaceTone tone;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hairline = scheme.outlineVariant.withValues(alpha: 0.65);
    final (background, border) = switch (tone) {
      AppSurfaceTone.base => (scheme.surfaceContainerLowest, hairline),
      AppSurfaceTone.quiet => (scheme.surfaceContainerLow, hairline),
      AppSurfaceTone.attention => (
        scheme.secondaryContainer,
        scheme.secondary.withValues(alpha: 0.55),
      ),
      AppSurfaceTone.danger => (scheme.errorContainer, scheme.error.withValues(alpha: 0.45)),
    };

    // Keep the decorated Container contract, but add an inner transparent
    // Material so ListTile/SwitchListTile and ink splashes inside the surface
    // paint on top of the decoration instead of being hidden by it.
    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Tonal card with a hairline ring. A named alias around [AppSurface] so new
/// Counterline surfaces can communicate the card contract directly.
class AppTonalCard extends StatelessWidget {
  const AppTonalCard({
    super.key,
    required this.child,
    this.tone = AppSurfaceTone.base,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
  });

  final Widget child;
  final AppSurfaceTone tone;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return AppSurface(tone: tone, padding: padding, child: child);
  }
}

/// Full-width primary action. Use for the single most useful action on a
/// screen. [loading] disables the button and replaces the label with a
/// progress indicator so a slow write cannot be double-submitted.
class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final disabled = loading ? null : onPressed;
    final scheme = Theme.of(context).colorScheme;
    final child = loading
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: scheme.onSurfaceVariant),
          )
        : Text(label);

    final button = icon != null && !loading
        ? FilledButton.icon(onPressed: disabled, icon: Icon(icon), label: child)
        : FilledButton(onPressed: disabled, child: child);

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Secondary action for recovery or a non-dominant path. The primary action
/// remains the filled button.
class AppSecondaryButton extends StatelessWidget {
  const AppSecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final button = icon == null
        ? OutlinedButton(onPressed: onPressed, child: Text(label))
        : OutlinedButton.icon(onPressed: onPressed, icon: Icon(icon), label: Text(label));
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Full-pill action/toggle used for status chips, filter pills and compact
/// shell shortcuts. Selected state uses the quiet tonic surface plus a pine
/// hairline; disabled state uses a muted stone fill and blocks taps.
class AppPillButton extends StatelessWidget {
  const AppPillButton({
    super.key,
    required this.label,
    this.onPressed,
    this.selected = false,
    this.icon,
    this.counterlineIcon,
    this.badgeCount,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool selected;
  final IconData? icon;
  final CounterlineIconName? counterlineIcon;
  final int? badgeCount;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final foreground = WidgetStateProperty.resolveWith<Color>((states) {
      if (states.contains(WidgetState.disabled)) {
        return scheme.onSurfaceVariant.withValues(alpha: 0.55);
      }
      return selected ? scheme.primary : scheme.onSurface;
    });
    final background = WidgetStateProperty.resolveWith<Color>((states) {
      if (states.contains(WidgetState.disabled)) {
        return scheme.surfaceContainer;
      }
      if (states.contains(WidgetState.pressed) || states.contains(WidgetState.hovered)) {
        return scheme.surfaceContainerLow;
      }
      return selected ? context.counterlineColors.surfaceVariant : scheme.surfaceContainerLowest;
    });
    final side = WidgetStateProperty.resolveWith<BorderSide>((states) {
      if (states.contains(WidgetState.disabled)) {
        return BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5));
      }
      if (selected) {
        return BorderSide(color: scheme.primary.withValues(alpha: 0.4));
      }
      return BorderSide(color: scheme.outlineVariant);
    });

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (counterlineIcon != null) ...[
          CounterlineIcon(counterlineIcon!, size: 18, color: foreground.resolve({})),
          const SizedBox(width: AppSpacing.sm),
        ] else if (icon != null) ...[
          Icon(icon, size: 18),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
        if (badgeCount != null && badgeCount! > 0) ...[
          const SizedBox(width: AppSpacing.xs),
          Container(
            key: const Key('pill-badge'),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: selected ? scheme.primary : scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(AppRadii.full),
            ),
            child: Text(
              '$badgeCount',
              style: AppTypography.monoSm.copyWith(
                color: selected ? scheme.onPrimary : scheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ],
    );

    final button = OutlinedButton(
      onPressed: onPressed,
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
        ),
        foregroundColor: foreground,
        backgroundColor: background,
        side: side,
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      child: content,
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Text field wrapper that keeps label, helper, and error placement
/// consistent. Validation copy comes from the caller; this widget never
/// validates or persists values.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.helperText,
    this.errorText,
    this.enabled = true,
    this.obscureText = false,
    this.keyboardType,
    this.maxLines = 1,
    this.maxLength,
    this.prefixIcon,
    this.prefixCounterlineIcon,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? helperText;
  final String? errorText;
  final bool enabled;
  final bool obscureText;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? maxLength;
  final IconData? prefixIcon;
  final CounterlineIconName? prefixCounterlineIcon;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final Widget? prefix = prefixCounterlineIcon != null
        ? Padding(
            padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
            child: CounterlineIcon(
              prefixCounterlineIcon!,
              size: 20,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        : prefixIcon == null
        ? null
        : Icon(prefixIcon);

    return TextField(
      controller: controller,
      enabled: enabled,
      obscureText: obscureText,
      keyboardType: keyboardType,
      maxLines: maxLines,
      maxLength: maxLength,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helperText,
        errorText: errorText,
        prefixIcon: prefix,
      ),
    );
  }
}

/// Status tone used by [AppStatusBadge]. Every tone must pair with a word or
/// icon; colour alone is never the message.
enum AppStatusTone { neutral, positive, attention, danger }

class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    super.key,
    required this.label,
    this.tone = AppStatusTone.neutral,
    this.icon,
    this.counterlineIcon,
  });

  final String label;
  final AppStatusTone tone;
  final IconData? icon;
  final CounterlineIconName? counterlineIcon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (background, foreground) = switch (tone) {
      AppStatusTone.neutral => (scheme.surfaceContainer, scheme.onSurfaceVariant),
      AppStatusTone.positive => (context.counterlineColors.surfaceVariant, scheme.primary),
      AppStatusTone.attention => (scheme.secondaryContainer, scheme.onSecondaryContainer),
      AppStatusTone.danger => (scheme.errorContainer, scheme.onErrorContainer),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (counterlineIcon != null) ...[
            CounterlineIcon(counterlineIcon!, size: 14, color: foreground),
            const SizedBox(width: AppSpacing.xs),
          ] else if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: foreground, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Verified/unverified customer badge. Verified uses the high-contrast pine
/// verified token; unverified uses the warm terracotta-apricot container so
/// staff can triage at a glance.
class AppVerificationBadge extends StatelessWidget {
  const AppVerificationBadge({super.key, required this.verified, this.label, this.compact = false});

  final bool verified;
  final String? label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = verified ? CounterlineColors.verified : scheme.secondaryContainer;
    final foreground = verified ? CounterlineColors.onVerified : scheme.onSecondaryContainer;

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CounterlineIcon(
          verified ? CounterlineIcons.verified : CounterlineIcons.shield,
          size: compact ? 14 : 16,
          color: foreground,
        ),
        if (label != null) ...[
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSm.copyWith(color: foreground),
            ),
          ),
        ],
      ],
    );

    return Semantics(
      label: label,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.sm : AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadii.full),
        ),
        child: content,
      ),
    );
  }
}

/// Initials avatar with an optional verified overlay. Purely presentational;
/// the caller supplies the customer name and the badge state.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    this.name,
    this.initials,
    this.icon,
    this.size = 40,
    this.verified = false,
    this.verifiedLabel,
  });

  final String? name;
  final String? initials;
  final CounterlineIconName? icon;
  final double size;
  final bool verified;
  final String? verifiedLabel;

  String _resolveInitials() {
    if (initials != null && initials!.trim().isNotEmpty) {
      return initials!.trim().toUpperCase();
    }
    final source = (name ?? '').trim();
    if (source.isEmpty) return '?';
    final parts = source.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts[1].characters.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final badgeSize = size * 0.4;
    final avatar = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        shape: BoxShape.circle,
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.65)),
      ),
      child: icon != null
          ? CounterlineIcon(icon!, size: size * 0.5, color: scheme.onPrimaryContainer)
          : Text(
              _resolveInitials(),
              style: AppTypography.labelMd.copyWith(color: scheme.onPrimaryContainer),
            ),
    );

    if (!verified) return avatar;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: badgeSize,
              height: badgeSize,
              decoration: BoxDecoration(
                color: CounterlineColors.verified,
                shape: BoxShape.circle,
                border: Border.all(color: scheme.surfaceContainerLowest, width: 1.5),
              ),
              alignment: Alignment.center,
              child: CounterlineIcon(
                CounterlineIcons.verified,
                size: badgeSize * 0.65,
                color: CounterlineColors.onVerified,
                semanticLabel: verifiedLabel,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Centered empty-state treatment with an optional recovery action. The
/// caller supplies all copy so the widget stays localization-agnostic.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.counterlineIcon,
    this.action,
  });

  final String title;
  final String? message;
  final IconData icon;
  final CounterlineIconName? counterlineIcon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: context.counterlineColors.surfaceVariant,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: counterlineIcon != null
                  ? CounterlineIcon(counterlineIcon!, color: scheme.primary, size: 26)
                  : Icon(icon, color: scheme.primary, size: 26),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
          if (action != null) ...[const SizedBox(height: AppSpacing.md), action!],
        ],
      ),
    );
  }
}
