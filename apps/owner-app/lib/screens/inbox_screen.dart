// Owner inbox / Counterline Waiting Line (TASK-MOB-007 AC1, TASK-MOB-042,
// TASK-MOB-047): conversations sorted by last activity, unread badge,
// unanswered marker, live typing dots, and callback requests as a distinct
// queue item type — all fed by the frozen repositories/providers. Callback
// triage keeps Call back / WhatsApp / Mark done and opens the callback detail
// flow; a terracotta priority banner surfaces incoming callbacks and offers
// verb-first Accept Call / Pick First actions without inventing endpoints.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import '../data/callback_repository.dart';
import '../data/chat_models.dart';
import '../data/chat_repository.dart';
import '../data/team_repository.dart';
import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';
import '../services/callback_launcher.dart';
import 'callback_detail_screen.dart';
import 'conversation_screen.dart';
import 'counterline_queue.dart';

enum InboxFilter { all, chat, callback }

class InboxScreen extends ConsumerStatefulWidget {
  const InboxScreen({super.key, required this.businessId, this.embedded = false});

  final String businessId;

  /// Rendered inside the demo role shell: no Scaffold/AppBar of its own.
  final bool embedded;

  @override
  ConsumerState<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends ConsumerState<InboxScreen> with WidgetsBindingObserver {
  String get businessId => widget.businessId;

  InboxFilter _filter = InboxFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// AC3: background -> foreground refocus re-reads both lists (pushes may
  /// have been delivered while backgrounded).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAll();
    }
  }

  Future<void> _refreshAll() async {
    ref.invalidate(callbacksProvider(businessId));
    ref.invalidate(conversationsProvider(businessId));
    await Future.wait<void>([
      ref.read(callbacksProvider(businessId).future).then<void>((_) {}, onError: (_) {}),
      ref.read(conversationsProvider(businessId).future).then<void>((_) {}, onError: (_) {}),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final typing = ref.watch(typingVisitorsProvider(businessId)).value ?? const <String>{};
    // AC4: "Ditangani oleh {nama}" on the tile while handled_by_user_id is
    // set; the refetch clears it when the server resets the column.
    final memberNames =
        ref.watch(memberNamesProvider(businessId)).valueOrNull ?? const <String, String>{};
    final conversationsAsync = ref.watch(conversationsProvider(businessId));
    final callbacksAsync = ref.watch(callbacksProvider(businessId));
    final conversations = conversationsAsync.valueOrNull ?? const <Conversation>[];
    final callbacks = callbacksAsync.valueOrNull ?? const <Callback>[];
    final openCount = conversations.where((c) => c.isOpen).length;
    final newCallbacks = callbacks.where((c) => c.isNew).toList();
    final waitingCount = switch (_filter) {
      InboxFilter.chat => openCount,
      InboxFilter.callback => newCallbacks.length,
      InboxFilter.all => openCount + newCallbacks.length,
    };
    final firstWaitingConversation = conversations
        .where((c) => c.isOpen)
        .cast<Conversation?>()
        .firstWhere((_) => true, orElse: () => null);
    final bannerCallback = _filter == InboxFilter.chat || newCallbacks.isEmpty
        ? null
        : newCallbacks.first;
    final canPickFirst = switch (_filter) {
      InboxFilter.chat => firstWaitingConversation != null,
      InboxFilter.callback => bannerCallback != null,
      InboxFilter.all => firstWaitingConversation != null || bannerCallback != null,
    };

    Widget bodyFor(BoxConstraints constraints) {
      final showQueueHeader = constraints.maxHeight >= 560;
      return Column(
        children: [
          if (showQueueHeader) _queueHeader(l10n, waitingCount, constraints),
          _filterBar(l10n),
          if (bannerCallback != null || canPickFirst)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: QueuePriorityBanner(
                waitingCount: _filter == InboxFilter.all ? openCount : waitingCount,
                callback: bannerCallback,
                callbackWaitLabel: bannerCallback == null
                    ? null
                    : waitingTimeLabel(l10n, bannerCallback.createdAt),
                onAcceptCall: bannerCallback == null ? null : () => _openCallback(bannerCallback),
                onPickFirst: !canPickFirst ? null : _pickFirst,
              ),
            ),
          Expanded(
            child: _content(
              l10n,
              localeName,
              typing,
              memberNames,
              conversationsAsync,
              callbacksAsync,
            ),
          ),
        ],
      );
    }

    if (widget.embedded) {
      return LayoutBuilder(builder: (context, constraints) => bodyFor(constraints));
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.inboxTitle)),
      body: LayoutBuilder(builder: (context, constraints) => bodyFor(constraints)),
    );
  }

  Widget _queueHeader(AppLocalizations l10n, int waitingCount, BoxConstraints constraints) {
    final colors = context.counterlineColors;
    final showHint = constraints.maxHeight >= 680;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, showHint ? 6 : 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.navWaitingLine,
                  style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
                ),
                if (showHint) ...[
                  const SizedBox(height: 2),
                  Text(
                    l10n.waitingLineHint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            key: const Key('waiting-line-count'),
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppRadii.full),
              border: Border.all(color: colors.primary.withValues(alpha: 0.18)),
            ),
            child: Text(
              '$waitingCount',
              style: AppTypography.monoMd.copyWith(color: colors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterBar(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        key: const Key('inbox-filters'),
        children: [
          Expanded(
            child: AppPillButton(
              key: const Key('inbox-filter-all'),
              label: l10n.inboxFilterAll,
              selected: _filter == InboxFilter.all,
              expand: true,
              onPressed: () => setState(() => _filter = InboxFilter.all),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: AppPillButton(
              key: const Key('inbox-filter-chat'),
              label: l10n.inboxFilterChat,
              selected: _filter == InboxFilter.chat,
              expand: true,
              onPressed: () => setState(() => _filter = InboxFilter.chat),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: AppPillButton(
              key: const Key('inbox-filter-callback'),
              label: l10n.inboxFilterCallback,
              selected: _filter == InboxFilter.callback,
              expand: true,
              onPressed: () => setState(() => _filter = InboxFilter.callback),
            ),
          ),
        ],
      ),
    );
  }

  void _pickFirst() {
    final conversations =
        ref.read(conversationsProvider(businessId)).valueOrNull ?? const <Conversation>[];
    final callbacks = ref.read(callbacksProvider(businessId)).valueOrNull ?? const <Callback>[];
    final firstCallback = callbacks
        .where((c) => c.isNew)
        .cast<Callback?>()
        .firstWhere((_) => true, orElse: () => null);
    if (_filter == InboxFilter.callback) {
      if (firstCallback != null) _openCallback(firstCallback);
      return;
    }
    final firstConversation = conversations
        .where((c) => c.isOpen)
        .cast<Conversation?>()
        .firstWhere((_) => true, orElse: () => null);
    if (firstConversation != null) {
      _openConversation(firstConversation);
      return;
    }
    if (_filter == InboxFilter.all && firstCallback != null) {
      _openCallback(firstCallback);
    }
  }

  void _openConversation(Conversation conversation) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ConversationScreen(businessId: businessId, conversation: conversation),
      ),
    );
  }

  void _openCallback(Callback callback) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CallbackDetailScreen(
          businessId: businessId,
          callbackId: callback.id,
          fallback: callback,
        ),
      ),
    );
  }

  Widget _content(
    AppLocalizations l10n,
    String localeName,
    Set<String> typing,
    Map<String, String> memberNames,
    AsyncValue<List<Conversation>> conversations,
    AsyncValue<List<Callback>> callbacks,
  ) {
    if (_filter == InboxFilter.callback) {
      return RefreshIndicator(
        onRefresh: _refreshAll,
        child: callbacks.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => _errorState(l10n, () => ref.invalidate(callbacksProvider(businessId))),
          data: (items) {
            if (items.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 72),
                  AppEmptyState(
                    key: const Key('callbacks-empty'),
                    title: l10n.callbacksEmpty,
                    icon: Icons.phone_callback_outlined,
                  ),
                ],
              );
            }
            return ListView.separated(
              key: const Key('callback-list'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, i) {
                final cb = items[i];
                return WaitingCallbackTile(
                  key: Key('callback-tile-${cb.id}'),
                  callback: cb,
                  localeName: localeName,
                  verified: isCallbackVerified(cb),
                  waitLabel: waitingTimeLabel(l10n, cb.createdAt),
                  onOpen: () => _openCallback(cb),
                  onCall: () => _dial(cb),
                  onWhatsapp: () => _openWhatsapp(cb, l10n),
                  onDone: () => _markDone(cb, l10n),
                );
              },
            );
          },
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: conversations.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) =>
            _errorState(l10n, () => ref.invalidate(conversationsProvider(businessId))),
        data: (items) {
          final callbackItems = _filter == InboxFilter.all
              ? callbacks.valueOrNull ?? const <Callback>[]
              : const <Callback>[];
          final children = <Widget>[
            if (callbackItems.isNotEmpty) _callbacksSection(callbackItems, l10n, localeName),
          ];
          if (items.isEmpty) {
            children.add(
              Padding(
                padding: const EdgeInsets.only(top: 48),
                child: AppEmptyState(
                  key: const Key('inbox-empty'),
                  title: _filter == InboxFilter.chat ? l10n.inboxEmptyChats : l10n.emptyInbox,
                  icon: Icons.forum_outlined,
                ),
              ),
            );
          } else {
            for (var i = 0; i < items.length; i++) {
              final c = items[i];
              final isTyping = typing.contains(c.visitorId);
              String? handledLabel;
              final hid = c.handledByUserId;
              if (hid != null && hid.isNotEmpty) {
                final n = memberNames[hid];
                handledLabel = l10n.handledBy((n == null || n.isEmpty) ? l10n.memberNoName : n);
              }
              children.add(
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: WaitingConversationTile(
                    key: Key('inbox-row-$i'),
                    index: i,
                    conversation: c,
                    verified: isConversationVerified(c),
                    waitLabel: waitingTimeLabel(l10n, c.lastMessageAt),
                    typing: isTyping,
                    handledLabel: handledLabel,
                    onTap: () => _openConversation(c),
                  ),
                ),
              );
            }
          }
          return SingleChildScrollView(
            key: const Key('inbox-list'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          );
        },
      ),
    );
  }

  /// Error state with a recovery action; the message never replaces the
  /// whole screen with a raw exception.
  Widget _errorState(AppLocalizations l10n, VoidCallback onRetry) {
    return ListView(
      key: const Key('inbox-error-state'),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 72),
        AppEmptyState(
          title: l10n.error,
          icon: Icons.error_outline,
          action: AppSecondaryButton(
            key: const Key('inbox-retry'),
            label: l10n.retry,
            onPressed: onRetry,
          ),
        ),
      ],
    );
  }

  // ===== Callback requests (TASK-MOB-013, PRD §6.7) =====

  /// Rendered above the conversation queue in the combined view. Handled and
  /// new callbacks share the warm tonal card language.
  Widget _callbacksSection(List<Callback> items, AppLocalizations l10n, String localeName) {
    return Column(
      key: const Key('callbacks-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 6),
          child: Text(l10n.callbacksTitle, style: Theme.of(context).textTheme.titleMedium),
        ),
        for (final cb in items)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: WaitingCallbackTile(
              key: Key('callback-tile-${cb.id}'),
              callback: cb,
              localeName: localeName,
              verified: isCallbackVerified(cb),
              waitLabel: waitingTimeLabel(l10n, cb.createdAt),
              onOpen: () => _openCallback(cb),
              onCall: () => _dial(cb),
              onWhatsapp: () => _openWhatsapp(cb, l10n),
              onDone: () => _markDone(cb, l10n),
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
      ],
    );
  }

  /// AC1 "Call back": the dialer via tel: (external intent = ACTION_DIAL —
  /// no CALL_PHONE permission; the user confirms the call themselves).
  Future<void> _dial(Callback cb) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final ok = await ref.read(callbackLauncherProvider).dial(cb.phone);
      if (!ok && mounted) _snack(l10n.error);
    } catch (_) {
      if (mounted) _snack(l10n.error);
    }
  }

  /// AC1 WhatsApp: wa.me/<digits> with the owner's stored prefill
  /// (settings_json.chat.whatsapp_prefill) or the localized default.
  Future<void> _openWhatsapp(Callback cb, AppLocalizations l10n) async {
    var prefill = '';
    try {
      prefill = (await ref.read(contactSettingsProvider(businessId).future)).whatsappPrefill;
    } catch (_) {
      // Settings read failed — the default prefill still works.
    }
    try {
      final ok = await ref
          .read(callbackLauncherProvider)
          .whatsapp(
            phone: cb.phone,
            message: prefill.isNotEmpty ? prefill : l10n.whatsappPrefillDefault,
          );
      if (!ok && mounted) _snack(l10n.error);
    } catch (_) {
      if (mounted) _snack(l10n.error);
    }
  }

  /// AC1 "Mark done": status='handled', handled_at=now, handled_by=me —
  /// then the refetch flips the tile for every member who refreshes.
  Future<void> _markDone(Callback cb, AppLocalizations l10n) async {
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
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.error)));
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
