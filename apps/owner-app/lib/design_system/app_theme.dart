// Counterline (Botanical Atelier) design-system tokens and Material 3 themes
// (TASK-MOB-044). Values mirror
// docs/design/demo-ui/mockup/counterline_design_system.md.
//
// Keep this file free of screen-specific styling; primitives live in
// app_primitives.dart and custom stroke icons in counterline_icons.dart.
import 'package:flutter/material.dart';

/// Complete Counterline colour token set for one brightness. Keeping the
/// full palette in a typed object lets light and dark themes share exactly
/// the same structural names.
@immutable
class CounterlineColorTokens {
  const CounterlineColorTokens({
    required this.accent,
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.onWarning,
    required this.verified,
    required this.onVerified,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.tertiary,
    required this.onTertiary,
    required this.tertiaryContainer,
    required this.onTertiaryContainer,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.background,
    required this.onBackground,
    required this.surface,
    required this.surfaceDim,
    required this.surfaceBright,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.onSurface,
    required this.surfaceVariant,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.inverseSurface,
    required this.inverseOnSurface,
    required this.inversePrimary,
  });

  final Color accent;
  final Color success;
  final Color onSuccess;
  final Color warning;
  final Color onWarning;
  final Color verified;
  final Color onVerified;

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color tertiary;
  final Color onTertiary;
  final Color tertiaryContainer;
  final Color onTertiaryContainer;
  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;
  final Color background;
  final Color onBackground;
  final Color surface;
  final Color surfaceDim;
  final Color surfaceBright;
  final Color surfaceContainerLowest;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;
  final Color onSurface;
  final Color surfaceVariant;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;
  final Color inverseSurface;
  final Color inverseOnSurface;
  final Color inversePrimary;
}

/// Counterline light and dark palettes plus the shared status tokens.
abstract final class CounterlineColors {
  static const accent = Color(0xFFD97707);
  static const success = Color(0xFF0E5A3E);
  static const onSuccess = Color(0xFFFFFDF9);
  static const warning = Color(0xFFB85014);
  static const onWarning = Color(0xFFFFFDF9);
  static const verified = Color(0xFF0E5A3E);
  static const onVerified = Color(0xFFFFFDF9);

  static const light = CounterlineColorTokens(
    accent: accent,
    success: success,
    onSuccess: onSuccess,
    warning: warning,
    onWarning: onWarning,
    verified: verified,
    onVerified: onVerified,
    primary: Color(0xFF0E4D36),
    onPrimary: Color(0xFFFFFDF9),
    primaryContainer: Color(0xFF19694B),
    onPrimaryContainer: Color(0xFFD8F3E5),
    secondary: Color(0xFFB85014),
    onSecondary: Color(0xFFFFFDF9),
    secondaryContainer: Color(0xFFFCEAD9),
    onSecondaryContainer: Color(0xFF6E2B07),
    tertiary: Color(0xFF6B2D38),
    onTertiary: Color(0xFFFFFDF9),
    tertiaryContainer: Color(0xFFFADCE0),
    onTertiaryContainer: Color(0xFF561D26),
    error: Color(0xFFC82333),
    onError: Color(0xFFFFFDF9),
    errorContainer: Color(0xFFFDE2E4),
    onErrorContainer: Color(0xFF8B1722),
    background: Color(0xFFF5F2EB),
    onBackground: Color(0xFF191C19),
    surface: Color(0xFFF5F2EB),
    surfaceDim: Color(0xFFE3DED3),
    surfaceBright: Color(0xFFFFFDF9),
    surfaceContainerLowest: Color(0xFFFFFDF9),
    surfaceContainerLow: Color(0xFFECE8DF),
    surfaceContainer: Color(0xFFE3DED3),
    surfaceContainerHigh: Color(0xFFDAD4C7),
    surfaceContainerHighest: Color(0xFFCFC8B9),
    onSurface: Color(0xFF191C19),
    surfaceVariant: Color(0xFFDDE7DF),
    onSurfaceVariant: Color(0xFF494E48),
    outline: Color(0xFF72766D),
    outlineVariant: Color(0xFFDDD7CA),
    inverseSurface: Color(0xFF1D241E),
    inverseOnSurface: Color(0xFFF5F2EB),
    inversePrimary: Color(0xFF74D9A6),
  );

