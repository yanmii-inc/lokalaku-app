// AI generation + mandatory review (TASK-MOB-005, PRD §6.4/§7).
// Every generated field is editable before publish; regeneration on an
// owner-edited section asks first (AC3); the review checkbox gates the
// publish action (AC2). Grounding hint per §7 ("empty over guessed").
//
// TASK-MOB-049: Counterline tonal section cards, Fraunces headings, pine
// primary action and custom icons. Controller behavior and keys unchanged.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/site_content_models.dart';
import '../../design_system/design_system.dart';
import '../../l10n/app_localizations.dart';
import '../publish/publish_screen.dart';
import 'generation_controller.dart';

class GenerationScreen extends ConsumerWidget {
  const GenerationScreen({super.key, required this.businessId});

  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(generationProvider);
    final l10n = AppLocalizations.of(context)!;
    final controller = ref.read(generationProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.generateTitle)),
      body: state.errorCode != null
          ? _ErrorView(code: state.errorCode!, onRetry: () => controller.generate(businessId))
          : state.draft == null && !state.busy
          ? _EmptyView(onGenerate: () => controller.generate(businessId))
          : _ReviewForm(businessId: businessId),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.onGenerate});

  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: AppSurface(
            key: const Key('generation-empty'),
            radius: AppRadii.xxl,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(color: colors.primaryContainer, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: CounterlineIcon(
                    CounterlineIcons.sparkle,
                    size: 30,
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.generateIntro,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMd.copyWith(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppPrimaryButton(
                  key: const Key('generation-generate'),
                  label: l10n.generateButton,
                  icon: Icons.auto_awesome,
                  onPressed: onGenerate,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.code, required this.onRetry});

  final String code;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final message = switch (code) {
      'daily_cap_reached' => l10n.genErrorCap,
      'not_configured' => l10n.genErrorNotConfigured,
      'provider_error' => l10n.genErrorProvider,
      _ => l10n.genErrorNetwork,
    };
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: AppEmptyState(
          key: const Key('generation-error'),
          counterlineIcon: CounterlineIcons.sparkle,
          title: l10n.error,
          message: message,
          action: AppSecondaryButton(
            key: const Key('generation-retry'),
            label: l10n.retry,
            onPressed: onRetry,
          ),
        ),
      ),
    );
  }
}

class _ReviewForm extends ConsumerWidget {
  const _ReviewForm({required this.businessId});

  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(generationProvider);
    final l10n = AppLocalizations.of(context)!;
    final controller = ref.read(generationProvider.notifier);
    final colors = context.counterlineColors;

    return ListView(
      key: const Key('generation-review'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _SectionCard(
          businessId: businessId,
          section: 'headline',
          title: l10n.genSectionHeadline,
          child: _TextField(section: 'headline', value: state.draft!.headline, maxLines: 2),
        ),
        _SectionCard(
          businessId: businessId,
          section: 'about',
          title: l10n.genSectionAbout,
          child: _TextField(section: 'about', value: state.draft!.about, maxLines: 6),
        ),
        _SectionCard(
          businessId: businessId,
          section: 'services',
          title: l10n.genSectionServices,
          child: _ServicesEditor(draft: state.draft!),
        ),
        _SectionCard(
          businessId: businessId,
          section: 'seo',
          title: l10n.genSectionSeo,
          child: Column(
            children: [
              _TextField(section: 'seo_title', value: state.draft!.seoTitle, sectionKey: 'seo'),
              const SizedBox(height: AppSpacing.sm),
              _TextField(
                section: 'meta_description',
                value: state.draft!.metaDescription,
                maxLines: 3,
                sectionKey: 'seo',
              ),
            ],
          ),
        ),
        _SectionCard(
          businessId: businessId,
          section: 'quick_answers',
          title: l10n.genSectionQuickAnswers,
          child: _QuickAnswersEditor(draft: state.draft!),
        ),
        AppSurface(
          tone: AppSurfaceTone.quiet,
          radius: AppRadii.md,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: CheckboxListTile(
            key: const Key('generation-reviewed'),
            value: state.reviewed,
            onChanged: state.hasUnsavedEdits
                ? null // must save edits before review passes
                : (v) => controller.setReviewed(v ?? false),
            title: Text(
              l10n.genReviewedCheckbox,
              style: AppTypography.bodyMd.copyWith(color: colors.onSurface),
            ),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppPrimaryButton(
          key: const Key('generation-save'),
          label: l10n.genSaveAndPublish,
          onPressed: state.canPublish
              ? () async {
                  final jobId = await controller.confirmAndSave(businessId);
                  if (jobId != null && context.mounted) {
                    unawaited(
                      pushAppDetail<void>(
                        context,
                        (_) => PublishScreen(businessId: businessId),
                        width: 760,
                      ),
                    );
                  }
                }
              : null,
        ),
        const SizedBox(height: AppSpacing.section),
      ],
    );
  }
}

/// One generated section: header shows the regenerate (dice) button —
/// with confirm dialog when the owner edited this section (AC3).
class _SectionCard extends ConsumerWidget {
  const _SectionCard({
    required this.businessId,
    required this.section,
    required this.title,
    required this.child,
  });

