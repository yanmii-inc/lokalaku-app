// Local tenant-site preview for demo mode (TASK-MOB-042, slice S6).
//
// The demo must show the public page without a WebView, a build worker, or a
// resolving host. This widget composes the PRD §5.2 section order from the
// same fixtures the rest of the demo uses: hero, quick answers, about,
// services, gallery, hours & location, contact, non-removable footer.
//
// TASK-MOB-049: Counterline tonal surfaces, Fraunces headings, custom icons
// and theme-aware colors; section order and fixture behavior stay unchanged.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/profile_models.dart';
import '../data/profile_repository.dart';
import '../data/site_content_models.dart';
import '../data/site_content_repository.dart';
import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';

/// Whether [profile] is open at [now], using the stored `hours` and the
/// device clock. Demo fixtures use a fixed schedule, so the result is stable
/// per day; no timezone conversion is attempted beyond the local clock.
bool isBusinessOpen(BusinessProfile profile, DateTime now) {
  // OpeningHour.day follows schema.org: 0 = Sunday .. 6 = Saturday.
  final day = now.weekday % 7;
  final minutes = now.hour * 60 + now.minute;
  for (final hour in profile.hours.where((h) => h.day == day)) {
    final open = _toMinutes(hour.open);
    final close = _toMinutes(hour.close);
    if (open == null || close == null) continue;
    if (close >= open && minutes >= open && minutes < close) return true;
    if (close < open && (minutes >= open || minutes < close)) return true;
  }
  return false;
}

int? _toMinutes(String hhmm) {
  final parts = hhmm.split(':');
  if (parts.length != 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return null;
  return h * 60 + m;
}

class DemoSitePreview extends StatelessWidget {
  const DemoSitePreview({super.key, required this.profile, this.content, this.now});

  final BusinessProfile profile;
  final SiteContent? content;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final open = isBusinessOpen(profile, now ?? DateTime.now());
    final quickAnswers = content?.quickAnswers ?? const <String>[];
    final services = profile.services;
    final about = content?.about ?? profile.description;

    return AppSurface(
      key: const Key('demo-site-preview'),
      radius: AppRadii.xxl,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hero: name, category, open status, primary actions.
          Text(profile.name, style: AppTypography.headlineMd.copyWith(color: colors.onSurface)),
          if (profile.category.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              profile.category,
              style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          AppStatusBadge(
            key: const Key('preview-open-status'),
            label: open ? l10n.previewOpenNow : l10n.previewClosed,
            tone: open ? AppStatusTone.positive : AppStatusTone.neutral,
            counterlineIcon: open ? CounterlineIcons.checkCircle : CounterlineIcons.waitingLine,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              if (profile.contact.webChat)
                Expanded(
                  child: AppPrimaryButton(
                    label: l10n.previewChat,
                    icon: Icons.chat_bubble_outline,
                    onPressed: () {},
                  ),
                ),
              if (profile.contact.webChat && profile.contact.requestCallback)
                const SizedBox(width: AppSpacing.sm),
              if (profile.contact.requestCallback)
                Expanded(
                  child: AppSecondaryButton(
                    label: l10n.previewCallback,
                    icon: Icons.phone_callback_outlined,
                    expand: true,
                    onPressed: () {},
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (quickAnswers.isNotEmpty) ...[
            _Section(
              title: l10n.previewQuickAnswers,
              children: [
                for (final qa in quickAnswers)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CounterlineIcon(CounterlineIcons.shield, size: 18, color: scheme.primary),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            qa,
                            style: AppTypography.bodyMd.copyWith(color: colors.onSurface),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
          if (about.isNotEmpty)
            _Section(
              title: l10n.previewAbout,
              children: [
                Text(about, style: AppTypography.bodyMd.copyWith(color: colors.onSurface)),
              ],
            ),
          if (services.isNotEmpty)
            _Section(
              title: l10n.previewServices,
              children: [
                for (final s in services)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.name,
                            style: AppTypography.bodyMd.copyWith(color: colors.onSurface),
                          ),
                        ),
                        if (s.price.isNotEmpty)
                          Text(
                            s.price,
                            style: AppTypography.monoSm.copyWith(color: colors.onSurfaceVariant),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          // Gallery: the demo has no photos, so the empty state is designed
          // rather than hidden — a real site omits the section.
          _Section(
            title: l10n.previewGallery,
            children: [
              AppSurface(
                key: const Key('preview-gallery-empty'),
                tone: AppSurfaceTone.quiet,
                radius: AppRadii.md,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    CounterlineIcon(
                      CounterlineIcons.photo,
                      size: 18,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.previewNoPhotos,
                        style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (profile.hours.isNotEmpty)
            _Section(
              title: l10n.previewHoursLocation,
              children: [
                Text(
                  _hoursSummary(l10n, profile.hours),
                  style: AppTypography.bodyMd.copyWith(color: colors.onSurface),
                ),
                if (profile.address.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    profile.address,
                    style: AppTypography.bodyMd.copyWith(color: colors.onSurface),
                  ),
                ],
              ],
            ),
          _Section(
            title: l10n.previewContact,
            children: [
              if (profile.whatsappEnabled && profile.whatsapp.isNotEmpty)
                Text(
                  'WhatsApp: ${profile.whatsapp}',
                  style: AppTypography.bodyMd.copyWith(color: colors.onSurface),
                ),
              if (profile.telEnabled && profile.contactPhone.isNotEmpty)
                Text(
                  '${l10n.contactTelLabel}: ${profile.contactPhone}',
                  style: AppTypography.bodyMd.copyWith(color: colors.onSurface),
                ),
            ],
          ),
          const Divider(),
          Text(
            l10n.previewFooter,
            key: const Key('preview-footer'),
            style: AppTypography.monoSm.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  String _hoursSummary(AppLocalizations l10n, List<OpeningHour> hours) {
    // Keep the demo honest and short: show the first window plus the range.
    final first = hours.first;
    return '${_dayName(l10n, first.day)} ${first.open}–${first.close}';
  }

  String _dayName(AppLocalizations l10n, int day) => switch (day) {
    0 => 'Minggu',
    1 => 'Senin',
    2 => 'Selasa',
    3 => 'Rabu',
    4 => 'Kamis',
    5 => 'Jumat',
    _ => 'Sabtu',
  };
}

/// Reads the reviewed site content for the demo preview (no network).
final demoSiteContentProvider = FutureProvider.autoDispose.family<SiteContent?, String>(
  (ref, businessId) => ref.watch(siteContentRepositoryProvider).load(businessId),
);

/// Demo publish-preview card: replaces the WebView in demo mode so the
/// walkthrough never depends on a resolving host or a build worker.
class DemoPreviewCard extends ConsumerWidget {
  const DemoPreviewCard({super.key, required this.businessId});

  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final profile = ref.watch(profileProvider(businessId));
    final content = ref.watch(demoSiteContentProvider(businessId)).valueOrNull;
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CounterlineIcon(CounterlineIcons.sparkle, size: 16, color: scheme.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                l10n.previewDemoNote,
                style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        profile.when(
          loading: () =>
              const SizedBox(height: 160, child: Center(child: CircularProgressIndicator())),
          error: (_, __) => AppSurface(
            tone: AppSurfaceTone.danger,
            radius: AppRadii.md,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(
              l10n.error,
              style: AppTypography.bodyMd.copyWith(color: colors.onErrorContainer),
            ),
          ),
          data: (p) => DemoSitePreview(profile: p, content: content),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.counterlineColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.titleMd.copyWith(color: colors.onSurface)),
          const SizedBox(height: AppSpacing.sm),
          ...children,
        ],
      ),
    );
  }
}
