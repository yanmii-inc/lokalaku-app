// Notification health screen (TASK-MOB-008 AC1–AC3): per-check states,
// last successful push, test push, and OEM-specific guidance with deep
// links. States render as ok / problem / unknown — unknown keeps the home
// warning quiet (probe wiring lands with TASK-OPS-004).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../auth/auth_providers.dart';
import '../data/notification_models.dart';
import '../data/notification_repository.dart';
import '../l10n/app_localizations.dart';

class NotificationHealthScreen extends ConsumerWidget {
  const NotificationHealthScreen({super.key, required this.businessId});

  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final health = ref.watch(notificationHealthProvider(businessId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthTitle)),
      body: health.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (h) {
          final guidance = guidanceActionsFor(h.probe.oemBrand);
          // Tri-state: unknown probes (no plugin wiring yet) render every
          // check as unknown, never as a false alarm.
          bool? tri(bool v) => h.probe.supported ? v : null;
          return ListView(
            key: const Key('health-list'),
            padding: const EdgeInsets.all(16),
            children: [
              _row(context, l10n.healthPermission,
                  tri(h.probe.permissionGranted)),
              _row(context, l10n.healthBattery, tri(h.probe.batteryExempt)),
              _row(
                context,
                l10n.healthAlarm,
                tri(h.probe.exactAlarmAllowed || h.probe.fullScreenAllowed),
              ),
              FutureBuilder<bool>(
                future:
                    ref.read(notificationRepositoryProvider).hasRegisteredToken(
                        ref.read(authUidProvider)),
                builder: (context, snap) => _row(
                  context,
                  l10n.healthToken,
                  tri(snap.data ?? false),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                h.lastPushOkAt == null
                    ? l10n.lastPushNever
                    : l10n.lastPushAt(DateFormat.yMd(localeName)
                        .add_Hm()
                        .format(h.lastPushOkAt!.toLocal())),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              if (!h.isUnknown && !h.probe.permissionGranted)
                OutlinedButton(
                  key: const Key('health-request-permission'),
                  onPressed: () async {
                    await ref
                        .read(notificationProbeProvider)
                        .requestNotificationPermission();
                    ref.invalidate(notificationHealthProvider(businessId));
                  },
                  child: Text(l10n.requestPermission),
                ),
              FilledButton.icon(
                key: const Key('health-test-push'),
                onPressed: () => _testPush(context, ref),
                icon: const Icon(Icons.notifications_active_outlined),
                label: Text(l10n.healthTestPush),
              ),
              const SizedBox(height: 16),
              Text(l10n.guidanceTitle(brandLabel(h.probe.oemBrand, l10n)),
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(_steps(h.probe.oemBrand, l10n)),
              if (h.probe.supported)
                OutlinedButton.icon(
                  key: const Key('health-open-oem'),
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
                  icon: const Icon(Icons.open_in_new),
                  label: Text(l10n.openSettings),
                ),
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
    messenger.showSnackBar(
      SnackBar(content: Text(ok ? l10n.testPushSent : l10n.testPushFailed)),
    );
  }

  Widget _row(BuildContext context, String label, bool? state) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final (icon, color, text) = state == null
        ? (
            Icons.help_outline,
            theme.colorScheme.outline,
            l10n.stateUnknown,
          )
        : state
            ? (
                Icons.check_circle_outline,
                theme.colorScheme.primary,
                l10n.stateOk,
              )
            : (
                Icons.error_outline,
                theme.colorScheme.error,
                l10n.stateProblem,
              );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(label)),
          Text(text,
              key: Key('health-state-$label'),
              style: theme.textTheme.bodySmall?.copyWith(color: color)),
        ],
      ),
    );
  }

  String brandLabel(OemBrand brand, AppLocalizations l10n) =>
      switch (brand) {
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
