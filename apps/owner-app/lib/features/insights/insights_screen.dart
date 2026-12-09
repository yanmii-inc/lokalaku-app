// Insights (light) + digest (TASK-MOB-009, PRD §6.10). Weekly numbers,
// one sentence summary, and the AI placeholder card — no upsell UI.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/insights_repository.dart';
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.insightsLoadFailed),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () =>
                    ref.invalidate(weeklyInsightsProvider(businessId)),
                child: Text(l10n.retry),
              ),
            ],
          ),
        ),
        data: (w) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _DigestCard(insights: w),
            const SizedBox(height: 12),
            _NumbersGrid(insights: w),
            const SizedBox(height: 12),
            _AiPlaceholderCard(l10n: l10n),
            const SizedBox(height: 32),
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
    final sentence = switch (digestKey(insights)) {
      'digest_unanswered' => l10n.digestUnanswered(insights.unanswered),
      'digest_messages' => l10n.digestMessages(insights.visitorMessages),
      'digest_visitors' => l10n.digestVisitors(insights.pageViews),
      _ => l10n.digestQuiet,
    };
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(sentence, style: Theme.of(context).textTheme.titleMedium),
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
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                _Stat(label: l10n.insightsVisitors, value: insights.pageViews),
                _Stat(label: l10n.insightsChats, value: insights.chatsOpened),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _Stat(label: l10n.insightsFirstReply, valueText: replyText),
                _Stat(label: l10n.insightsUnanswered, value: insights.unanswered),
              ],
            ),
          ],
        ),
      ),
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
    return Expanded(
      child: Column(
        children: [
          Text(valueText ?? '$value',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(label,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/// §6.10: no AI upsell in the MVP — a quiet placeholder card only (AC3).
class _AiPlaceholderCard extends StatelessWidget {
  const _AiPlaceholderCard({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(Icons.auto_awesome_outlined),
        title: Text(l10n.insightsAiTitle),
        subtitle: Text(l10n.insightsAiComingSoon),
      ),
    );
  }
}