  static const dark = CounterlineColorTokens(
    accent: accent,
    success: success,
    onSuccess: onSuccess,
    warning: warning,
    onWarning: onWarning,
    verified: verified,
    onVerified: onVerified,
    primary: Color(0xFF93D5AE),
    onPrimary: Color(0xFF003822),
    primaryContainer: Color(0xFF1B5E3F),
    onPrimaryContainer: Color(0xFF93D5AE),
    secondary: Color(0xFFFFB77D),
    onSecondary: Color(0xFF4D2600),
    secondaryContainer: Color(0xFF6E3900),
    onSecondaryContainer: Color(0xFFFFEDE3),
    tertiary: Color(0xFFFFB3B5),
    onTertiary: Color(0xFF561D22),
    tertiaryContainer: Color(0xFF813F43),
    onTertiaryContainer: Color(0xFFFFDADA),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    background: Color(0xFF111412),
    onBackground: Color(0xFFE1E3DE),
    surface: Color(0xFF111412),
    surfaceDim: Color(0xFF111412),
    surfaceBright: Color(0xFF363A37),
    surfaceContainerLowest: Color(0xFF0B0F0C),
    surfaceContainerLow: Color(0xFF191C1A),
    surfaceContainer: Color(0xFF1D201E),
    surfaceContainerHigh: Color(0xFF272B28),
    surfaceContainerHighest: Color(0xFF323633),
    onSurface: Color(0xFFE1E3DE),
    surfaceVariant: Color(0xFF404942),
    onSurfaceVariant: Color(0xFFBFC9C0),
    outline: Color(0xFF8A938B),
    outlineVariant: Color(0xFF404942),
    inverseSurface: Color(0xFFE1E3DE),
    inverseOnSurface: Color(0xFF2E312E),
    inversePrimary: Color(0xFF296A4A),
  );
}

/// Resolves the active Counterline palette for the current theme brightness.
extension CounterlineBuildContextX on BuildContext {
  CounterlineColorTokens get counterlineColors => Theme.of(this).brightness == Brightness.dark
      ? CounterlineColors.dark
      : CounterlineColors.light;
}

/// Backward-compatible semantic aliases used by existing screens. New
/// Counterline work should prefer [CounterlineColors] / `Theme.of(context)`.
abstract final class AppColors {
  static const ink = Color(0xFF191C19);
  static const paper = Color(0xFFF5F2EB);
  static const card = Color(0xFFFFFDF9);
  static const surface = card;
  static const forest = Color(0xFF0E4D36);
  static const mist = Color(0xFFDDE7DF);
  static const marigold = CounterlineColors.accent;
  static const error = Color(0xFFC82333);

  static const onForest = Color(0xFFFFFDF9);
  static const onError = Color(0xFFFFFDF9);
  static const onPrimaryContainer = Color(0xFFD8F3E5);
  static const secondary = Color(0xFFB85014);
  static const onSecondary = Color(0xFFFFFDF9);
  static const secondaryContainer = Color(0xFFFCEAD9);
  static const onSecondaryContainer = Color(0xFF6E2B07);
  static const tertiary = Color(0xFF6B2D38);
  static const onTertiary = Color(0xFFFFFDF9);
  static const onSurfaceVariant = Color(0xFF494E48);
  static const outline = Color(0xFF72766D);
  static const outlineVariant = Color(0xFFDDD7CA);

  static const verified = CounterlineColors.verified;
  static const onVerified = CounterlineColors.onVerified;
  static const warning = CounterlineColors.warning;
  static const onWarning = CounterlineColors.onWarning;
  static const success = CounterlineColors.success;
  static const onSuccess = CounterlineColors.onSuccess;
  static const accent = CounterlineColors.accent;

  /// Derived quiet surfaces used by [AppSurface] and status/empty states.
  static const quietSurface = Color(0xFFECE8DF);
  static const neutralSurface = Color(0xFFE3DED3);
  static const attentionSurface = Color(0xFFFCEAD9);
  static const dangerSurface = Color(0xFFFDE2E4);
  static const errorContainer = Color(0xFFFDE2E4);
  static const onErrorContainer = Color(0xFF8B1722);
}

/// Counterline 4px grid / 8px primary rhythm.
abstract final class AppSpacing {
  static const unit = 4.0;
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const section = 32.0;
  static const pageMargin = 16.0;

  // Explicit gutter names from the design-system token file.
  static const gutterXs = xs;
  static const gutterSm = sm;
  static const gutterMd = md;
  static const gutterLg = lg;
  static const gutterXl = xl;
}

/// Crisp Counter radii: 4 / 8 / 10 / 12 / 16 / full.
abstract final class AppRadii {
  static const sm = 4.0;
  static const md = 8.0;
  static const lg = 10.0;
  static const xl = 12.0;
  static const xxl = 16.0;
  static const full = 9999.0;

  static const button = 8.0;
  static const card = 10.0;
  static const bubble = 12.0;
  static const sheet = 16.0;

  /// Legacy alias kept for existing call sites.
  static const pill = full;
}

