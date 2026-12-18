// Counterline Waiting Line view (TASK-MOB-047) rebuilt directly from
// docs/design/demo-ui/mockup/waiting_line_light_navbar_mobile/code.html
// and the left queue pane of active_chat_light_navbar_desktop/code.html.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import '../data/callback_repository.dart';
import '../data/chat_models.dart';
import '../data/chat_repository.dart';
import '../data/team_repository.dart';
import '../design_system/design_system.dart';
import '../services/on_duty_service_monitor.dart';

enum _QueueFilter { all, verified, unverified }

/// Injectable clock for relative wait labels. Tests override this to keep
/// queue wait times deterministic.
final counterlineWaitNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Relative wait string matching mockup format (`2m`, `4m`, `1h`).
String formatCounterlineWait(DateTime? since, {DateTime? now}) {
  if (since == null) return '1m';
  final ref = now ?? DateTime.now().toUtc();
  final diff = ref.difference(since.toUtc());
  if (diff.isNegative || diff.inMinutes < 1) return '1m';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  return '${diff.inDays}d';
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

class WaitingLineView extends ConsumerStatefulWidget {
  const WaitingLineView({
    super.key,
    required this.businessId,
    required this.onSelectConversation,
    this.activeConversationId,
    this.onAcceptCall,
    this.compact = false,
  });

  final String businessId;
  final ValueChanged<Conversation> onSelectConversation;
  final String? activeConversationId;
  final ValueChanged<Callback>? onAcceptCall;
  final bool compact;

  @override
  ConsumerState<WaitingLineView> createState() => _WaitingLineViewState();
}

class _WaitingLineViewState extends ConsumerState<WaitingLineView> {
  _QueueFilter _filter = _QueueFilter.all;
  bool _callDismissed = false;
  bool _togglingDuty = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.counterlineColors;
    final convsAsync = ref.watch(conversationsProvider(widget.businessId));
    final callbacksAsync = ref.watch(callbacksProvider(widget.businessId));
    final membersAsync = ref.watch(teamMembersProvider(widget.businessId));
    String? activeUserId;
    try {
      activeUserId = ref.watch(authUidProvider);
    } catch (_) {
      activeUserId = null;
    }

    final isOnline = _resolveOnline(membersAsync.valueOrNull, activeUserId);
    final conversations = convsAsync.valueOrNull ?? const <Conversation>[];
    final callbacks = callbacksAsync.valueOrNull ?? const <Callback>[];

    // Active chat: either the currently selected conversation, or the most
    // recent answered/handled open conversation.
    final activeChat = _resolveActiveChat(conversations, widget.activeConversationId);

    // Waiting visitors: open conversations other than the active chat (or all
    // unanswered/unread first, sorted newest wait).
    final waitingItems = conversations
        .where((c) => c.status == 'open' && c.id != activeChat?.id)
        .toList();

    final incomingCall = _callDismissed
        ? null
        : callbacks.where((c) => c.status == 'new').firstOrNull;

    final verifiedCount = waitingItems.where((c) => _isVerified(c)).length;
    final unverifiedCount = waitingItems.length - verifiedCount;
    final filtered = switch (_filter) {
      _QueueFilter.all => waitingItems,
      _QueueFilter.verified => waitingItems.where(_isVerified).toList(),
      _QueueFilter.unverified => waitingItems.where((c) => !_isVerified(c)).toList(),
    };

    return Container(
      color: widget.compact ? colors.surfaceContainerLow : colors.surface,
      child: Column(
        children: [
          _buildHeader(colors, isOnline, waitingItems.length),
          Expanded(
            child: convsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => _buildErrorState(colors),
              data: (_) => RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(conversationsProvider(widget.businessId));
                  ref.invalidate(callbacksProvider(widget.businessId));
                },
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    if (incomingCall != null) _buildIncomingCallCard(colors, incomingCall),
                    if (activeChat != null) _buildActiveChatStrip(colors, activeChat),
                    _buildFilterRow(colors, waitingItems.length, verifiedCount, unverifiedCount),
                    if (filtered.isEmpty)
                      _buildEmptyQueue(colors)
                    else
                      _buildQueueList(colors, filtered),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _resolveOnline(List<dynamic>? members, String? userId) {
    if (members == null || members.isEmpty) return true;
    for (final m in members) {
      if (m.userId == userId) return m.onDuty as bool;
    }
    return members.first.onDuty as bool;
  }

  Conversation? _resolveActiveChat(List<Conversation> conversations, String? selectedId) {
    if (conversations.isEmpty) return null;
    if (selectedId != null) {
      final match = conversations.where((c) => c.id == selectedId).firstOrNull;
      if (match != null) return match;
    }
    return conversations.where((c) => !c.unanswered).firstOrNull ?? conversations.first;
  }

  bool _isVerified(Conversation c) =>
      c.visitorContact != null && c.visitorContact!.trim().isNotEmpty;

  Future<void> _toggleOnline(bool currentOnline) async {
    if (_togglingDuty) return;
    setState(() => _togglingDuty = true);
    try {
      final repo = ref.read(teamRepositoryProvider);
      final next = !currentOnline;
      await repo.setOnDuty(widget.businessId, next);
      final monitor = ref.read(onDutyServiceMonitorProvider);
      if (next) {
        await monitor.start(title: 'Online');
      } else {
        await monitor.stop();
      }
      ref.invalidate(myOnDutyProvider(widget.businessId));
      ref.invalidate(teamMembersProvider(widget.businessId));
    } finally {
      if (mounted) setState(() => _togglingDuty = false);
    }
  }

  Widget _buildHeader(CounterlineColorTokens colors, bool isOnline, int queueCount) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest.withValues(alpha: 0.92),
        border: Border(bottom: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Counter availability',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelMd.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Semantics(
                  toggled: isOnline,
                  label: 'Counter availability',
                  child: InkWell(
                    key: const Key('counter-availability-toggle'),
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    onTap: () => _toggleOnline(isOnline),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isOnline ? 'Online' : 'Away',
                          style: AppTypography.labelMd.copyWith(
                            color: isOnline ? colors.primary : colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        AnimatedContainer(
                          duration: AppMotion.stateChange,
                          curve: AppMotion.stateCurve,
                          width: 44,
                          height: 24,
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: isOnline ? colors.primary : colors.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(AppRadii.full),
                            border: isOnline ? null : Border.all(color: colors.outlineVariant),
                          ),
                          child: AnimatedAlign(
                            duration: AppMotion.stateChange,
                            curve: AppMotion.stateCurve,
                            alignment: isOnline ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: colors.surfaceContainerLowest,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: colors.onSurface.withValues(alpha: 0.12),
                                    blurRadius: 2,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Waiting Line',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      key: const Key('waiting-line-count-badge'),
                      constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: colors.surfaceVariant,
                        borderRadius: BorderRadius.circular(AppRadii.full),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$queueCount',
                        style: AppTypography.monoMd.copyWith(color: colors.primary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Tap any visitor to chat, or answer an incoming call',
                  style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIncomingCallCard(CounterlineColorTokens colors, Callback call) {
    final wait = formatCounterlineWait(
      call.createdAt,
      now: ref.watch(counterlineWaitNowProvider)(),
    );
    final callerName = call.name;
    final topic = (call.note != null && call.note!.trim().isNotEmpty)
        ? 'Verified · ${call.note!.trim()}'
        : 'Verified · ${call.phone}';

    return Container(
      key: const Key('incoming-call-banner'),
      margin: const EdgeInsets.all(AppSpacing.lg),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.secondaryContainer,
            colors.secondaryContainer,
            colors.surfaceContainerLowest,
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: colors.secondary.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: colors.onSurface.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLowest.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  border: Border.all(color: colors.secondary.withValues(alpha: 0.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: colors.secondary, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      'Incoming Call',
                      style: AppTypography.labelMd.copyWith(color: colors.onSecondaryContainer),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _WaveformBars(color: colors.secondary),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    wait,
                    style: AppTypography.monoMd.copyWith(color: colors.onSecondaryContainer),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _AvatarWithCornerBadge(
                initials: _initials(callerName),
                size: 44,
                verified: true,
                ringColor: colors.secondaryContainer,
                colors: colors,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      callerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.headlineMd.copyWith(color: colors.onSecondaryContainer),
                    ),
                    Text(
                      topic,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySm.copyWith(color: colors.onSecondaryContainer),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              InkWell(
                key: const Key('decline-call-btn'),
                onTap: () => setState(() => _callDismissed = true),
                borderRadius: BorderRadius.circular(AppRadii.full),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLowest,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
                  ),
                  child: Center(
                    child: CounterlineIcon(CounterlineIcons.callEnd, size: 16, color: colors.error),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: FilledButton.icon(
                    key: const Key('accept-call-btn'),
                    onPressed: () {
                      if (widget.onAcceptCall != null) {
                        widget.onAcceptCall!(call);
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                      shape: const StadiumBorder(),
                      textStyle: AppTypography.labelMd,
                    ),
                    icon: CounterlineIcon(
                      CounterlineIcons.phone,
                      size: 16,
                      color: colors.onPrimary,
                    ),
                    label: const Text('Accept Call'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActiveChatStrip(CounterlineColorTokens colors, Conversation chat) {
    final name = chat.visitorName?.trim().isNotEmpty == true ? chat.visitorName!.trim() : 'Visitor';
    final verified = _isVerified(chat);
    final messages =
        ref
            .watch(threadProvider((businessId: widget.businessId, conversationId: chat.id)))
            .valueOrNull ??
        const <ChatMessage>[];
    final snippet = messages.isNotEmpty ? messages.last.body : 'Active counter conversation';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.5))),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: Text(
            'Active Chat',
            style: AppTypography.labelMd.copyWith(color: colors.onSurfaceVariant),
          ),
        ),
        InkWell(
          key: const Key('active-chat-strip'),
          onTap: () => widget.onSelectConversation(chat),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLowest,
              border: Border(
                top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.5)),
                bottom: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.5)),
              ),
            ),
            child: Row(
              children: [
                _AvatarWithCornerBadge(
                  initials: _initials(name),
                  size: 40,
                  verified: verified,
                  ringColor: colors.surfaceContainerLowest,
                  colors: colors,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceVariant,
                              borderRadius: BorderRadius.circular(AppRadii.full),
                            ),
                            child: Text(
                              'Active',
                              style: AppTypography.labelMd.copyWith(color: colors.primary),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        snippet,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterRow(CounterlineColorTokens colors, int total, int verified, int unverified) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _FilterPill(
              key: const Key('queue-filter-all'),
              label: 'All ($total)',
              selected: _filter == _QueueFilter.all,
              colors: colors,
              onTap: () => setState(() => _filter = _QueueFilter.all),
            ),
            const SizedBox(width: AppSpacing.xs),
            _FilterPill(
              key: const Key('queue-filter-verified'),
              label: 'Verified ($verified)',
              selected: _filter == _QueueFilter.verified,
              colors: colors,
              onTap: () => setState(() => _filter = _QueueFilter.verified),
            ),
            const SizedBox(width: AppSpacing.xs),
            _FilterPill(
              key: const Key('queue-filter-unverified'),
              label: 'Unverified ($unverified)',
              selected: _filter == _QueueFilter.unverified,
              colors: colors,
              onTap: () => setState(() => _filter = _QueueFilter.unverified),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQueueList(CounterlineColorTokens colors, List<Conversation> items) {
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.5))),
      ),
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            _QueueVisitorRow(
              businessId: widget.businessId,
              conversation: items[i],
              verified: _isVerified(items[i]),
              colors: colors,
              onTap: () => widget.onSelectConversation(items[i]),
            ),
            if (i < items.length - 1)
              Divider(height: 1, thickness: 1, color: colors.outlineVariant.withValues(alpha: 0.5)),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyQueue(CounterlineColorTokens colors) {
    return const Padding(
      padding: EdgeInsets.all(AppSpacing.xl),
      child: AppEmptyState(
        counterlineIcon: CounterlineIcons.waitingLine,
        title: 'No visitors waiting',
        message: 'New visitor chats and callback requests will appear here.',
      ),
    );
  }

  Widget _buildErrorState(CounterlineColorTokens colors) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: AppEmptyState(
        counterlineIcon: CounterlineIcons.waitingLine,
        title: 'Could not load queue',
        message: 'Pull down or tap retry to reload the waiting line.',
        action: AppPrimaryButton(
          label: 'Retry',
          onPressed: () => ref.invalidate(conversationsProvider(widget.businessId)),
        ),
      ),
    );
  }
}

class _QueueVisitorRow extends ConsumerWidget {
  const _QueueVisitorRow({
    required this.businessId,
    required this.conversation,
    required this.verified,
    required this.colors,
    required this.onTap,
  });

  final String businessId;
  final Conversation conversation;
  final bool verified;
  final CounterlineColorTokens colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = conversation.visitorName?.trim().isNotEmpty == true
        ? conversation.visitorName!.trim()
        : 'Visitor';
    final wait = formatCounterlineWait(
      conversation.lastMessageAt ?? conversation.createdAt,
      now: ref.watch(counterlineWaitNowProvider)(),
    );
    final messages =
        ref
            .watch(threadProvider((businessId: businessId, conversationId: conversation.id)))
            .valueOrNull ??
        const <ChatMessage>[];
    final snippet = messages.isNotEmpty
        ? messages.last.body
        : (conversation.visitorContact ?? 'Waiting for reply');

    return InkWell(
      key: Key('queue-row-${conversation.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        child: Row(
          children: [
            _AvatarWithCornerBadge(
              initials: _initials(name),
              size: 40,
              verified: verified,
              ringColor: colors.surface,
              colors: colors,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        wait,
                        style: AppTypography.monoMd.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          snippet,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      InkWell(
                        key: Key('queue-reply-${conversation.id}'),
                        onTap: onTap,
                        borderRadius: BorderRadius.circular(AppRadii.full),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceVariant,
                            borderRadius: BorderRadius.circular(AppRadii.full),
                          ),
                          child: Text(
                            'Reply',
                            style: AppTypography.labelMd.copyWith(color: colors.primary),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final CounterlineColorTokens colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.full),
      child: AnimatedContainer(
        duration: AppMotion.stateChange,
        curve: AppMotion.stateCurve,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
        decoration: BoxDecoration(
          color: selected ? colors.primary : colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadii.full),
          border: selected ? null : Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
        ),
        child: Text(
          label,
          style: AppTypography.labelMd.copyWith(
            color: selected ? colors.onPrimary : colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _AvatarWithCornerBadge extends StatelessWidget {
  const _AvatarWithCornerBadge({
    required this.initials,
    required this.size,
    required this.verified,
    required this.ringColor,
    required this.colors,
  });

  final String initials;
  final double size;
  final bool verified;
  final Color ringColor;
  final CounterlineColorTokens colors;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size + 2,
      height: size + 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: colors.surfaceVariant,
              shape: BoxShape.circle,
              border: Border.all(color: colors.primary.withValues(alpha: 0.2)),
            ),
            alignment: Alignment.center,
            child: Text(initials, style: AppTypography.labelMd.copyWith(color: colors.primary)),
          ),
          Positioned(
            bottom: -1,
            right: -1,
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: verified ? colors.verified : colors.secondaryContainer,
                shape: BoxShape.circle,
                border: Border.all(color: ringColor, width: 2),
              ),
              alignment: Alignment.center,
              child: verified
                  ? CustomPaint(
                      size: const Size.square(10),
                      painter: _CheckmarkPainter(color: colors.onVerified),
                    )
                  : Text(
                      '?',
                      style: AppTypography.labelSm.copyWith(
                        fontSize: 9,
                        height: 1,
                        color: colors.onSecondaryContainer,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WaveformBars extends StatelessWidget {
  const _WaveformBars({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    const heights = [8.0, 14.0, 10.0, 16.0, 8.0];
    const alphas = [0.5, 1.0, 0.75, 1.0, 0.5];
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (int i = 0; i < heights.length; i++) ...[
          Container(
            width: 2,
            height: heights[i],
            decoration: BoxDecoration(
              color: color.withValues(alpha: alphas[i]),
              borderRadius: BorderRadius.circular(AppRadii.full),
            ),
          ),
          if (i < heights.length - 1) const SizedBox(width: 2),
        ],
      ],
    );
  }
}

class _CheckmarkPainter extends CustomPainter {
  const _CheckmarkPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(size.width * 0.18, size.height * 0.52)
      ..lineTo(size.width * 0.42, size.height * 0.76)
      ..lineTo(size.width * 0.84, size.height * 0.24);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CheckmarkPainter oldDelegate) => oldDelegate.color != color;
}
