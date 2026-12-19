// Notification health screen (TASK-MOB-008 AC1–AC3): per-check states,
// last successful push, test push, and OEM-specific guidance with deep
// links. States render as ok / problem / unknown — unknown keeps the home
// warning quiet (probe wiring lands with TASK-OPS-004).
//
// TASK-MOB-049: Counterline tonal cards, Fraunces headings, pine primary
// actions, custom icons and warm badges. Existing keys and texts stay put.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../auth/auth_providers.dart';
import '../data/notification_models.dart';
import '../data/notification_repository.dart';
import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';

class NotificationHealthScreen extends ConsumerWidget {
  const NotificationHealthScreen({super.key, required this.businessId});

  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final health = ref.watch(notificationHealthProvider(businessId));
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthTitle)),
      body: health.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: AppEmptyState(
            key: const Key('health-error'),
            counterlineIcon: CounterlineIcons.bell,
            title: l10n.error,
            message: '$e',
            action: AppSecondaryButton(
              key: const Key('health-retry'),
              label: l10n.retry,
              onPressed: () => ref.invalidate(notificationHealthProvider(businessId)),
            ),
          ),
        ),
        data: (h) {
          final guidance = guidanceActionsFor(h.probe.oemBrand);
          // Tri-state: unknown probes (no plugin wiring yet) render every
          // check as unknown, never as a false alarm.
          bool? tri(bool v) => h.probe.supported ? v : null;
          return ListView(
            key: const Key('health-list'),
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              AppSurface(
                radius: AppRadii.xxl,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _row(context, l10n.healthPermission, tri(h.probe.permissionGranted)),
                    _row(context, l10n.healthBattery, tri(h.probe.batteryExempt)),
                    _row(
                      context,
                      l10n.healthAlarm,
                      tri(h.probe.exactAlarmAllowed || h.probe.fullScreenAllowed),
                    ),
                    FutureBuilder<bool>(
                      future: ref
                          .read(notificationRepositoryProvider)
                          .hasRegisteredToken(ref.read(authUidProvider)),
                      builder: (context, snap) =>
                          _row(context, l10n.healthToken, tri(snap.data ?? false)),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        CounterlineIcon(
                          CounterlineIcons.waitingLine,
                          size: 16,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            h.lastPushOkAt == null
                                ? l10n.lastPushNever
                                : l10n.lastPushAt(
                                    DateFormat.yMd(
                                      localeName,
                                    ).add_Hm().format(h.lastPushOkAt!.toLocal()),
                                  ),
                            style: AppTypography.monoSm.copyWith(color: colors.onSurfaceVariant),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (!h.isUnknown && !h.probe.permissionGranted) ...[
                AppSecondaryButton(
                  key: const Key('health-request-permission'),
                  label: l10n.requestPermission,
                  icon: Icons.notifications_outlined,
                  expand: true,
                  onPressed: () async {
                    await ref.read(notificationProbeProvider).requestNotificationPermission();
                    ref.invalidate(notificationHealthProvider(businessId));
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              AppPrimaryButton(
                key: const Key('health-test-push'),
                label: l10n.healthTestPush,
                icon: Icons.notifications_active_outlined,
                onPressed: () => _testPush(context, ref),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppSurface(
                key: const Key('health-guidance'),
                tone: AppSurfaceTone.quiet,
                radius: AppRadii.xxl,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CounterlineIcon(CounterlineIcons.settings, size: 18, color: scheme.primary),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            l10n.guidanceTitle(brandLabel(h.probe.oemBrand, l10n)),
                            style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _steps(h.probe.oemBrand, l10n),
                      style: AppTypography.bodySm.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    if (h.probe.supported) ...[
                      const SizedBox(height: AppSpacing.md),
                      AppSecondaryButton(
                        key: const Key('health-open-oem'),
                        label: l10n.openSettings,
                        icon: Icons.open_in_new,
                        expand: true,
                        onPressed: () async {
                          final probe = ref.read(notificationProbeProvider);
                          for (final link in guidance.deepLinks) {
                            try {
                              await probe.openOem(link);
                              break;
                            } catch (_) {
                              continue; // try the next OEM entry point
                            }
                          }
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.section),
            ],
          );
        },
      ),
    );
  }

  Future<void> _testPush(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(notificationRepositoryProvider);
    final userId = ref.read(authUidProvider);
    final ok = await repo.sendTestPush(userId);
    // The invoke response is the receipt (push-dispatch stamps
    // last_push_ok_at on ok); refresh so the header updates.
    ref.invalidate(notificationHealthProvider(businessId));
    messenger.showSnackBar(SnackBar(content: Text(ok ? l10n.testPushSent : l10n.testPushFailed)));
  }

  Widget _row(BuildContext context, String label, bool? state) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final (counterlineIcon, iconColor, text, tone) = state == null
        ? (CounterlineIcons.shield, colors.outline, l10n.stateUnknown, AppStatusTone.neutral)
        : state
        ? (CounterlineIcons.checkCircle, scheme.primary, l10n.stateOk, AppStatusTone.positive)
        : (CounterlineIcons.shield, scheme.error, l10n.stateProblem, AppStatusTone.danger);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          CounterlineIcon(counterlineIcon, color: iconColor, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(label, style: AppTypography.bodyMd.copyWith(color: colors.onSurface)),
          ),
          const SizedBox(width: AppSpacing.sm),
          AppStatusBadge(
            key: Key('health-state-$label'),
            label: text,
            tone: tone,
            counterlineIcon: counterlineIcon,
          ),
        ],
      ),
    );
  }

  String brandLabel(OemBrand brand, AppLocalizations l10n) => switch (brand) {
    OemBrand.xiaomi => 'Xiaomi / Redmi / Poco',
    OemBrand.oppo => 'Oppo / Realme / OnePlus',
    OemBrand.vivo => 'Vivo / iQOO',
    OemBrand.samsung => 'Samsung',
    OemBrand.other => l10n.brandOther,
  };

  String _steps(OemBrand brand, AppLocalizations l10n) => switch (brand) {
    OemBrand.xiaomi => l10n.stepsXiaomi,
    OemBrand.oppo => l10n.stepsOppo,
    OemBrand.vivo => l10n.stepsVivo,
    OemBrand.samsung => l10n.stepsSamsung,
    OemBrand.other => l10n.stepsOther,
  };
}
