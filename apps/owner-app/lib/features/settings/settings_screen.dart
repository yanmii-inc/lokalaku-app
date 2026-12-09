// Settings v1 (TASK-MOB-009, PRD §6.11): auto-reply text + expected reply
// time, quick replies, blocked visitors, business deletion (owner only).
// Team settings + on-duty schedule are M002 — entry slots intentionally
// absent. Account deletion stays under the home menu stub (auth flow).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/chat_models.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_localizations.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, required this.businessId});

  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _AutoReplySection(businessId: businessId),
          const SizedBox(height: 12),
          _QuickRepliesSection(businessId: businessId),
          const SizedBox(height: 12),
          _BlockedSection(businessId: businessId),
          const SizedBox(height: 12),
          _DangerSection(businessId: businessId),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _AutoReplySection extends ConsumerStatefulWidget {
  const _AutoReplySection({required this.businessId});

  final String businessId;

  @override
  ConsumerState<_AutoReplySection> createState() => _AutoReplySectionState();
}

class _AutoReplySectionState extends ConsumerState<_AutoReplySection> {
  final _text = TextEditingController();
  final _minutes = TextEditingController();
  bool _loaded = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await ref
        .read(settingsRepositoryProvider)
        .loadAutoReply(widget.businessId);
    if (!mounted) return;
    setState(() {
      _text.text = s.autoreplyText;
      _minutes.text = '${s.expectedReplyMinutes}';
      _loaded = true;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(settingsRepositoryProvider).saveAutoReply(
            widget.businessId,
            AutoReplySettings(
              autoreplyText: _text.text.trim(),
              expectedReplyMinutes:
                  int.tryParse(_minutes.text.trim()) ?? 60,
            ),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.saved)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (!_loaded) return const Center(child: CircularProgressIndicator());
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.settingsAutoReplyTitle,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('settings-autoreply-text'),
              controller: _text,
              maxLines: 3,
              decoration:
                  InputDecoration(hintText: l10n.autoreply),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('settings-expected-minutes'),
              controller: _minutes,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.expectedReply),
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('settings-autoreply-save'),
              onPressed: _saving ? null : _save,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickRepliesSection extends ConsumerStatefulWidget {
  const _QuickRepliesSection({required this.businessId});

  final String businessId;

  @override
  ConsumerState<_QuickRepliesSection> createState() =>
      _QuickRepliesSectionState();
}

class _QuickRepliesSectionState extends ConsumerState<_QuickRepliesSection> {
  List<QuickReply>? _replies;

  Future<void> _reload() async {
    final replies = await ref
        .read(settingsRepositoryProvider)
        .quickReplies(widget.businessId);
    if (mounted) setState(() => _replies = replies);
  }

  Future<void> _add() async {
    final l10n = AppLocalizations.of(context)!;
    final label = TextEditingController();
    final body = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.settingsQuickReplyAdd),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: label,
                decoration: InputDecoration(hintText: l10n.quickReplyLabel)),
            const SizedBox(height: 8),
            TextField(
                controller: body,
                maxLines: 3,
                decoration: InputDecoration(hintText: l10n.quickReplyBody)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.genCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    if (ok != true || label.text.trim().isEmpty) return;
    await ref.read(settingsRepositoryProvider).addQuickReply(
          widget.businessId,
          QuickReply(
            id: 'new',
            label: label.text.trim(),
            body: body.text.trim(),
            sort: 0,
          ),
        );
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final replies = _replies;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(l10n.settingsQuickRepliesTitle,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                IconButton(
                  key: const Key('settings-quick-reply-add'),
                  onPressed: _add,
                  icon: const Icon(Icons.add),
                  tooltip: l10n.settingsQuickReplyAdd,
                ),
              ],
            ),
            if (replies == null)
              const Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(),
              )
            else if (replies.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(l10n.settingsQuickRepliesEmpty),
              )
            else
              ...replies.map(
                (r) => ListTile(
                  key: Key('qr-${r.id}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(r.label),
                  subtitle: Text(r.body, maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      await ref
                          .read(settingsRepositoryProvider)
                          .deleteQuickReply(r.id);
                      await _reload();
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BlockedSection extends ConsumerStatefulWidget {
  const _BlockedSection({required this.businessId});

  final String businessId;

  @override
  ConsumerState<_BlockedSection> createState() => _BlockedSectionState();
}

class _BlockedSectionState extends ConsumerState<_BlockedSection> {
  List<BlockedVisitor>? _blocked;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final blocked = await ref
        .read(settingsRepositoryProvider)
        .blockedVisitors(widget.businessId);
    if (mounted) setState(() => _blocked = blocked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final blocked = _blocked;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.settingsBlockedTitle,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            if (blocked == null)
              const Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(),
              )
            else if (blocked.isEmpty)
              Text(l10n.settingsBlockedEmpty)
            else
              ...blocked.map(
                (v) => ListTile(
                  key: Key('blocked-${v.id}'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.block),
                  title: Text(
                    v.displayName.isEmpty
                        ? l10n.visitorFallback
                        : v.displayName,
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      await ref
                          .read(settingsRepositoryProvider)
                          .setVisitorBlocked(v.id, false);
                      await _reload();
                    },
                    child: Text(l10n.settingsUnblock),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// §11 deletion: double confirmation, spells out what is erased. The
/// last-owner rule (§6.11 decision note in the task file) is moot for
/// business deletion — the deleting owner IS the last owner — but the
/// dialog says the action is permanent.
class _DangerSection extends ConsumerWidget {
  const _DangerSection({required this.businessId});

  final String businessId;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final first = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.settingsDeleteTitle),
        content: Text(l10n.settingsDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.stay),
          ),
          FilledButton(
            key: const Key('settings-delete-confirm-1'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.discard),
          ),
        ],
      ),
    );
    if (first != true || !context.mounted) return;
    final second = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.settingsDeleteConfirmTitle),
        content: Text(l10n.settingsDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.stay),
          ),
          FilledButton(
            key: const Key('settings-delete-confirm-2'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.discard),
          ),
        ],
      ),
    );
    if (second != true || !context.mounted) return;
    await ref.read(settingsRepositoryProvider).deleteBusiness(businessId);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.settingsDeleteDone)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      margin: EdgeInsets.zero,
      color: Theme.of(context).colorScheme.errorContainer,
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Icon(Icons.delete_forever,
            color: Theme.of(context).colorScheme.onErrorContainer),
        title: Text(l10n.settingsDeleteTitle,
            style: TextStyle(
                color: Theme.of(context).colorScheme.onErrorContainer)),
        subtitle: Text(l10n.settingsDeleteSubtitle,
            style: TextStyle(
                color: Theme.of(context).colorScheme.onErrorContainer)),
        onTap: () => _confirmDelete(context, ref),
      ),
    );
  }
}
