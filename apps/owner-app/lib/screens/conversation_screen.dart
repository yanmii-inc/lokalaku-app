// Owner-side thread (TASK-MOB-007 AC2–AC4, TASK-MOB-046): Counterline active
// chat with a sticky frosted visitor header, ivory/pine message bubbles and
// Source Code Pro timestamps, quick answers, Send Location, an honest
// attachment sheet, a retryable send failure, and a desktop three-pane layout
// (queue + chat + visitor context).
//
// TASK-MOB-012 AC1 soft claim: opening a thread tracks presence; teammates
// viewing the same thread surface as an advisory hint that never blocks the
// composer. AC4 keeps the live handled-by line in the header. Team/repository
// contracts, fixtures, and existing widget keys stay untouched.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../auth/auth_providers.dart';
import '../data/callback_repository.dart';
import '../data/chat_models.dart';
import '../data/chat_repository.dart';
import '../data/team_repository.dart';
import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';
import 'callback_detail_screen.dart';
import 'chat_attachment_view.dart';
import 'counterline_queue.dart';

class ConversationScreen extends ConsumerStatefulWidget {
  const ConversationScreen({super.key, required this.businessId, this.conversation});

  final String businessId;

  /// The active conversation. Null renders the honest "no active chat" state
  /// (and, on desktop, keeps the queue pane actionable).
  final Conversation? conversation;

  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen> {
  static const double _desktopBreakpoint = 1000;

  final _composer = TextEditingController();
  bool _sending = false;
  bool _closed = false;
  String? _sendError;
  String? _failedBody;
  bool _failedFromComposer = true;

  // Captured in initState: dispose() runs after the consumer element is
  // dead, where ref.read is no longer allowed — the untrack needs a
  // repository handle that survives that.
  ChatRepository? _chatRepo;

  ThreadKey? get _threadKey {
    final c = widget.conversation;
    if (c == null) return null;
    return (businessId: widget.businessId, conversationId: c.id);
  }

  @override
  void initState() {
    super.initState();
    _chatRepo = ref.read(chatRepositoryProvider);
    final conversation = widget.conversation;
    if (conversation != null) {
      _closed = !conversation.isOpen;
      // Opening the thread is the read event (§6) — and the soft claim (AC1).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _receipts();
        _trackView();
      });
    }
  }

  @override
  void didUpdateWidget(covariant ConversationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.conversation?.id != widget.conversation?.id) {
      _closed = widget.conversation != null && !widget.conversation!.isOpen;
      _sendError = null;
      _failedBody = null;
    }
  }

  @override
  void dispose() {
    // Leave the presence so the claim hint clears for teammates.
    // Fire-and-forget — there is nothing useful to do with a failure here.
    if (widget.conversation != null) {
      _chatRepo?.untrackConversationView(widget.businessId);
    }
    _composer.dispose();
    super.dispose();
  }

  /// AC1 soft claim: announce this member in this conversation on the
  /// presence channel. Advisory only — sends are never gated on it.
  void _trackView() {
    final conversation = widget.conversation;
    if (conversation == null) return;
    final userId = ref.read(authUidProvider);
    if (userId.isEmpty) return;
    ref
        .read(chatRepositoryProvider)
        .trackConversationView(
          businessId: widget.businessId,
          conversationId: conversation.id,
          userId: userId,
        );
  }

  /// Delivered + read receipts, then refresh so flags/labels match.
  Future<void> _receipts() async {
    final conversation = widget.conversation;
    if (conversation == null || _closed) return;
    final repo = ref.read(chatRepositoryProvider);
    try {
      await repo.markDelivered(conversation.id);
      await repo.markRead(conversation.id);
    } catch (_) {
      // Receipts are best-effort; the refetch below stays authoritative.
    }
    if (mounted) _refresh();
  }

  void _refresh() {
    final key = _threadKey;
    if (key != null) ref.invalidate(threadProvider(key));
    ref.invalidate(conversationsProvider(widget.businessId));
  }

  void _onEvent(ChatEvent event) {
    final conversation = widget.conversation;
    if (conversation == null) return;
    if (event is MessageEvent) {
      if (event.conversationId != conversation.id) return;
      // A visitor message arrived while the thread is open: mark receipts,
      // which also clears the unread flag. Team/system messages only need
      // the refetch (own sends come back through it).
      if (event.sender == 'visitor' && !_closed) {
        _receipts();
      } else {
        final key = _threadKey;
        if (key != null) ref.invalidate(threadProvider(key));
      }
    } else if (event is ConversationEvent) {
      if (event.conversationId != conversation.id) return;
      _refresh();
    }
  }

  Future<void> _send() => _sendBody(_composer.text.trim(), fromComposer: true);

  Future<void> _retrySend() {
    final body = _failedBody ?? _composer.text.trim();
    return _sendBody(body, fromComposer: _failedFromComposer && body == _composer.text.trim());
  }

  Future<void> _sendLocation() =>
      _sendBody(AppLocalizations.of(context)!.sendLocationFallback, fromComposer: false);

  Future<void> _sendBody(String body, {required bool fromComposer}) async {
    final conversation = widget.conversation;
    final l10n = AppLocalizations.of(context)!;
    if (conversation == null || body.isEmpty || _sending || _closed) return;
    final user = ref.read(authUidProvider);
    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
      await ref
          .read(chatRepositoryProvider)
          .sendTeamMessage(
            conversationId: conversation.id,
            businessId: widget.businessId,
            senderUserId: user,
            body: body,
          );
      if (!mounted) return;
      if (fromComposer) _composer.clear();
      setState(() {
        _sending = false;
        _sendError = null;
        _failedBody = null;
      });
      _refresh();
    } catch (_) {
      if (!mounted) return;
      // Offline/failure keeps the draft and offers an explicit retry instead
      // of dropping the message.
      setState(() {
        _sending = false;
        _sendError = l10n.sendFailed;
        _failedBody = body;
        _failedFromComposer = fromComposer;
      });
    }
  }

  Future<void> _resolve() async {
    final conversation = widget.conversation;
    if (conversation == null) return;
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(chatRepositoryProvider).resolveConversation(conversation.id);
      if (!mounted) return;
      setState(() => _closed = true);
      _refresh();
      messenger.showSnackBar(SnackBar(content: Text(l10n.resolvedDone)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _block() async {
    final conversation = widget.conversation;
    if (conversation == null) return;
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(chatRepositoryProvider).blockVisitor(conversation.visitorId);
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
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.stay)),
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
      await ref
          .read(chatRepositoryProvider)
          .reportSpam(businessId: widget.businessId, note: note.trim());
      messenger.showSnackBar(SnackBar(content: Text(l10n.reportedDone)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  void _useQuickReply(QuickReply qr) {
    _composer.text = qr.body;
    _composer.selection = TextSelection.collapsed(offset: qr.body.length);
  }

  void _openConversation(Conversation next) {
    if (next.id == widget.conversation?.id) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ConversationScreen(businessId: widget.businessId, conversation: next),
      ),
    );
  }

  void _openCallback(Callback callback) {
    pushAppDetail<void>(
      context,
      (_) => CallbackDetailScreen(
        businessId: widget.businessId,
        callbackId: callback.id,
        fallback: callback,
      ),
      width: 520,
    );
  }

  Future<void> _showComposerSheet({required bool quickOnly}) async {
    final l10n = AppLocalizations.of(context)!;
    final replies =
        ref.read(quickRepliesProvider(widget.businessId)).valueOrNull ?? const <QuickReply>[];
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final colors = sheetContext.counterlineColors;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              key: const Key('composer-sheet'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  quickOnly ? l10n.quickAnswers : l10n.addAttachment,
                  style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  quickOnly ? l10n.shellActiveChatIdle : l10n.attachUnavailable,
                  style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                ),
                if (quickOnly &&
                    (ref.read(quickRepliesProvider(widget.businessId)).valueOrNull ??
                            const <QuickReply>[])
                        .isEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l10n.quickAnswersEmpty,
                    key: const Key('quick-answers-empty'),
                    style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
                if (replies.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  if (!quickOnly)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text(
                        l10n.quickAnswers,
                        style: AppTypography.labelMd.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final qr in replies)
                        ActionChip(
                          key: Key('sheet-quick-reply-${qr.id}'),
                          label: Text(qr.label),
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            _useQuickReply(qr);
                          },
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final threadKey = _threadKey;
    final messages = threadKey == null ? null : ref.watch(threadProvider(threadKey));
    final quickReplies = ref.watch(quickRepliesProvider(widget.businessId));
    final me = ref.watch(authUidProvider);
    final memberNames =
        ref.watch(memberNamesProvider(widget.businessId)).valueOrNull ?? const <String, String>{};
    // AC1: who is viewing which conversation right now.
    final viewers =
        ref.watch(conversationViewersProvider(widget.businessId)).valueOrNull ??
        const <String, Set<String>>{};
    // Live conversations power the desktop queue pane and the handled state.
    final conversationsAsync = ref.watch(conversationsProvider(widget.businessId));
    final liveConversations = conversationsAsync.valueOrNull ?? const <Conversation>[];
    final callbacks =
        ref.watch(callbacksProvider(widget.businessId)).valueOrNull ?? const <Callback>[];
    final typingVisitors =
        ref.watch(typingVisitorsProvider(widget.businessId)).valueOrNull ?? const <String>{};
    // The live handled state (a teammate resolving elsewhere flips it here
    // through the conversations refetch).
    var active = widget.conversation;
    if (active != null) {
      for (final c in liveConversations) {
        if (c.id == active!.id) {
          active = c;
          break;
        }
      }
    }
    String? handledName;
    if (active != null) {
      final hid = active.handledByUserId;
      if (hid != null && hid.isNotEmpty) {
        final n = memberNames[hid];
        handledName = l10n.handledBy((n == null || n.isEmpty) ? l10n.memberNoName : n);
      }
    }
    // Everyone else in THIS thread, minus me. Advisory: an empty set simply
    // hides the hint — the composer is never touched by this.
    final otherViewers = active == null
        ? const <String>[]
        : (viewers[active.id] ?? const <String>{})
              .where((id) => id != me && id.isNotEmpty)
              .toList();
    final claimHint = otherViewers.isEmpty
        ? null
        : l10n.claimHint(otherViewers.map((id) => _displayName(memberNames, id, l10n)).join(', '));

    ref.listen<AsyncValue<ChatEvent>>(
      chatChangesProvider(widget.businessId),
      (_, next) => next.whenData(_onEvent),
    );

    final colors = context.counterlineColors;
    final header = _header(context, l10n, active, handledName);

    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= _desktopBreakpoint;
        final chatBody = _chatBody(
          context,
          l10n,
          localeName,
          active,
          messages,
          quickReplies,
          memberNames,
          me,
          claimHint,
        );

        if (!desktop) {
          return Scaffold(
            key: const Key('conversation-screen'),
            backgroundColor: colors.background,
            body: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  header,
                  Expanded(child: chatBody),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          key: const Key('conversation-screen'),
          backgroundColor: colors.background,
          body: SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 276,
                  child: _queuePane(
                    context,
                    l10n,
                    localeName,
                    active,
                    conversationsAsync,
                    callbacks,
                    typingVisitors,
                    memberNames,
                  ),
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: colors.outlineVariant.withValues(alpha: 0.65),
                ),
                Expanded(
                  child: Column(
                    key: const Key('conversation-center-pane'),
                    children: [
                      header,
                      Expanded(child: chatBody),
                    ],
                  ),
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: colors.outlineVariant.withValues(alpha: 0.65),
                ),
                SizedBox(
                  width: 288,
                  child: active == null
                      ? Container(
                          key: const Key('visitor-context-empty'),
                          color: colors.surfaceContainerLowest,
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: AppEmptyState(
                            title: l10n.visitorContextTitle,
                            message: l10n.noActiveChatMessage,
                            icon: Icons.person_outline,
                          ),
                        )
                      : VisitorContextPanel(
                          conversation: active,
                          verified: isConversationVerified(active),
                          isClosed: _closed,
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ===== Sticky frosted visitor header =====

  Widget _header(
    BuildContext context,
    AppLocalizations l10n,
    Conversation? conversation,
    String? handledName,
  ) {
    final colors = context.counterlineColors;
    final canPop = Navigator.of(context).canPop();
    final rawName = (conversation?.visitorName ?? '').trim();
    final title = conversation == null
        ? l10n.navActiveChat
        : rawName.isEmpty
        ? l10n.visitorFallback
        : rawName;
    final contact = (conversation?.visitorContact ?? '').trim();
    final verified = conversation != null && isConversationVerified(conversation);
    final statusLabel = conversation != null && conversation.isOpen && !_closed
        ? l10n.conversationStatusActive
        : l10n.conversationStatusResolved;

    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          key: const Key('conversation-header'),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest.withValues(alpha: 0.86),
            border: Border(bottom: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6))),
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
          child: Row(
            children: [
              if (canPop)
                BackButton(color: colors.onSurface)
              else
                const SizedBox(width: AppSpacing.sm),
              AppAvatar(
                name: title,
                icon: conversation == null ? CounterlineIcons.activeChat : null,
                verified: verified,
                size: 40,
                verifiedLabel: l10n.visitorVerified,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        if (conversation != null)
                          AppVerificationBadge(
                            key: const Key('header-verification-badge'),
                            verified: verified,
                            label: verified ? l10n.visitorVerified : l10n.visitorUnverified,
                            compact: true,
                          ),
                        if (conversation != null) const SizedBox(width: AppSpacing.sm),
                        if (contact.isNotEmpty)
                          Flexible(
                            child: Text(
                              contact,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ),
                        if (conversation != null) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: conversation.isOpen && !_closed
                                  ? colors.verified
                                  : colors.outline,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            statusLabel,
                            key: const Key('conversation-status-label'),
                            style: AppTypography.labelSm.copyWith(
                              color: conversation.isOpen && !_closed
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (handledName != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        handledName,
                        key: const Key('handled-line'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelSm.copyWith(color: colors.primary),
                      ),
                    ],
                  ],
                ),
              ),
              if (conversation != null)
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
                      child: Text(l10n.markResolved),
                    ),
                    PopupMenuItem(
                      key: const Key('action-block'),
                      value: 'block',
                      child: Text(l10n.blockVisitor),
                    ),
                    PopupMenuItem(
                      key: const Key('action-report'),
                      value: 'report',
                      child: Text(l10n.reportSpam),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ===== Center chat body =====

  Widget _chatBody(
    BuildContext context,
    AppLocalizations l10n,
    String localeName,
    Conversation? conversation,
    AsyncValue<List<ChatMessage>>? messages,
    AsyncValue<List<QuickReply>> quickReplies,
    Map<String, String> memberNames,
    String me,
    String? claimHint,
  ) {
    final colors = context.counterlineColors;
    return Column(
      children: [
        if (conversation != null && _closed)
          Material(
            color: colors.secondaryContainer,
            child: SizedBox(
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  l10n.closedNotice,
                  style: AppTypography.bodySm.copyWith(color: colors.onSecondaryContainer),
                ),
              ),
            ),
          ),
        Expanded(
          child: conversation == null
              ? Center(
                  child: AppEmptyState(
                    key: const Key('no-active-chat'),
                    title: l10n.noActiveChatTitle,
                    message: l10n.noActiveChatMessage,
                    icon: Icons.forum_outlined,
                    counterlineIcon: CounterlineIcons.activeChat,
                  ),
                )
              : messages!.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('$e')),
                  data: (items) => items.isEmpty
                      ? Center(
                          child: AppEmptyState(
                            key: const Key('thread-empty'),
                            title: l10n.emptyThread,
                            icon: Icons.chat_bubble_outline,
                          ),
                        )
                      // reverse: true anchors the view at the newest message.
                      : ListView.builder(
                          key: const Key('thread-list'),
                          reverse: true,
                          padding: const EdgeInsets.all(12),
                          itemCount: items.length,
                          itemBuilder: (context, i) =>
                              _bubble(items[items.length - 1 - i], localeName, memberNames, me),
                        ),
                ),
        ),
        // AC1: advisory soft-claim hint. Sits above the composer so the
        // reader knows a teammate is on it; sending stays fully enabled.
        if (claimHint != null)
          Material(
            key: const Key('claim-hint'),
            color: colors.surfaceVariant,
            child: SizedBox(
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 6),
                child: Row(
                  children: [
                    Icon(Icons.edit_note, size: 16, color: colors.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        claimHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelSm.copyWith(color: colors.onSurface),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (quickReplies case AsyncValue(:final value?) when !_closed && value.isNotEmpty)
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              children: [
                for (final qr in value)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      key: Key('quick-reply-${qr.id}'),
                      label: Text(qr.label),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: colors.surfaceContainerLowest,
                      side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.8)),
                      onPressed: () => _useQuickReply(qr),
                    ),
                  ),
              ],
            ),
          ),
        if (_sendError != null && !_closed && conversation != null)
          Container(
            key: const Key('send-error'),
            width: double.infinity,
            color: colors.errorContainer,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
            child: Row(
              children: [
                Icon(Icons.error_outline, size: 18, color: colors.onErrorContainer),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    _sendError!,
                    style: AppTypography.bodySm.copyWith(color: colors.onErrorContainer),
                  ),
                ),
                TextButton(
                  key: const Key('send-retry'),
                  onPressed: _sending ? null : _retrySend,
                  child: Text(l10n.retry),
                ),
              ],
            ),
          ),
        if (!_closed && conversation != null)
          ClipRect(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                key: const Key('composer-bar'),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLowest.withValues(alpha: 0.9),
                  border: Border(
                    top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6)),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            IconButton(
                              key: const Key('composer-attach'),
                              tooltip: l10n.addAttachment,
                              onPressed: _sending
                                  ? null
                                  : () => _showComposerSheet(quickOnly: false),
                              icon: Icon(Icons.attach_file, color: colors.onSurfaceVariant),
                            ),
                            Expanded(
                              child: TextField(
                                key: const Key('composer'),
                                controller: _composer,
                                minLines: 1,
                                maxLines: 4,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _send(),
                                decoration: InputDecoration(
                                  hintText: l10n.messageHint,
                                  filled: true,
                                  fillColor: colors.surfaceContainerLowest,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.md,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(AppRadii.xl),
                                    borderSide: BorderSide(color: colors.outlineVariant),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(AppRadii.xl),
                                    borderSide: BorderSide(color: colors.primary, width: 1.5),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            IconButton(
                              key: const Key('send'),
                              onPressed: _sending ? null : _send,
                              style: IconButton.styleFrom(
                                backgroundColor: colors.primary,
                                foregroundColor: colors.onPrimary,
                                disabledBackgroundColor: colors.primary.withValues(alpha: 0.55),
                              ),
                              icon: _sending
                                  ? SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: colors.onPrimary,
                                      ),
                                    )
                                  : const Icon(Icons.send),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            OutlinedButton.icon(
                              key: const Key('send-location'),
                              onPressed: _sending ? null : _sendLocation,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: colors.primary,
                                side: BorderSide(color: colors.primary.withValues(alpha: 0.35)),
                                minimumSize: const Size(48, 36),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.xs,
                                ),
                                shape: const StadiumBorder(),
                              ),
                              icon: const Icon(Icons.location_on_outlined, size: 18),
                              label: Text(l10n.sendLocation),
                            ),
                            TextButton.icon(
                              key: const Key('quick-answers-trigger'),
                              onPressed: _sending
                                  ? null
                                  : () => _showComposerSheet(quickOnly: true),
                              style: TextButton.styleFrom(
                                foregroundColor: colors.onSurfaceVariant,
                                minimumSize: const Size(48, 36),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.xs,
                                ),
                              ),
                              icon: const Icon(Icons.bolt_outlined, size: 18),
                              label: Text(l10n.quickAnswers),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ===== Desktop queue pane =====

  Widget _queuePane(
    BuildContext context,
    AppLocalizations l10n,
    String localeName,
    Conversation? active,
    AsyncValue<List<Conversation>> conversationsAsync,
    List<Callback> callbacks,
    Set<String> typingVisitors,
    Map<String, String> memberNames,
  ) {
    final colors = context.counterlineColors;
    final newCallbacks = callbacks.where((c) => c.isNew).toList();
    final bannerCallback = newCallbacks.isEmpty ? null : newCallbacks.first;
    final openConversations = (conversationsAsync.valueOrNull ?? const <Conversation>[])
        .where((c) => c.isOpen)
        .toList();
    final firstWaiting = openConversations.isEmpty ? null : openConversations.first;
    final canPickFirst = firstWaiting != null || bannerCallback != null;

    return Container(
      key: const Key('conversation-queue-pane'),
      color: colors.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                CounterlineIcon(CounterlineIcons.waitingLine, size: 18, color: colors.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.shellQueueTitle,
                    style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                  ),
                ),
              ],
            ),
          ),
          if (bannerCallback != null || canPickFirst)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
              child: QueuePriorityBanner(
                waitingCount: openConversations.length,
                callback: bannerCallback,
                callbackWaitLabel: bannerCallback == null
                    ? null
                    : waitingTimeLabel(l10n, bannerCallback.createdAt),
                onAcceptCall: bannerCallback == null ? null : () => _openCallback(bannerCallback),
                onPickFirst: !canPickFirst
                    ? null
                    : () {
                        if (firstWaiting != null) {
                          _openConversation(firstWaiting);
                        } else if (bannerCallback != null) {
                          _openCallback(bannerCallback);
                        }
                      },
              ),
            ),
          Expanded(
            child: conversationsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  l10n.error,
                  style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                ),
              ),
              data: (items) {
                final open = items.where((c) => c.isOpen).toList();
                if (open.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text(
                      l10n.shellWaitingEmpty,
                      key: const Key('queue-empty'),
                      style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    AppSpacing.lg,
                  ),
                  itemCount: open.length,
                  separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, i) {
                    final c = open[i];
                    String? handledLabel;
                    final hid = c.handledByUserId;
                    if (hid != null && hid.isNotEmpty) {
                      final n = memberNames[hid];
                      handledLabel = l10n.handledBy(
                        (n == null || n.isEmpty) ? l10n.memberNoName : n,
                      );
                    }
                    return WaitingConversationTile(
                      key: Key('queue-row-${c.id}'),
                      conversation: c,
                      verified: isConversationVerified(c),
                      waitLabel: waitingTimeLabel(l10n, c.lastMessageAt),
                      typing: typingVisitors.contains(c.visitorId),
                      handledLabel: handledLabel,
                      selected: c.id == active?.id,
                      compact: true,
                      onTap: () => _openConversation(c),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Map entry or the "No name" fallback for unknown/unamed members.
  String _displayName(Map<String, String> memberNames, String userId, AppLocalizations l10n) {
    final n = memberNames[userId];
    return (n == null || n.isEmpty) ? l10n.memberNoName : n;
  }

  Widget _bubble(ChatMessage m, String localeName, Map<String, String> memberNames, String me) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final fromVisitor = m.sender == 'visitor';
    final isSystem = m.sender == 'system';
    final time = m.createdAt == null
        ? null
        : DateFormat.Hm(localeName).format(m.createdAt!.toLocal());
    // AC2: team messages carry who on the team wrote them — except my own.
    final teamSenderLabel = (m.sender == 'team' && m.senderUserId != null && m.senderUserId != me)
        ? _displayName(memberNames, m.senderUserId!, l10n)
        : null;

    Widget status = const SizedBox.shrink();
    if (m.sender == 'team') {
      // §8.5 M001: the widget only acks; visitor read receipts are out of
      // scope, so team messages show sent -> delivered (set by this app).
      final delivered = m.deliveredAt != null;
      status = Icon(
        delivered ? Icons.done_all : Icons.done,
        key: Key('msg-status-${m.id}'),
        size: 14,
        color: delivered ? colors.verified : colors.onPrimary.withValues(alpha: 0.72),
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
            color: colors.surfaceContainerLowest.withValues(alpha: 0.7),
            border: Border.all(color: colors.outlineVariant),
            borderRadius: BorderRadius.circular(AppRadii.bubble),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                l10n.autoReplyMark,
                style: AppTypography.labelSm.copyWith(color: colors.outline),
              ),
              Text(
                m.body,
                textAlign: TextAlign.center,
                style: AppTypography.bodySm.copyWith(
                  color: colors.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
              if (time != null)
                Text(time, style: AppTypography.monoSm.copyWith(color: colors.outline)),
            ],
          ),
        ),
      );
    }

    final bubbleColor = fromVisitor ? colors.surfaceContainerLowest : colors.primary;
    final foreground = fromVisitor ? colors.onSurface : colors.onPrimary;
    final timestampColor = fromVisitor
        ? colors.onSurfaceVariant
        : colors.onPrimary.withValues(alpha: 0.72);

    return Align(
      alignment: fromVisitor ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        key: Key('msg-${m.id}'),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.circular(AppRadii.bubble),
          border: fromVisitor
              ? Border.all(color: colors.outlineVariant.withValues(alpha: 0.7))
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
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
                style: AppTypography.labelSm.copyWith(
                  color: colors.onPrimary.withValues(alpha: 0.82),
                ),
              ),
            if (m.attachments.isNotEmpty) ...[
              ChatAttachmentList(
                attachments: m.attachments,
                foreground: foreground,
                onDarkBubble: !fromVisitor,
              ),
              if (m.body.isNotEmpty) const SizedBox(height: 6),
            ],
            if (m.body.isNotEmpty || m.attachments.isEmpty)
              Text(m.body, style: AppTypography.bodyMd.copyWith(color: foreground)),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (time != null)
                  Text(time, style: AppTypography.monoSm.copyWith(color: timestampColor)),
                if (m.sender == 'team') ...[const SizedBox(width: 4), status],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
