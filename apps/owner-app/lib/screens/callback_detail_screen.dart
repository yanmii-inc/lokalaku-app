// Callback detail (TASK-MOB-042, slice S4).
//
// The row's inline actions stay for quick handling; this screen exists so a
// callback can be read (note, age, status) before dialling and so the
// handled/expired states have somewhere honest to live. Opening the dialer
// or WhatsApp never marks the request done — only the explicit action does.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../auth/auth_providers.dart';
import '../data/callback_repository.dart';
import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';
import '../services/callback_launcher.dart';

class CallbackDetailScreen extends ConsumerWidget {
  const CallbackDetailScreen({
    super.key,
    required this.businessId,
    required this.callbackId,
    required this.fallback,
  });

  final String businessId;
  final String callbackId;

  /// Used before the list refreshes or if the row is no longer returned.
  final Callback fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final callbacks = ref.watch(callbacksProvider(businessId));
    final cb =
        callbacks.valueOrNull?.firstWhere((c) => c.id == callbackId, orElse: () => fallback) ??
        fallback;

    final expired = cb.status == 'expired';
    final handled = !cb.isNew && !expired;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.callbacksTitle)),
      body: ListView(
        key: const Key('callback-detail'),
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Row(
            children: [
              Expanded(child: Text(cb.name, style: Theme.of(context).textTheme.titleLarge)),
              AppStatusBadge(
                key: const Key('callback-detail-status'),
                label: expired
                    ? l10n.callbackStatusExpired
                    : handled
                    ? l10n.callbackStatusHandled
                    : l10n.callbackStatusNew,
                tone: expired
                    ? AppStatusTone.danger
                    : handled
                    ? AppStatusTone.positive
                    : AppStatusTone.attention,
                icon: expired
                    ? Icons.error_outline
                    : handled
                    ? Icons.check_circle_outline
                    : Icons.fiber_new_outlined,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(cb.phone, style: Theme.of(context).textTheme.bodyMedium),
          if (cb.createdAt != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              DateFormat.yMMMd(localeName).add_Hm().format(cb.createdAt!.toLocal()),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          if ((cb.note ?? '').isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(l10n.callbackNoteLabel, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            AppSurface(child: Text(cb.note!)),
          ],
          if (handled) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.callbackHandledAt(
                cb.handledAt == null
                    ? l10n.callbackStatusHandled
                    : DateFormat.Hm(localeName).format(cb.handledAt!.toLocal()),
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          if (expired) ...[
            const SizedBox(height: AppSpacing.md),
            AppSurface(tone: AppSurfaceTone.danger, child: Text(l10n.callbackExpiredBody)),
          ],
          if (cb.isNew) ...[
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: AppPrimaryButton(
                    key: const Key('callback-detail-call'),
                    label: l10n.callbackCall,
                    icon: Icons.call_outlined,
                    onPressed: () => _dial(context, ref, l10n, cb),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppSecondaryButton(
                    key: const Key('callback-detail-whatsapp'),
                    label: l10n.callbackWhatsapp,
                    icon: Icons.chat_bubble_outline,
                    expand: true,
                    onPressed: () => _whatsapp(context, ref, l10n, cb),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            AppSecondaryButton(
              key: const Key('callback-detail-done'),
              label: l10n.callbackMarkDone,
              icon: Icons.check,
              expand: true,
              onPressed: () => _markDone(context, ref, l10n, cb),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Future<void> _dial(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    Callback cb,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final ok = await ref.read(callbackLauncherProvider).dial(cb.phone);
      if (!ok) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.error)));
      }
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.error)));
    }
  }

  Future<void> _whatsapp(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    Callback cb,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    var prefill = '';
    try {
      prefill = (await ref.read(contactSettingsProvider(businessId).future)).whatsappPrefill;
    } catch (_) {
      // Default prefill still works when settings are unavailable.
    }
    try {
      final ok = await ref
          .read(callbackLauncherProvider)
          .whatsapp(
            phone: cb.phone,
            message: prefill.isNotEmpty ? prefill : l10n.whatsappPrefillDefault,
          );
      if (!ok) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.error)));
      }
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.error)));
    }
  }

  Future<void> _markDone(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    Callback cb,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(callbackRepositoryProvider)
          .markDone(callbackId: cb.id, userId: ref.read(authUidProvider));
      ref.invalidate(callbacksProvider(businessId));
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.callbackDoneDone)));
    } catch (_) {
      // Keep the request new; only an acknowledged write flips the status.
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.error)));
    }
  }
}
