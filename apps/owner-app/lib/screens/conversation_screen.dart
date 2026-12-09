// Owner-side thread (TASK-MOB-007 AC2–AC4): messages with timestamps and
// sent/delivered markers, auto-replies rendered distinct (sender='system'),
// quick-reply templates, resolve / block / report actions. Team sends go
// through PostgREST (§5); receipts follow §6 — delivered on receive, read
// on view. Staff personal names never reach VISITORS: labeling is
// server-side (§6.6) — inside the team inbox sender names DO render
// (TASK-MOB-012 AC2).
//
// TASK-MOB-012 AC1: opening a thread tracks presence {member_id,
// conversation_id} (soft claim); other viewers surface as the advisory
// "Sedang dibalas oleh {nama}" hint, which never blocks sending. AC4: the
// app bar shows who the server recorded as handler.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../auth/auth_providers.dart';
import '../data/chat_models.dart';
import '../data/chat_repository.dart';
import '../data/team_repository.dart';
import '../l10n/app_localizations.dart';

class ConversationScreen extends ConsumerStatefulWidget {
  const ConversationScreen({
    super.key,
    required this.businessId,
    required this.conversation,
  });

  final String businessId;
  final Conversation conversation;

  @override
  ConsumerState<ConversationScreen> createState() =>
      _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen> {
  final _composer = TextEditingController();
  bool _sending = false;
  bool _closed = false;
  // Captured in initState: dispose() runs after the consumer element is
  // dead, where ref.read is no longer allowed — the untrack needs a
  // repository handle that survives that.
  ChatRepository? _chatRepo;

  ThreadKey get _key => (
        businessId: widget.businessId,
        conversationId: widget.conversation.id,
      );

  @override
  void initState() {
    super.initState();
    _chatRepo = ref.read(chatRepositoryProvider);
    _closed = !widget.conversation.isOpen;
    // Opening the thread is the read event (§6) — and the soft claim (AC1).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _receipts();
      _trackView();
    });
  }

  @override
  void dispose() {
    // Leave the presence so the claim hint clears for teammates.
    // Fire-and-forget — there is nothing useful to do with a failure here.
    _chatRepo?.untrackConversationView(widget.businessId);
    _composer.dispose();
    super.dispose();
  }

  /// AC1 soft claim: announce this member in this conversation on the
  /// presence channel. Advisory only — sends are never gated on it.
  void _trackView() {
    final userId = ref.read(authUidProvider);
    if (userId.isEmpty) return;
    ref.read(chatRepositoryProvider).trackConversationView(
          businessId: widget.businessId,
          conversationId: widget.conversation.id,
          userId: userId,
        );
  }

  /// Delivered + read receipts, then refresh so flags/labels match.
  Future<void> _receipts() async {
    if (_closed) return;
    final repo = ref.read(chatRepositoryProvider);
    try {
      await repo.markDelivered(widget.conversation.id);
      await repo.markRead(widget.conversation.id);
    } catch (_) {
      // Receipts are best-effort; the refetch below stays authoritative.
    }
    _refresh();
  }

  void _refresh() {
    ref.invalidate(threadProvider(_key));
    ref.invalidate(conversationsProvider(widget.businessId));
  }

  void _onEvent(ChatEvent event) {
    if (event is MessageEvent) {
      if (event.conversationId != widget.conversation.id) return;
      // A visitor message arrived while the thread is open: mark receipts,
      // which also clears the unread flag. Team/system messages only need
      // the refetch (own sends come back through it).
      if (event.sender == 'visitor' && !_closed) {
        _receipts();
      } else {
        ref.invalidate(threadProvider(_key));
      }
    } else if (event is ConversationEvent) {
      if (event.conversationId != widget.conversation.id) return;
      _refresh();
    }
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context)!;
    final body = _composer.text.trim();
    if (body.isEmpty || _sending || _closed) return;
    final messenger = ScaffoldMessenger.of(context);
    final user = ref.read(authUidProvider);
    setState(() => _sending = true);
    try {
      await ref.read(chatRepositoryProvider).sendTeamMessage(
            conversationId: widget.conversation.id,
            businessId: widget.businessId,
            senderUserId: user,
            body: body,
          );
      _composer.clear();
      setState(() => _sending = false);
      _refresh();
    } catch (e) {
      setState(() => _sending = false);
      // Surface send failures immediately (offline sends are disabled by
      // the error path; no outbox in M001).
      messenger.showSnackBar(SnackBar(content: Text(l10n.sendFailed)));
    }
  }

  Future<void> _resolve() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(chatRepositoryProvider)
          .resolveConversation(widget.conversation.id);
      if (!mounted) return;
      setState(() => _closed = true);
      _refresh();
      messenger.showSnackBar(SnackBar(content: Text(l10n.resolvedDone)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _block() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(chatRepositoryProvider)
          .blockVisitor(widget.conversation.visitorId);
      messenger.showSnackBar(SnackBar(content: Text(l10n.blockedDone)));
      _refresh();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _report() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final noteController = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.reportSpam),
        content: TextField(
          key: const Key('report-note'),
          controller: noteController,
          decoration: InputDecoration(hintText: l10n.reportNoteHint),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.stay),
          ),
          TextButton(
            key: const Key('report-submit'),
            onPressed: () => Navigator.pop(ctx, noteController.text),
            child: Text(l10n.reportSpam),
          ),
        ],
      ),
    );
    if (note == null) return;
    try {
      await ref.read(chatRepositoryProvider).reportSpam(
            businessId: widget.businessId,
            note: note.trim(),
          );
      messenger.showSnackBar(SnackBar(content: Text(l10n.reportedDone)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  void _useQuickReply(QuickReply qr) {
    _composer.text = qr.body;
    _composer.selection = TextSelection.collapsed(offset: qr.body.length);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final messages = ref.watch(threadProvider(_key));
    final quickReplies = ref.watch(quickRepliesProvider(widget.businessId));
    final me = ref.watch(authUidProvider);
    final memberNames = ref
        .watch(memberNamesProvider(widget.businessId))
        .valueOrNull ??
        const <String, String>{};
    // AC1: who is viewing which conversation right now.
    final viewers = ref
        .watch(conversationViewersProvider(widget.businessId))
        .valueOrNull ??
        const <String, Set<String>>{};
    // AC4: the live handled state (a teammate resolving elsewhere flips it
    // here through the conversations refetch).
    final live = ref.watch(conversationsProvider(widget.businessId)).valueOrNull;
    String? handledName;
    for (final c in live ?? const <Conversation>[]) {
      if (c.id != widget.conversation.id) continue;
      final hid = c.handledByUserId;
      if (hid != null && hid.isNotEmpty) {
        final n = memberNames[hid];
        handledName = l10n.handledBy(
          (n == null || n.isEmpty) ? l10n.memberNoName : n,
        );
      }
      break;
    }
    // Everyone else in THIS thread, minus me. Advisory: an empty set simply
    // hides the hint — the composer is never touched by this.
    final otherViewers = (viewers[widget.conversation.id] ?? const <String>{})
        .where((id) => id != me && id.isNotEmpty)
        .toList();
    final claimHint = otherViewers.isEmpty
        ? null
        : l10n.claimHint(
            otherViewers
                .map((id) => _displayName(memberNames, id, l10n))
                .join(', '),
          );

    ref.listen<AsyncValue<ChatEvent>>(
      chatChangesProvider(widget.businessId),
      (_, next) => next.whenData(_onEvent),
    );

    final title = (widget.conversation.visitorName ?? '').isEmpty
        ? l10n.visitorFallback
        : widget.conversation.visitorName!;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (widget.conversation.visitorContact != null &&
                widget.conversation.visitorContact!.isNotEmpty)
              Text(
                widget.conversation.visitorContact!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            if (handledName != null)
              Text(
                handledName,
                key: const Key('handled-line'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
              ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            key: const Key('thread-actions'),
            onSelected: (action) {
              if (action == 'resolve') _resolve();
              if (action == 'block') _block();
              if (action == 'report') _report();
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                  key: const Key('action-resolve'),
                  value: 'resolve',
                  child: Text(l10n.markResolved)),
              PopupMenuItem(
                  key: const Key('action-block'),
                  value: 'block',
                  child: Text(l10n.blockVisitor)),
              PopupMenuItem(
                  key: const Key('action-report'),
                  value: 'report',
                  child: Text(l10n.reportSpam)),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (_closed)
            Material(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(l10n.closedNotice),
                ),
              ),
            ),
          Expanded(
            child: messages.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (items) => items.isEmpty
                  ? Center(child: Text(l10n.emptyThread))
                  // reverse: true anchors the view at the newest message.
                  : ListView.builder(
                      key: const Key('thread-list'),
                      reverse: true,
                      padding: const EdgeInsets.all(12),
                      itemCount: items.length,
                      itemBuilder: (context, i) => _bubble(
                        items[items.length - 1 - i],
                        localeName,
                        memberNames,
                        me,
                      ),
                    ),
            ),
          ),
          // AC1: advisory soft-claim hint. Sits above the composer so the
          // reader knows a teammate is on it; sending stays fully enabled.
          if (claimHint != null)
            Material(
              key: const Key('claim-hint'),
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  child: Row(
                    children: [
                      Icon(Icons.edit_note,
                          size: 16,
                          color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          claimHint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (quickReplies case AsyncValue(:final value?) when !_closed)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  for (final qr in value)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        key: Key('quick-reply-${qr.id}'),
                        label: Text(qr.label),
                        onPressed: () => _useQuickReply(qr),
                      ),
                    ),
                ],
              ),
            ),
          if (!_closed)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('composer'),
                        controller: _composer,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration:
                            InputDecoration(hintText: l10n.messageHint),
                      ),
                    ),
                    IconButton(
                      key: const Key('send'),
                      onPressed: _sending ? null : _send,
                      icon: _sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Map entry or the "No name" fallback for unknown/unamed members.
  String _displayName(
    Map<String, String> memberNames,
    String userId,
    AppLocalizations l10n,
  ) {
    final n = memberNames[userId];
    return (n == null || n.isEmpty) ? l10n.memberNoName : n;
  }

  Widget _bubble(
    ChatMessage m,
    String localeName,
    Map<String, String> memberNames,
    String me,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final fromVisitor = m.sender == 'visitor';
    final isSystem = m.sender == 'system';
    final time = m.createdAt == null
        ? null
        : DateFormat.Hm(localeName).format(m.createdAt!.toLocal());
    // AC2: team messages carry who on the team wrote them — except my own.
    final teamSenderLabel = (m.sender == 'team' &&
            m.senderUserId != null &&
            m.senderUserId != me)
        ? _displayName(memberNames, m.senderUserId!, l10n)
        : null;

    Widget status = const SizedBox.shrink();
    if (m.sender == 'team') {
      // §8.5 M001: the widget only acks; visitor read receipts are out of
      // scope, so team messages show sent -> delivered (set by this app).
      final delivered = m.deliveredAt != null;
      status = Icon(
        delivered ? Icons.done_all : Icons.done,
        size: 14,
        color: delivered
            ? theme.colorScheme.secondary
            : theme.colorScheme.outline,
      );
    }

    if (isSystem) {
      // Auto-replies are visually distinct: centered, italic, outlined —
      // the owner must see at a glance that no human typed this (AC2).
      return Align(
        alignment: Alignment.center,
        child: Container(
          key: Key('msg-${m.id}'),
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: theme.colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(l10n.autoReplyMark,
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: theme.colorScheme.outline)),
              Text(m.body,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(fontStyle: FontStyle.italic)),
              if (time != null)
                Text(time,
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: theme.colorScheme.outline)),
            ],
          ),
        ),
      );
    }

    return Align(
      alignment: fromVisitor ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        key: Key('msg-${m.id}'),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        decoration: BoxDecoration(
          color: fromVisitor
              ? theme.colorScheme.surfaceContainerHighest
              : theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (teamSenderLabel != null)
              Text(
                teamSenderLabel,
                key: Key('msg-sender-${m.id}'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: theme.colorScheme.primary),
              ),
            Text(m.body),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (time != null)
                  Text(time,
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: theme.colorScheme.outline)),
                if (m.sender == 'team') ...[
                  const SizedBox(width: 4),
                  status,
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
