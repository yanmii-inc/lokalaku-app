// Desktop presentation for single-column screens (profile editor, photos,
// brand flows, settings, team, ...). On phones each screen stays a full
// page. On desktop (>= 840dp) the same screen opens in a right-side panel
// over a dimmed current screen, so forms and lists keep a comfortable width
// instead of stretching across the whole window.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Width breakpoint at which [pushAppDetail] switches from a full page route
/// to the right-side desktop panel. Matches the home shell breakpoint.
const double kAppDetailPanelBreakpoint = 840.0;

/// Minimum panel width on a desktop window.
const double kAppDetailPanelMinWidth = 480.0;

/// Pushes [builder] as a detail screen.
///
/// Phones (< [kAppDetailPanelBreakpoint]): standard full-screen page route.
/// Desktop: modal right-side panel with [width], capped to 55% of the window
/// and never below [kAppDetailPanelMinWidth]. Tapping the dimmed area behind
/// the panel dismisses it; screens with unsaved changes can still block that
/// with [PopScope].
Future<T?> pushAppDetail<T>(BuildContext context, WidgetBuilder builder, {double width = 640}) {
  final screenWidth = MediaQuery.sizeOf(context).width;
  if (screenWidth < kAppDetailPanelBreakpoint) {
    return Navigator.of(context).push<T>(MaterialPageRoute<T>(builder: builder));
  }
  final panelWidth = math.min(width, math.max(kAppDetailPanelMinWidth, screenWidth * 0.55));
  final l10n = MaterialLocalizations.of(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: l10n.modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.32),
    transitionDuration: AppMotion.surfaceEnter,
    pageBuilder: (dialogContext, _, _) => Align(
      alignment: Alignment.centerRight,
      child: SizedBox(
        width: panelWidth,
        height: double.infinity,
        child: Material(
          key: const Key('app-detail-panel'),
          color: Theme.of(dialogContext).colorScheme.surface,
          elevation: 8,
          borderRadius: const BorderRadius.horizontal(left: Radius.circular(AppRadii.xxl)),
          clipBehavior: Clip.antiAlias,
          child: builder(dialogContext),
        ),
      ),
    ),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.enterCurve,
        reverseCurve: AppMotion.exitCurve,
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: AppMotion.reduced(context) ? Offset.zero : const Offset(1, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      );
    },
  );
}
