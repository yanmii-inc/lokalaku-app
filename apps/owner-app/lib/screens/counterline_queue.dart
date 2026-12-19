// Counterline waiting-line, callback-triage, and visitor-context widgets
// (TASK-MOB-046 / TASK-MOB-047). Presentational only: providers, navigation
// and repository writes stay with the screens so existing contracts and demo
// fixtures keep working unchanged.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/callback_repository.dart';
import '../data/chat_models.dart';
import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';

/// No verification column exists in the frozen conversation contract, so a
/// visitor with a saved contact is treated as verified and an anonymous one
/// as unverified for triage badges.
bool isConversationVerified(Conversation conversation) =>
    (conversation.visitorContact ?? '').trim().isNotEmpty;

bool isCallbackVerified(Callback callback) => callback.phone.trim().isNotEmpty;

/// Tabular wait-time label shared by queue cards, callback cards, the
/// priority banner, and the callback detail. Coarse units keep the label
/// scannable; [now] is injectable for deterministic tests.
String waitingTimeLabel(AppLocalizations l10n, DateTime? since, {DateTime? now}) {
  if (since == null) return l10n.waitJustNow;
  final diff = (now ?? DateTime.now()).toUtc().difference(since.toUtc());
  if (diff.inMinutes < 1) return l10n.waitJustNow;
  if (diff.inHours < 1) return l10n.waitMinutes(diff.inMinutes);
  if (diff.inDays < 1) return l10n.waitHours(diff.inHours);
  return l10n.waitDays(diff.inDays);
}

/// Waiting visitor queue card: warm ivory surface, 10px radius, verification
/// badge, and a Source Code Pro wait-time label.
class WaitingConversationTile extends StatelessWidget {
  const WaitingConversationTile({
    super.key,
    required this.conversation,
    required this.verified,
    required this.waitLabel,
    required this.typing,
    required this.onTap,
    this.handledLabel,
    this.index,
    this.selected = false,
    this.compact = false,
  });

  final Conversation conversation;
  final bool verified;
  final String waitLabel;
  final bool typing;
  final String? handledLabel;
  final VoidCallback onTap;

  /// Inbox list position supplies the legacy `inbox-*` keys; null (desktop
  /// queue pane) falls back to stable id-keyed labels.
  final int? index;
  final bool selected;
  final bool compact;

  Key get _tileKey =>
      index != null ? Key('inbox-tile-$index') : Key('queue-conversation-${conversation.id}');
  Key get _waitKey =>
      index != null ? Key('inbox-wait-$index') : Key('queue-wait-${conversation.id}');
  Key get _unreadKey =>
      index != null ? Key('inbox-unread-$index') : Key('queue-unread-${conversation.id}');
  Key get _unansweredKey =>
      index != null ? Key('inbox-unanswered-$index') : Key('queue-unanswered-${conversation.id}');
  Key get _typingKey =>
      index != null ? Key('inbox-typing-$index') : Key('queue-typing-${conversation.id}');
  Key get _handledKey =>
      index != null ? Key('inbox-handled-$index') : Key('queue-handled-${conversation.id}');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final rawName = (conversation.visitorName ?? '').trim();
    final name = rawName.isEmpty ? l10n.visitorFallback : rawName;
    final contact = (conversation.visitorContact ?? '').trim();