/// Elevation is deliberately restrained: tonal surfaces, hairline rings and
/// soft ambient shadows carry depth instead of heavy Material elevation.
abstract final class AppElevation {
  static const flat = 0.0;
  static const floating = 3.0;
}

/// Counterline typography scale. Timestamps, wait times and call timers use
/// [monoMd]/[monoSm] which always enable tabular numerals.
abstract final class AppTypography {
  static const displayFamily = 'Fraunces';
  static const bodyFamily = 'Plus Jakarta Sans';
  static const monoFamily = 'Source Code Pro';

  static const tabularFigures = <FontFeature>[FontFeature.tabularFigures()];

  static const displayLg = TextStyle(
    fontFamily: displayFamily,
    fontSize: 36,
    fontWeight: FontWeight.w600,
    height: 42 / 36,
    letterSpacing: -0.5,
    fontFeatures: tabularFigures,
  );
  static const displayLgMobile = TextStyle(
    fontFamily: displayFamily,
    fontSize: 28,
    fontWeight: FontWeight.w600,
    height: 34 / 28,
    letterSpacing: -0.25,
    fontFeatures: tabularFigures,
  );
  static const headlineLg = TextStyle(
    fontFamily: displayFamily,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    height: 30 / 24,
    letterSpacing: -0.2,
  );
  static const headlineMd = TextStyle(
    fontFamily: displayFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 26 / 20,
    letterSpacing: -0.15,
  );
  static const titleLg = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 24 / 18,
  );
  static const titleMd = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 22 / 16,
  );
  static const bodyLg = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 22 / 15,
  );
  static const bodyMd = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 20 / 14,
  );
  static const bodySm = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 16 / 12,
    letterSpacing: 0.1,
  );
  static const labelLg = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 18 / 14,
    letterSpacing: 0.1,
  );
  static const labelMd = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 16 / 12,
    letterSpacing: 0.2,
  );
  static const labelSm = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 14 / 11,
    letterSpacing: 0.25,
  );

  /// Unified pane and card section heading. Use through `AppSectionHeader`
  /// so every section label shares one weight, tracking and muted ink.
  static const sectionLabel = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    height: 16 / 12,
    letterSpacing: 0.7,
  );
  static const monoMd = TextStyle(
    fontFamily: monoFamily,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 18 / 13,
    fontFeatures: tabularFigures,
  );
  static const monoSm = TextStyle(
    fontFamily: monoFamily,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 14 / 11,
    fontFeatures: tabularFigures,
  );
}

/// Crisp, immediate Counterline motion tokens with reduced-motion support.
abstract final class AppMotion {
  static const stateChange = Duration(milliseconds: 100);
  static const surfaceEnter = Duration(milliseconds: 220);
  static const surfaceExit = Duration(milliseconds: 150);

  static const stateCurve = Curves.easeOut;
  static const enterCurve = Cubic(0.2, 0, 0, 1);
  static const exitCurve = Cubic(0.3, 0, 1, 1);

  /// True when the platform/user prefers reduced motion.
  static bool reduced(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    return media?.disableAnimations ?? false;
  }

  /// Returns [base] unless reduced motion is requested, in which case it
  /// collapses to [Duration.zero].
  static Duration duration(BuildContext context, Duration base) {
    return reduced(context) ? Duration.zero : base;
  }

  static Duration state(BuildContext context) => duration(context, stateChange);
  static Duration enter(BuildContext context) => duration(context, surfaceEnter);
  static Duration exit(BuildContext context) => duration(context, surfaceExit);
}

/// Counterline Material 3 themes for light and dark palettes.
abstract final class AppTheme {
  static ThemeData light() => _build(CounterlineColors.light, Brightness.light);

  static ThemeData dark() => _build(CounterlineColors.dark, Brightness.dark);

  static ThemeData _build(CounterlineColorTokens c, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.onPrimary,
      primaryContainer: c.primaryContainer,
      onPrimaryContainer: c.onPrimaryContainer,
      secondary: c.secondary,
      onSecondary: c.onSecondary,
      secondaryContainer: c.secondaryContainer,
      onSecondaryContainer: c.onSecondaryContainer,
      tertiary: c.tertiary,
      onTertiary: c.onTertiary,
      tertiaryContainer: c.tertiaryContainer,
      onTertiaryContainer: c.onTertiaryContainer,
      error: c.error,
      onError: c.onError,
      errorContainer: c.errorContainer,
      onErrorContainer: c.onErrorContainer,
      surface: c.surface,
      onSurface: c.onSurface,
      onSurfaceVariant: c.onSurfaceVariant,
      surfaceDim: c.surfaceDim,
      surfaceBright: c.surfaceBright,
      surfaceContainerLowest: c.surfaceContainerLowest,
      surfaceContainerLow: c.surfaceContainerLow,
      surfaceContainer: c.surfaceContainer,
      surfaceContainerHigh: c.surfaceContainerHigh,
      surfaceContainerHighest: c.surfaceContainerHighest,
      outline: c.outline,
      outlineVariant: c.outlineVariant,
      shadow: const Color(0xFF000000),
      scrim: const Color(0xFF000000),
      inverseSurface: c.inverseSurface,
      onInverseSurface: c.inverseOnSurface,
      inversePrimary: c.inversePrimary,
    );