  final String businessId;
  final String section;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(generationProvider);
    final l10n = AppLocalizations.of(context)!;
    final controller = ref.read(generationProvider.notifier);
    final regenerating = state.regenerating == section;
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppSurface(
        radius: AppRadii.xxl,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                  ),
                ),
                IconButton(
                  key: Key('gen-regenerate-$section'),
                  tooltip: l10n.genRegenerate,
                  onPressed: state.busy
                      ? null
                      : () async {
                          if (controller.needsConfirm(section)) {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (_) => AlertDialog(
                                title: Text(l10n.genRegenConfirmTitle),
                                content: Text(l10n.genRegenConfirmBody),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, false),
                                    child: Text(l10n.genCancel),
                                  ),
                                  FilledButton(
                                    onPressed: () => Navigator.pop(context, true),
                                    child: Text(l10n.genRegenConfirmYes),
                                  ),
                                ],
                              ),
                            );
                            if (ok != true) return;
                          }
                          await controller.regenerateSection(businessId, section, confirmed: true);
                        },
                  icon: regenerating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : CounterlineIcon(CounterlineIcons.sparkle, size: 20, color: scheme.primary),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            child,
          ],
        ),
      ),
    );
  }
}

class _TextField extends ConsumerWidget {
  const _TextField({
    required this.section,
    required this.value,
    this.maxLines = 1,
    this.sectionKey,
  });

  final String section;
  final String value;
  final int maxLines;

  /// Which stored section this field belongs to (seo has two fields).
  final String? sectionKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(generationProvider.notifier);
    return TextFormField(
      initialValue: value,
      maxLines: maxLines,
      onChanged: (v) => controller.editField(
        sectionKey ?? section,
        (d) => d.copyWith(
          headline: section == 'headline' ? v : null,
          about: section == 'about' ? v : null,
          seoTitle: section == 'seo_title' ? v : null,
          metaDescription: section == 'meta_description' ? v : null,
        ),
      ),
    );
  }
}

class _ServicesEditor extends ConsumerWidget {
  const _ServicesEditor({required this.draft});

  final SiteContent draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(generationProvider.notifier);
    return Column(
      children: [
        for (var i = 0; i < draft.services.length; i++) ...[
          TextFormField(
            key: ValueKey('svc-name-$i'),
            initialValue: draft.services[i].name,
            decoration: InputDecoration(hintText: AppLocalizations.of(context)!.genServiceName),
            onChanged: (v) => controller.editField('services', (d) {
              final list = [...d.services];
              list[i] = SiteServiceItem(name: v, description: list[i].description);
              return d.copyWith(services: list);
            }),
          ),
          TextFormField(
            key: ValueKey('svc-desc-$i'),
            initialValue: draft.services[i].description,
            decoration: InputDecoration(hintText: AppLocalizations.of(context)!.genServiceDesc),
            onChanged: (v) => controller.editField('services', (d) {
              final list = [...d.services];
              list[i] = SiteServiceItem(name: list[i].name, description: v);
              return d.copyWith(services: list);
            }),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _QuickAnswersEditor extends ConsumerWidget {
  const _QuickAnswersEditor({required this.draft});

  final SiteContent draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(generationProvider.notifier);
    return Column(
      children: [
        for (var i = 0; i < draft.quickAnswers.length; i++)
          TextFormField(
            key: ValueKey('qa-$i'),
            initialValue: draft.quickAnswers[i],
            onChanged: (v) => controller.editField('quick_answers', (d) {
              final list = [...d.quickAnswers];
              list[i] = v;
              return d.copyWith(quickAnswers: list);
            }),
          ),
      ],
    );
  }
}