    return Material(
      key: _tileKey,
      color: selected ? colors.surfaceVariant : colors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppRadii.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: Container(
          padding: EdgeInsets.all(compact ? AppSpacing.sm : AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(
              color: selected
                  ? scheme.primary.withValues(alpha: 0.45)
                  : colors.outlineVariant.withValues(alpha: 0.7),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppAvatar(
                name: name,
                verified: verified,
                size: compact ? 34 : 40,
                verifiedLabel: l10n.visitorVerified,
              ),
              SizedBox(width: compact ? AppSpacing.sm : AppSpacing.md),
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
                          waitLabel,
                          key: _waitKey,
                          maxLines: 1,
                          style: AppTypography.monoSm.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppVerificationBadge(
                          verified: verified,
                          label: verified ? l10n.visitorVerified : l10n.visitorUnverified,
                          compact: true,
                        ),
                        if (conversation.unanswered)
                          Tooltip(
                            message: l10n.unansweredMark,
                            child: Icon(
                              Icons.schedule,
                              key: _unansweredKey,
                              size: 16,
                              color: colors.secondary,
                            ),
                          ),
                        if (conversation.unreadOwner) Badge(key: _unreadKey),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    if (typing)
                      Text(
                        l10n.typingNow,
                        key: _typingKey,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else if (handledLabel != null)
                      Text(
                        handledLabel!,
                        key: _handledKey,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else if (contact.isNotEmpty)
                      Text(
                        contact,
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
    );
  }
}

/// Callback triage card: same warm 10px card language as the waiting queue,
/// status/verification badges, tabular wait time, and inline call/WhatsApp/
/// mark-done actions for new requests.
class WaitingCallbackTile extends StatelessWidget {
  const WaitingCallbackTile({
    super.key,
    required this.callback,
    required this.localeName,
    required this.verified,
    required this.waitLabel,
    required this.onOpen,
    required this.onCall,
    required this.onWhatsapp,
    required this.onDone,
  });

  final Callback callback;
  final String localeName;
  final bool verified;
  final String waitLabel;
  final VoidCallback onOpen;
  final VoidCallback onCall;
  final VoidCallback onWhatsapp;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final handled = !callback.isNew;
    final time = callback.createdAt == null
        ? null
        : DateFormat.Hm(localeName).format(callback.createdAt!.toLocal());
    final subtitle = [callback.phone, if (time != null) time].join(' · ');

    final identity = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppAvatar(
          name: callback.name,
          icon: CounterlineIcons.phone,
          verified: verified,
          size: 34,
          verifiedLabel: l10n.visitorVerified,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      callback.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    waitLabel,
                    key: Key('callback-wait-${callback.id}'),
                    maxLines: 1,
                    style: AppTypography.monoSm.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AppVerificationBadge(
                    verified: verified,
                    label: verified ? l10n.visitorVerified : l10n.visitorUnverified,
                    compact: true,
                  ),
                  if (handled)
                    AppStatusBadge(
                      key: Key('callback-handled-${callback.id}'),
                      label: l10n.callbackHandledMark,
                      tone: AppStatusTone.positive,
                      icon: Icons.check_circle_outline,
                    )
                  else
                    AppStatusBadge(
                      label: l10n.callbackStatusNew,
                      tone: AppStatusTone.attention,
                      icon: Icons.fiber_new_outlined,
                    ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    final actionButtons = <Widget>[
      IconButton(
        key: Key('callback-call-${callback.id}'),
        tooltip: l10n.callbackCall,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          foregroundColor: scheme.primary,
          backgroundColor: colors.surfaceVariant,
        ),
        onPressed: onCall,
        icon: const Icon(Icons.call_outlined, size: 20),
      ),
      IconButton(
        key: Key('callback-whatsapp-${callback.id}'),
        tooltip: l10n.callbackWhatsapp,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          foregroundColor: scheme.primary,
          backgroundColor: colors.surfaceVariant,
        ),
        onPressed: onWhatsapp,
        icon: const Icon(Icons.chat_bubble_outline, size: 20),
      ),
      TextButton(
        key: Key('callback-done-${callback.id}'),
        onPressed: onDone,
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 36),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          visualDensity: VisualDensity.compact,
        ),
        child: Text(l10n.callbackMarkDone),
      ),
    ];

    return Material(
      color: colors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppRadii.card),
      child: InkWell(
        onTap: handled ? null : onOpen,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.7)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 600;
              if (!handled && wide) {
                return Row(
                  children: [
                    Expanded(child: identity),
                    const SizedBox(width: AppSpacing.xs),
                    Row(mainAxisSize: MainAxisSize.min, children: actionButtons),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  identity,
                  if (!handled) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: actionButtons,
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Terracotta-amber priority/incoming alert. Verb-first actions stay honest
/// to the existing callback model: `Accept Call` opens callback triage and
/// `Pick First` jumps into the first waiting conversation.
class QueuePriorityBanner extends StatelessWidget {
  const QueuePriorityBanner({
    super.key,
    required this.waitingCount,
    this.callback,
    this.callbackWaitLabel,
    this.onAcceptCall,
    this.onPickFirst,
  });

  final int waitingCount;

  /// Newest unhandled callback, when one exists.
  final Callback? callback;
  final String? callbackWaitLabel;
  final VoidCallback? onAcceptCall;
  final VoidCallback? onPickFirst;

  @override
  Widget build(BuildContext context) {
    if (callback == null && onPickFirst == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final note = (callback?.note ?? '').trim();
    final headline = callback != null
        ? l10n.incomingCallbackFrom(callback!.name)
        : l10n.waitingVisitorsAlert(waitingCount);
    final wait = callbackWaitLabel == null
        ? null
        : Text(
            callbackWaitLabel!,
            key: const Key('priority-wait-label'),
            maxLines: 1,
            style: AppTypography.monoSm.copyWith(color: colors.onSecondaryContainer),
          );
    final noteWidget = note.isEmpty
        ? null
        : Text(
            note,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySm.copyWith(color: colors.onSecondaryContainer),
          );
    final actions = <Widget>[
      if (callback != null && onAcceptCall != null)
        FilledButton.icon(
          key: const Key('priority-accept-call'),
          onPressed: onAcceptCall,
          style: FilledButton.styleFrom(
            backgroundColor: scheme.primary,
            foregroundColor: colors.onPrimary,
            minimumSize: const Size(48, 36),
            visualDensity: VisualDensity.compact,
            shape: const StadiumBorder(),
          ),
          icon: const Icon(Icons.call_outlined, size: 18),
          label: Text(l10n.acceptCall),
        ),
      if (onPickFirst != null)
        OutlinedButton.icon(
          key: const Key('priority-pick-first'),
          onPressed: onPickFirst,
          style: OutlinedButton.styleFrom(
            foregroundColor: colors.onSecondaryContainer,
            side: BorderSide(color: colors.secondary.withValues(alpha: 0.45)),
            minimumSize: const Size(48, 36),
            visualDensity: VisualDensity.compact,
            shape: const StadiumBorder(),
          ),
          icon: const Icon(Icons.skip_next_outlined, size: 18),
          label: Text(l10n.pickFirst),
        ),
    ];
    final headlineStyle = AppTypography.labelMd.copyWith(color: colors.onSecondaryContainer);
    final dot = Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: colors.secondary, shape: BoxShape.circle),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 600;
        final alertText = Row(
          children: [
            dot,
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                headline,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: headlineStyle,
              ),
            ),
            if (wait != null) ...[const SizedBox(width: AppSpacing.sm), wait],
          ],
        );

        return Container(
          key: const Key('waiting-priority-banner'),
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: wide ? 6 : AppSpacing.md,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colors.secondaryContainer,
                Color.lerp(colors.secondaryContainer, colors.surfaceContainerLowest, 0.55)!,
              ],
            ),
            borderRadius: BorderRadius.circular(AppRadii.xl),
            border: Border.all(color: colors.secondary.withValues(alpha: 0.28)),
            boxShadow: [
              BoxShadow(
                color: colors.secondary.withValues(alpha: 0.12),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          // Wide layouts keep banner + actions on one rail so short
          // desktop/demo viewports still expose the queue cards beneath it.
          child: wide
              ? Row(
                  children: [
                    Expanded(child: alertText),
                    const SizedBox(width: AppSpacing.sm),
                    Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.xs, children: actions),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    alertText,
                    if (noteWidget != null) ...[const SizedBox(height: AppSpacing.xs), noteWidget],
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.xs, children: actions),
                  ],
                ),
        );
      },
    );
  }
}

/// Desktop right-hand visitor context panel: who is chatting, the active /
/// resolved status, and honest empty states for Shared Location and Shared
/// Media (no extra backend fields are invented).
class VisitorContextPanel extends StatelessWidget {
  const VisitorContextPanel({
    super.key,
    required this.conversation,
    required this.verified,
    this.isClosed = false,
  });