    final base = ThemeData(
      brightness: brightness,
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      fontFamily: AppTypography.bodyFamily,
      visualDensity: VisualDensity.standard,
    );

    final textTheme = base.textTheme
        .apply(
          bodyColor: c.onSurface,
          displayColor: c.onSurface,
          fontFamily: AppTypography.bodyFamily,
        )
        .copyWith(
          displayLarge: AppTypography.displayLg.copyWith(color: c.onSurface),
          displayMedium: AppTypography.headlineLg.copyWith(color: c.onSurface),
          displaySmall: AppTypography.headlineMd.copyWith(color: c.onSurface),
          headlineLarge: AppTypography.displayLgMobile.copyWith(color: c.onSurface),
          headlineMedium: AppTypography.headlineLg.copyWith(color: c.onSurface),
          headlineSmall: AppTypography.headlineMd.copyWith(color: c.onSurface),
          titleLarge: AppTypography.titleLg.copyWith(color: c.onSurface),
          titleMedium: AppTypography.titleMd.copyWith(color: c.onSurface),
          titleSmall: AppTypography.labelLg.copyWith(color: c.onSurface),
          bodyLarge: AppTypography.bodyLg.copyWith(color: c.onSurface),
          bodyMedium: AppTypography.bodyMd.copyWith(color: c.onSurface),
          bodySmall: AppTypography.bodySm.copyWith(color: c.onSurfaceVariant),
          labelLarge: AppTypography.labelLg.copyWith(color: c.onSurface),
          labelMedium: AppTypography.labelMd.copyWith(color: c.onSurfaceVariant),
          labelSmall: AppTypography.labelSm.copyWith(color: c.onSurfaceVariant),
        );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: c.surfaceContainerLowest,
        foregroundColor: c.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: AppElevation.flat,
        scrolledUnderElevation: AppElevation.flat,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: c.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: AppElevation.flat,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: BorderSide(color: c.outlineVariant.withValues(alpha: 0.65)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: c.outlineVariant.withValues(alpha: 0.6),
        thickness: 1,
        space: AppSpacing.lg,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.button),
          borderSide: BorderSide(color: c.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.button),
          borderSide: BorderSide(color: c.outlineVariant),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.button),
          borderSide: BorderSide(color: c.outlineVariant.withValues(alpha: 0.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.button),
          borderSide: BorderSide(color: c.primary, width: 1.75),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.button),
          borderSide: BorderSide(color: c.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.button),
          borderSide: BorderSide(color: c.error, width: 1.75),
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(color: c.onSurfaceVariant),
        hintStyle: textTheme.bodyMedium?.copyWith(color: c.onSurfaceVariant),
        helperStyle: textTheme.bodySmall,
        errorStyle: textTheme.bodySmall?.copyWith(color: c.error),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          disabledBackgroundColor: c.surfaceContainer,
          disabledForegroundColor: c.onSurfaceVariant,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.button)),
          textStyle: textTheme.labelLarge,
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.primary,
          disabledForegroundColor: c.onSurfaceVariant,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          side: BorderSide(color: c.outlineVariant),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.button)),
          textStyle: textTheme.labelLarge,
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.primary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.button)),
          textStyle: textTheme.labelLarge,
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surfaceContainerLowest,
        selectedColor: c.surfaceVariant,
        disabledColor: c.surfaceContainer,
        labelStyle: textTheme.labelMedium?.copyWith(color: c.onSurface),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(color: c.primary),
        side: BorderSide(color: c.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.full)),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        indicatorColor: c.surfaceVariant,
        elevation: AppElevation.flat,
        height: 72,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            color: selected ? c.primary : c.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? c.primary : c.onSurfaceVariant, size: 24);
        }),
      ),
      listTileTheme: ListTileThemeData(
        textColor: c.onSurface,
        iconColor: c.onSurfaceVariant,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        minVerticalPadding: AppSpacing.sm,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: c.inverseOnSurface),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.md)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.sheet)),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.sheet)),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.primary,
        linearTrackColor: c.surfaceVariant,
        circularTrackColor: c.surfaceVariant,
      ),
      iconTheme: IconThemeData(color: c.onSurface),
    );
  }
}
