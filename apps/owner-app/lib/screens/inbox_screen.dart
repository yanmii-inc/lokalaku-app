// Owner inbox (TASK-MOB-007 AC1): conversations sorted by last activity,
// unread badge, unanswered marker, live typing dots — all fed by the single
// `business:{id}` realtime subscription (contract §1).
//
// TASK-MOB-013 (§6.7): callback requests render above the threads as a
// distinct item type (name, phone, timestamp) with Call back / WhatsApp /
// Mark done. `callbacks` is not in the realtime publication, so the list
// refreshes on FCM callback_* pushes (callbackPushBusProvider), on
// pull-to-refresh and on app resume.
//
// TASK-MOB-042 (S2): the same queue is embedded in the demo role shell with
// `Semua / Chat / Callback` filters, and a callback row opens its detail.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../auth/auth_providers.dart';
import '../data/callback_repository.dart';
import '../data/chat_repository.dart';
import '../data/team_repository.dart';
import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';
import '../services/callback_launcher.dart';
import 'callback_detail_screen.dart';
import 'conversation_screen.dart';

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

    final body = Column(
      children: [
        _filterBar(l10n),
        // The callback section stays above the threads in the combined view;
        // the Callback filter shows the same rows without the header.
        if (_filter == InboxFilter.all) _callbacksSection(l10n, localeName),
        Expanded(child: _content(l10n, localeName, typing, memberNames)),
      ],
    );

    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.inboxTitle)),
      body: body,
    );
  }

  Widget _filterBar(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<InboxFilter>(
          key: const Key('inbox-filters'),
          segments: [
            ButtonSegment(value: InboxFilter.all, label: Text(l10n.inboxFilterAll)),
            ButtonSegment(value: InboxFilter.chat, label: Text(l10n.inboxFilterChat)),
            ButtonSegment(value: InboxFilter.callback, label: Text(l10n.inboxFilterCallback)),
          ],
          selected: {_filter},
          showSelectedIcon: false,
          onSelectionChanged: (selection) => setState(() => _filter = selection.first),
        ),
      ),
    );
  }

  Widget _content(
    AppLocalizations l10n,
    String localeName,
    Set<String> typing,
    Map<String, String> memberNames,
  ) {
    if (_filter == InboxFilter.callback) {
      final callbacks = ref.watch(callbacksProvider(businessId));
      return RefreshIndicator(
        onRefresh: _refreshAll,
        child: callbacks.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => _errorState(l10n, () => _refreshAll()),
          data: (items) {
            if (items.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 120),
                  Center(child: Text(l10n.callbacksEmpty)),
                ],
              );
            }
            return ListView(
              key: const Key('callback-list'),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [for (final cb in items) _callbackTile(cb, l10n, localeName)],
            );
          },
        ),
      );
    }

    final conversations = ref.watch(conversationsProvider(businessId));
    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: conversations.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) =>
            _errorState(l10n, () => ref.invalidate(conversationsProvider(businessId))),
        data: (items) {
          if (items.isEmpty) {
            // Scrollable so pull-to-refresh still works when empty.
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 120),
                Center(
                  child: Text(_filter == InboxFilter.chat ? l10n.inboxEmptyChats : l10n.emptyInbox),
                ),
              ],
            );
          }
          return ListView.builder(
            key: const Key('inbox-list'),
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final c = items[i];
              final isTyping = typing.contains(c.visitorId);
              String? handledLabel;
              final hid = c.handledByUserId;
              if (hid != null && hid.isNotEmpty) {
                final n = memberNames[hid];
                handledLabel = l10n.handledBy((n == null || n.isEmpty) ? l10n.memberNoName : n);
              }
              return ListTile(
                key: Key('inbox-tile-$i'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ConversationScreen(businessId: businessId, conversation: c),
                  ),
                ),
                leading: CircleAvatar(
                  child: Text(
                    (c.visitorName ?? '').isEmpty ? '?' : c.visitorName![0].toUpperCase(),
                  ),
                ),
                title: Text(
                  (c.visitorName ?? '').isEmpty ? l10n.visitorFallback : c.visitorName!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                // Typing wins over the handled marker over the plain contact
                // line.
                subtitle: isTyping
                    ? Text(
                        l10n.typingNow,
                        key: Key('inbox-typing-$i'),
                        style: TextStyle(color: Theme.of(context).colorScheme.primary),
                      )
                    : handledLabel != null
                    ? Text(
                        handledLabel,
                        key: Key('inbox-handled-$i'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Theme.of(context).colorScheme.primary),
                      )
                    : Text(c.visitorContact ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (c.unanswered)
                      Tooltip(
                        message: l10n.unansweredMark,
                        child: Icon(Icons.schedule, key: Key('inbox-unanswered-$i'), size: 18),
                      ),
                    if (c.lastMessageAt != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        DateFormat.Hm(localeName).format(c.lastMessageAt!.toLocal()),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    if (c.unreadOwner) ...[
                      const SizedBox(width: 6),
                      Badge(key: Key('inbox-unread-$i')),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  /// Error state with a recovery action; the message never replaces the
  /// whole screen with a raw exception.
  Widget _errorState(AppLocalizations l10n, VoidCallback onRetry) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.error),
              const SizedBox(height: AppSpacing.sm),
              AppSecondaryButton(label: l10n.retry, onPressed: onRetry),
            ],
          ),
        ),
      ],
    );
  }

  // ===== Callback requests (TASK-MOB-013, PRD §6.7) =====

  /// Hidden entirely while loading/erroring (a missing repository must not
  /// take the inbox down with it) and when there is nothing to act on.
  Widget _callbacksSection(AppLocalizations l10n, String localeName) {
    final callbacks = ref.watch(callbacksProvider(businessId));
    return callbacks.maybeWhen(
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();
        return Column(
          key: const Key('callbacks-section'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(l10n.callbacksTitle, style: Theme.of(context).textTheme.titleMedium),
            ),
            for (final cb in items) _callbackTile(cb, l10n, localeName),
            const Divider(height: 24),
          ],
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }

  Widget _callbackTile(Callback cb, AppLocalizations l10n, String localeName) {
    final subtitle = [
      cb.phone,
      if (cb.createdAt != null) DateFormat.Hm(localeName).format(cb.createdAt!.toLocal()),
    ].join(' · ');
    if (!cb.isNew) {
      // Handled: visible for the whole team (AC3), no actions left.
      return ListTile(
        key: Key('callback-tile-${cb.id}'),
        enabled: false,
        leading: Icon(
          Icons.check_circle_outline,
          key: Key('callback-handled-${cb.id}'),
          color: Theme.of(context).colorScheme.primary,
        ),
        title: Text(cb.name),
        subtitle: Text(subtitle),
        trailing: Text(l10n.callbackHandledMark),
      );
    }
    return ListTile(
      key: Key('callback-tile-${cb.id}'),
      leading: const Icon(Icons.phone_callback_outlined),
      title: Text(cb.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle),
      // The row opens the detail (S4); inline actions stay for quick handling.
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              CallbackDetailScreen(businessId: businessId, callbackId: cb.id, fallback: cb),
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: Key('callback-call-${cb.id}'),
            tooltip: l10n.callbackCall,
            icon: const Icon(Icons.call_outlined),
            onPressed: () => _dial(cb),
          ),
          IconButton(
            key: Key('callback-whatsapp-${cb.id}'),
            tooltip: l10n.callbackWhatsapp,
            icon: const Icon(Icons.chat_bubble_outline),
            onPressed: () => _openWhatsapp(cb, l10n),
          ),
          TextButton(
            key: Key('callback-done-${cb.id}'),
            onPressed: () => _markDone(cb, l10n),
            child: Text(l10n.callbackMarkDone),
          ),
        ],
      ),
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