  final Conversation conversation;
  final bool verified;
  final bool isClosed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final rawName = (conversation.visitorName ?? '').trim();
    final name = rawName.isEmpty ? l10n.visitorFallback : rawName;
    final contact = (conversation.visitorContact ?? '').trim();
    final open = conversation.isOpen && !isClosed;

    return Container(
      key: const Key('visitor-context-panel'),
      color: colors.surfaceContainerLowest,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: ListView(
        children: [
          Row(
            children: [
              CounterlineIcon(CounterlineIcons.activeChat, size: 18, color: scheme.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.visitorContextTitle,
                  style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              AppAvatar(
                name: name,
                verified: verified,
                size: 44,
                verifiedLabel: l10n.visitorVerified,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    AppVerificationBadge(
                      key: const Key('context-verification-badge'),
                      verified: verified,
                      label: verified ? l10n.visitorVerified : l10n.visitorUnverified,
                      compact: true,
                    ),
                    if (contact.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        contact,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              AppStatusBadge(
                label: open ? l10n.conversationStatusActive : l10n.conversationStatusResolved,
                tone: open ? AppStatusTone.positive : AppStatusTone.neutral,
                icon: open ? Icons.circle : Icons.check_circle_outline,
              ),
              if (conversation.unanswered)
                AppStatusBadge(
                  label: l10n.unansweredMark,
                  tone: AppStatusTone.attention,
                  icon: Icons.schedule,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            l10n.sharedLocationTitle,
            style: AppTypography.labelMd.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppSurface(
            key: const Key('shared-location-section'),
            tone: AppSurfaceTone.quiet,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(Icons.location_on_outlined, size: 20, color: scheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.sharedLocationEmpty,
                    style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.sharedMediaTitle,
            style: AppTypography.labelMd.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppSurface(
            key: const Key('shared-media-section'),
            tone: AppSurfaceTone.quiet,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(Icons.image_outlined, size: 20, color: scheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.sharedMediaEmpty,
                    style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
