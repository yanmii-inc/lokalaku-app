// Insights (light) + digest (TASK-MOB-009, PRD §6.10). Weekly numbers,
// one sentence summary, and the AI placeholder card — no upsell UI.
//
// TASK-MOB-049: Counterline tonal cards, Fraunces stat values and custom
// icons; copy and provider contracts stay unchanged.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/insights_repository.dart';
import '../../design_system/design_system.dart';
import '../../l10n/app_localizations.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key, required this.businessId});

  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final insights = ref.watch(weeklyInsightsProvider(businessId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.insightsTitle)),
      body: insights.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: AppEmptyState(
              key: const Key('insights-error'),
              counterlineIcon: CounterlineIcons.insights,
              title: l10n.insightsLoadFailed,
              action: AppSecondaryButton(
                key: const Key('insights-retry'),
                label: l10n.retry,
                onPressed: () => ref.invalidate(weeklyInsightsProvider(businessId)),
              ),
            ),
          ),
        ),
        data: (w) => ListView(
          key: const Key('insights-list'),
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _DigestCard(insights: w),
            const SizedBox(height: AppSpacing.md),
            _NumbersGrid(insights: w),
            const SizedBox(height: AppSpacing.md),
            _AiPlaceholderCard(l10n: l10n),
            const SizedBox(height: AppSpacing.section),
          ],
        ),
      ),
    );
  }
}

/// Sentence-level summary (AC2): one friendly line, localized.
class _DigestCard extends StatelessWidget {
  const _DigestCard({required this.insights});

  final WeeklyInsights insights;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final sentence = switch (digestKey(insights)) {
      'digest_unanswered' => l10n.digestUnanswered(insights.unanswered),
      'digest_messages' => l10n.digestMessages(insights.visitorMessages),
      'digest_visitors' => l10n.digestVisitors(insights.pageViews),
      _ => l10n.digestQuiet,
    };
    return AppSurface(
      key: const Key('insights-digest'),
      radius: AppRadii.xxl,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: colors.primaryContainer, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: CounterlineIcon(
              CounterlineIcons.insights,
              size: 20,
              color: colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(sentence, style: AppTypography.titleMd.copyWith(color: colors.onSurface)),
          ),
        ],
      ),
    );
  }
}

class _NumbersGrid extends StatelessWidget {
  const _NumbersGrid({required this.insights});

  final WeeklyInsights insights;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final reply = insights.avgFirstReplySeconds;
    final replyText = reply <= 0
        ? '—'
        : reply < 60
        ? l10n.insightsSeconds(reply)
        : l10n.insightsMinutes((reply / 60).round());
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: AppSurface(
                tone: AppSurfaceTone.quiet,
                radius: AppRadii.md,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: _Stat(label: l10n.insightsVisitors, value: insights.pageViews),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: AppSurface(
                tone: AppSurfaceTone.quiet,
                radius: AppRadii.md,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: _Stat(label: l10n.insightsChats, value: insights.chatsOpened),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: AppSurface(
                tone: AppSurfaceTone.quiet,
                radius: AppRadii.md,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: _Stat(label: l10n.insightsFirstReply, valueText: replyText),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: AppSurface(
                tone: AppSurfaceTone.quiet,
                radius: AppRadii.md,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: _Stat(label: l10n.insightsUnanswered, value: insights.unanswered),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, this.value, this.valueText});

  final String label;
  final int? value;
  final String? valueText;

  @override
  Widget build(BuildContext context) {
    final colors = context.counterlineColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          valueText ?? '$value',
          style: AppTypography.headlineLg.copyWith(color: colors.onSurface),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(label, style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant)),
      ],
    );
  }
}

/// §6.10: no AI upsell in the MVP — a quiet placeholder card only (AC3).
class _AiPlaceholderCard extends StatelessWidget {
  const _AiPlaceholderCard({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    return AppSurface(
      key: const Key('insights-ai-placeholder'),
      radius: AppRadii.xxl,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CounterlineIcon(CounterlineIcons.sparkle, size: 22, color: scheme.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.insightsAiTitle,
                  style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.insightsAiComingSoon,
                  style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
