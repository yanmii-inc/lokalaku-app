// Counterline Waiting Line view (TASK-MOB-047) rebuilt directly from
// docs/design/demo-ui/mockup/waiting_line_light_navbar_mobile/code.html
// and the left queue pane of active_chat_light_navbar_desktop/code.html.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/callback_repository.dart';
import '../data/chat_models.dart';
import '../data/chat_repository.dart';
import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';
import 'on_duty_toggle.dart';

enum _QueueFilter { all, verified, unverified }

/// Injectable clock for relative wait labels. Tests override this to keep
/// queue wait times deterministic.
final counterlineWaitNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Relative wait string matching mockup format (`2m`, `4m`, `1h`).
String formatCounterlineWait(DateTime? since, {DateTime? now, AppLocalizations? l10n}) {
  if (since == null) return l10n?.timeJustNow ?? '1m';
  final ref = now ?? DateTime.now().toUtc();
  final diff = ref.difference(since.toUtc());
  if (diff.isNegative || diff.inMinutes < 1) return l10n?.timeJustNow ?? '1m';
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

  @override
  Widget build(BuildContext context) {
    final colors = context.counterlineColors;
    final convsAsync = ref.watch(conversationsProvider(widget.businessId));
    final callbacksAsync = ref.watch(callbacksProvider(widget.businessId));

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
          _buildHeader(colors, waitingItems.length),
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

  Widget _buildHeader(CounterlineColorTokens colors, int queueCount) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest.withValues(alpha: 0.92),
        border: Border(bottom: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
            child: AppSectionHeader(
              label: l10n.callsCounterAvailability,
              trailing: OnDutyToggle(
                businessId: widget.businessId,
                compact: true,
                toggleKey: const Key('counter-availability-toggle'),
              ),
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
                        l10n.navWaitingLine,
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
                  l10n.waitingLineHint,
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
    final l10n = AppLocalizations.of(context)!;
    final wait = formatCounterlineWait(
      call.createdAt,
      now: ref.watch(counterlineWaitNowProvider)(),
      l10n: l10n,
    );
    final callerName = call.name;
    final note = call.note?.trim() ?? '';
    final phone = call.phone.trim();
    final hasContact = phone.isNotEmpty;
    final topic = note.isNotEmpty ? note : (hasContact ? phone : l10n.incomingCallTopicFallback);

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
                      l10n.incomingCallTitle,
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
                verified: hasContact,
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
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    key: const Key('decline-call-btn'),
                    onPressed: () => setState(() => _callDismissed = true),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.error,
                      backgroundColor: colors.surfaceContainerLowest,
                      side: BorderSide(color: colors.error.withValues(alpha: 0.35)),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                      minimumSize: const Size(0, 48),
                      textStyle: AppTypography.labelLg,
                    ),
                    icon: CounterlineIcon(CounterlineIcons.callEnd, size: 16, color: colors.error),
                    label: Text(l10n.declineCall),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 3,
                child: SizedBox(
                  height: 48,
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
                      minimumSize: const Size(0, 48),
                      textStyle: AppTypography.labelLg,
                    ),
                    icon: CounterlineIcon(
                      CounterlineIcons.phone,
                      size: 16,
                      color: colors.onPrimary,
                    ),
                    label: Text(l10n.acceptCall),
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
    final l10n = AppLocalizations.of(context)!;
    final name = chat.visitorName?.trim().isNotEmpty == true
        ? chat.visitorName!.trim()
        : l10n.visitorFallbackName;
    final verified = _isVerified(chat);
    final messages =
        ref
            .watch(threadProvider((businessId: widget.businessId, conversationId: chat.id)))
            .valueOrNull ??
        const <ChatMessage>[];
    final snippet = messages.isNotEmpty ? messages.last.body : l10n.queueActiveChatFallback;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.8))),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: AppSectionHeader(label: l10n.navActiveChat),
        ),
        InkWell(
          key: const Key('active-chat-strip'),
          onTap: () => widget.onSelectConversation(chat),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLowest,
              border: Border(
                top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.8)),
                bottom: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.8)),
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
                              l10n.conversationStatusActive,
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
    final l10n = AppLocalizations.of(context)!;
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
              label: l10n.queueFilterAll(total),
              selected: _filter == _QueueFilter.all,
              colors: colors,
              onTap: () => setState(() => _filter = _QueueFilter.all),
            ),
            const SizedBox(width: AppSpacing.xs),
            _FilterPill(
              key: const Key('queue-filter-verified'),
              label: l10n.queueFilterContactOnFile(verified),
              selected: _filter == _QueueFilter.verified,
              colors: colors,
              onTap: () => setState(() => _filter = _QueueFilter.verified),
            ),
            const SizedBox(width: AppSpacing.xs),
            _FilterPill(
              key: const Key('queue-filter-unverified'),
              label: l10n.queueFilterNoContact(unverified),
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
        border: Border(top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.8))),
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
              Divider(
                height: 1,
                thickness: 1,
                color: colors.outlineVariant.withValues(alpha: 0.75),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyQueue(CounterlineColorTokens colors) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: AppEmptyState(
        counterlineIcon: CounterlineIcons.waitingLine,
        title: l10n.queueEmptyTitle,
        message: l10n.queueEmptyBody,
      ),
    );
  }

  Widget _buildErrorState(CounterlineColorTokens colors) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: AppEmptyState(
        counterlineIcon: CounterlineIcons.waitingLine,
        title: l10n.queueErrorTitle,
        message: l10n.queueErrorBody,
        action: AppPrimaryButton(
          label: l10n.retry,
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
    final l10n = AppLocalizations.of(context)!;
    final name = conversation.visitorName?.trim().isNotEmpty == true
        ? conversation.visitorName!.trim()
        : l10n.visitorFallbackName;
    final wait = formatCounterlineWait(
      conversation.lastMessageAt ?? conversation.createdAt,
      now: ref.watch(counterlineWaitNowProvider)(),
      l10n: l10n,
    );
    final messages =
        ref
            .watch(threadProvider((businessId: businessId, conversationId: conversation.id)))
            .valueOrNull ??
        const <ChatMessage>[];
    final contact = conversation.visitorContact?.trim() ?? '';
    final snippet = messages.isNotEmpty
        ? messages.last.body
        : (contact.isEmpty ? l10n.queueWaitingForReply : contact);

    return InkWell(
      key: Key('queue-row-${conversation.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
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
                  Text(
                    snippet,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            InkWell(
              key: Key('queue-reply-${conversation.id}'),
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppRadii.full),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: CounterlineIcon(
                    CounterlineIcons.chevronRight,
                    size: 20,
                    color: colors.onSurfaceVariant,
                  ),
                ),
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
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.full),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: AnimatedContainer(
              duration: AppMotion.stateChange,
              curve: AppMotion.stateCurve,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: selected ? colors.primary : colors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadii.full),
                border: selected ? null : Border.all(color: colors.outlineVariant),
              ),
              child: Text(
                label,
                style: AppTypography.labelMd.copyWith(
                  color: selected ? colors.onPrimary : colors.onSurfaceVariant,
                ),
              ),
            ),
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
                color: verified ? colors.verified : colors.surfaceContainerHigh,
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
                        color: colors.onSurfaceVariant,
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
