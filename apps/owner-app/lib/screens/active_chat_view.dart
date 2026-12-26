// Counterline Active Chat stage and desktop visitor context panel (TASK-MOB-046)
// rebuilt from docs/design/demo-ui/mockup/active_chat_light_navbar_mobile/code.html
// and active_chat_light_navbar_desktop/code.html.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import '../data/chat_models.dart';
import '../data/chat_repository.dart';
import '../data/profile_repository.dart';
import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';
import 'chat_attachment_view.dart';

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

bool counterlineUses24Hour(Locale locale) => locale.languageCode == 'id';

String formatCounterlineClock(DateTime dt, {required bool use24Hour}) {
  final local = dt.toLocal();
  final m = local.minute.toString().padLeft(2, '0');
  if (use24Hour) {
    final h = local.hour.toString().padLeft(2, '0');
    return '$h:$m';
  }
  final h = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final ampm = local.hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $ampm';
}

/// Locale-aware chat day/time stamp ("Today · 2:05 PM" / "Hari ini · 14.05"
/// style 24-hour `14:05`). `dt == null` renders the localized "Today" label.
String formatCounterlineChatStamp(DateTime? dt, AppLocalizations l10n, {required bool use24Hour}) {
  if (dt == null) return l10n.chatToday;
  return l10n.chatTodayTime(formatCounterlineClock(dt, use24Hour: use24Hour));
}

class ActiveChatView extends ConsumerStatefulWidget {
  const ActiveChatView({
    super.key,
    required this.businessId,
    required this.conversation,
    this.onBack,
    this.onStartVoiceCall,
    this.isDesktop = false,
    this.showContextButton = false,
  });

  final String businessId;
  final Conversation? conversation;
  final VoidCallback? onBack;
  final VoidCallback? onStartVoiceCall;
  final bool isDesktop;
  final bool showContextButton;

  @override
  ConsumerState<ActiveChatView> createState() => _ActiveChatViewState();
}

class _ActiveChatViewState extends ConsumerState<ActiveChatView> {
  final TextEditingController _composer = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _sheetOpen = false;
  bool _sending = false;
  String? _sendError;

  @override
  void dispose() {
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.counterlineColors;
    final l10n = AppLocalizations.of(context)!;
    final conv = widget.conversation;
    if (conv == null) {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colors.surface, colors.surface, colors.surfaceContainerLow],
          ),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: AppEmptyState(
              counterlineIcon: CounterlineIcons.activeChat,
              title: l10n.chatEmptyTitle,
              message: l10n.chatEmptyBody,
            ),
          ),
        ),
      );
    }

    final threadKey = (businessId: widget.businessId, conversationId: conv.id);
    final messagesAsync = ref.watch(threadProvider(threadKey));
    final quickReplies =
        ref.watch(quickRepliesProvider(widget.businessId)).valueOrNull ?? const <QuickReply>[];
    final profile = ref.watch(profileProvider(widget.businessId)).valueOrNull;

    final name = conv.visitorName?.trim().isNotEmpty == true
        ? conv.visitorName!.trim()
        : l10n.visitorFallbackName;
    final verified = conv.visitorContact != null && conv.visitorContact!.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colors.surface, colors.surface, colors.surfaceContainerLow],
        ),
      ),
      child: Column(
        children: [
          _buildHeader(colors, conv, name, verified),
          Expanded(
            child: messagesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: AppEmptyState(
                    counterlineIcon: CounterlineIcons.activeChat,
                    title: l10n.chatLoadErrorTitle,
                    message: l10n.chatLoadErrorBody,
                    action: AppPrimaryButton(
                      label: l10n.retry,
                      onPressed: () => ref.invalidate(threadProvider(threadKey)),
                    ),
                  ),
                ),
              ),
              data: (messages) => _buildMessageStream(colors, messages),
            ),
          ),
          if (_sendError != null) _buildSendErrorBar(colors),
          _buildComposer(colors, conv, name, quickReplies, profile?.address),
        ],
      ),
    );
  }

  Widget _buildHeader(
    CounterlineColorTokens colors,
    Conversation conv,
    String name,
    bool verified,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final subtitle = conv.handledByUserId != null
        ? l10n.chatSubtitleClaimed
        : l10n.chatSubtitleOpen;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: widget.isDesktop ? AppSpacing.xl : AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest.withValues(alpha: 0.92),
        border: Border(bottom: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6))),
      ),
      child: Row(
        children: [
          if (widget.onBack != null) ...[
            Tooltip(
              message: l10n.backLabel,
              child: Semantics(
                button: true,
                label: l10n.backLabel,
                child: InkWell(
                  key: const Key('chat-back-btn'),
                  onTap: widget.onBack,
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: RotatedBox(
                        quarterTurns: 2,
                        child: CounterlineIcon(
                          CounterlineIcons.chevronRight,
                          size: 20,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.surfaceVariant,
              shape: BoxShape.circle,
              border: Border.all(color: colors.primary.withValues(alpha: 0.2)),
            ),
            alignment: Alignment.center,
            child: Text(
              _initials(name),
              style: AppTypography.labelLg.copyWith(color: colors.primary),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: (widget.isDesktop ? AppTypography.headlineMd : AppTypography.titleMd)
                          .copyWith(color: colors.onSurface),
                    ),
                    AppVerificationBadge(
                      verified: verified,
                      label: verified ? l10n.visitorContactOnFile : l10n.visitorNoContact,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (widget.showContextButton) ...[
            Tooltip(
              message: l10n.chatContextButtonLabel,
              child: Semantics(
                button: true,
                label: l10n.chatContextButtonLabel,
                child: InkWell(
                  key: const Key('chat-context-btn'),
                  onTap: () => _openContextSheet(context, conv),
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerLow,
                          shape: BoxShape.circle,
                          border: Border.all(color: colors.outlineVariant),
                        ),
                        child: Center(
                          child: CounterlineIcon(
                            CounterlineIcons.info,
                            size: 18,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          if (widget.isDesktop)
            FilledButton.icon(
              key: const Key('chat-voice-call-btn'),
              onPressed: widget.onStartVoiceCall,
              style: FilledButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                shape: const StadiumBorder(),
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                textStyle: AppTypography.labelLg,
              ),
              icon: CounterlineIcon(CounterlineIcons.phone, size: 16, color: colors.onPrimary),
              label: Text(l10n.chatVoiceCall),
            )
          else
            Tooltip(
              message: l10n.chatVoiceCall,
              child: Semantics(
                button: true,
                label: l10n.chatVoiceCall,
                child: InkWell(
                  key: const Key('chat-voice-call-btn'),
                  onTap: widget.onStartVoiceCall,
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle),
                        child: Center(
                          child: CounterlineIcon(
                            CounterlineIcons.phone,
                            size: 18,
                            color: colors.onPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMessageStream(CounterlineColorTokens colors, List<ChatMessage> messages) {
    final l10n = AppLocalizations.of(context)!;
    final use24Hour = counterlineUses24Hour(Localizations.localeOf(context));
    if (messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: AppEmptyState(
            counterlineIcon: CounterlineIcons.activeChat,
            title: l10n.chatNoMessagesTitle,
            message: l10n.chatNoMessagesBody,
          ),
        ),
      );
    }

    final firstTime = formatCounterlineChatStamp(
      messages.first.createdAt,
      l10n,
      use24Hour: use24Hour,
    );

    return ListView.builder(
      controller: _scroll,
      padding: EdgeInsets.symmetric(
        horizontal: widget.isDesktop ? AppSpacing.xl : AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      itemCount: messages.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Center(
            child: Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.lg),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceContainer.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(AppRadii.full),
                border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
              ),
              child: Text(
                firstTime,
                style: AppTypography.monoMd.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          );
        }

        final msg = messages[index - 1];
        final isStaff = msg.sender == 'team';
        final timeText = msg.createdAt != null
            ? formatCounterlineClock(msg.createdAt!, use24Hour: use24Hour)
            : l10n.timeJustNow;

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: isStaff ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: widget.isDesktop ? 380 : 300),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  decoration: isStaff
                      ? BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [colors.primary, colors.primaryContainer],
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(AppRadii.xl),
                            topRight: Radius.circular(AppRadii.xl),
                            bottomLeft: Radius.circular(AppRadii.xl),
                            bottomRight: Radius.circular(AppRadii.sm),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: colors.primary.withValues(alpha: 0.16),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        )
                      : BoxDecoration(
                          color: colors.surfaceContainerLowest,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(AppRadii.xl),
                            topRight: Radius.circular(AppRadii.xl),
                            bottomRight: Radius.circular(AppRadii.xl),
                            bottomLeft: Radius.circular(AppRadii.sm),
                          ),
                          border: Border.all(color: colors.outlineVariant),
                          boxShadow: [
                            BoxShadow(
                              color: colors.onSurface.withValues(alpha: 0.06),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (msg.attachments.isNotEmpty) ...[
                        ChatAttachmentList(
                          attachments: msg.attachments,
                          foreground: isStaff ? colors.onPrimary : colors.onSurface,
                          onDarkBubble: isStaff,
                        ),
                        if (msg.body.isNotEmpty) const SizedBox(height: 6),
                      ],
                      if (msg.body.isNotEmpty || msg.attachments.isEmpty)
                        Text(
                          msg.body,
                          style: AppTypography.bodyMd.copyWith(
                            color: isStaff ? colors.onPrimary : colors.onSurface,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Text(
                  timeText,
                  style: AppTypography.monoMd.copyWith(color: colors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSendErrorBar(CounterlineColorTokens colors) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
      color: colors.errorContainer,
      child: Row(
        children: [
          Expanded(
            child: Text(
              _sendError!,
              style: AppTypography.bodySm.copyWith(color: colors.onErrorContainer),
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _sendError = null),
            child: Text(
              l10n.chatDismiss,
              style: AppTypography.labelMd.copyWith(color: colors.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComposer(
    CounterlineColorTokens colors,
    Conversation conv,
    String visitorName,
    List<QuickReply> quickReplies,
    String? shopAddress,
  ) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest.withValues(alpha: 0.95),
        border: Border(top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: widget.isDesktop ? AppSpacing.xl : AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Tooltip(
                  message: l10n.addAttachment,
                  child: Semantics(
                    button: true,
                    label: l10n.addAttachment,
                    child: InkWell(
                      key: const Key('toggle-attachment-sheet-btn'),
                      onTap: () => setState(() => _sheetOpen = !_sheetOpen),
                      borderRadius: BorderRadius.circular(AppRadii.full),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: colors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: AnimatedRotation(
                                duration: AppMotion.stateChange,
                                turns: _sheetOpen ? 0.125 : 0,
                                child: CounterlineIcon(
                                  CounterlineIcons.plus,
                                  size: 20,
                                  color: colors.onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(AppRadii.full),
                      border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
                    ),
                    padding: const EdgeInsets.only(left: AppSpacing.lg, right: AppSpacing.xs),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: const Key('composer'),
                            controller: _composer,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendText(conv, _composer.text),
                            style: AppTypography.bodyMd.copyWith(color: colors.onSurface),
                            decoration: InputDecoration(
                              hintText: l10n.chatComposerHint(visitorName),
                              hintStyle: AppTypography.bodyMd.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.chatMicLabel,
                          onPressed: () {},
                          icon: CounterlineIcon(
                            CounterlineIcons.mic,
                            size: 16,
                            color: colors.primary,
                          ),
                          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Tooltip(
                  message: l10n.chatSendLabel,
                  child: Semantics(
                    button: true,
                    label: l10n.chatSendLabel,
                    child: InkWell(
                      key: const Key('send'),
                      onTap: _sending ? null : () => _sendText(conv, _composer.text),
                      borderRadius: BorderRadius.circular(AppRadii.full),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: colors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: _sending
                                  ? SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: colors.onPrimary,
                                      ),
                                    )
                                  : CounterlineIcon(
                                      CounterlineIcons.send,
                                      size: 16,
                                      color: colors.onPrimary,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_sheetOpen) _buildAttachmentSheet(colors, conv, quickReplies, shopAddress),
        ],
      ),
    );
  }

  Widget _buildAttachmentSheet(
    CounterlineColorTokens colors,
    Conversation conv,
    List<QuickReply> quickReplies,
    String? shopAddress,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final address = shopAddress?.trim() ?? '';
    final hasAddress = address.isNotEmpty;
    return Container(
      key: const Key('attachment-sheet'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border(top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              decoration: BoxDecoration(
                color: colors.outlineVariant.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(AppRadii.full),
              ),
            ),
          ),
          Row(
            children: [
              _SheetTile(
                label: l10n.attachmentCameraLabel,
                icon: CounterlineIcons.photo,
                tintBg: colors.primary.withValues(alpha: 0.1),
                tintFg: colors.primary,
                colors: colors,
                onTap: () => _sendText(conv, l10n.attachCameraMessage),
              ),
              const SizedBox(width: AppSpacing.sm),
              _SheetTile(
                label: l10n.attachmentGalleryLabel,
                icon: CounterlineIcons.photo,
                tintBg: colors.primary.withValues(alpha: 0.1),
                tintFg: colors.primary,
                colors: colors,
                onTap: () => _sendText(conv, l10n.attachGalleryMessage),
              ),
              const SizedBox(width: AppSpacing.sm),
              _SheetTile(
                label: l10n.attachmentDocumentLabel,
                icon: CounterlineIcons.publish,
                tintBg: colors.surfaceVariant,
                tintFg: colors.primary,
                colors: colors,
                onTap: () => _sendText(conv, l10n.attachDocumentMessage),
              ),
              const SizedBox(width: AppSpacing.sm),
              _SheetTile(
                key: const Key('send-location-btn'),
                label: l10n.sendLocation,
                icon: CounterlineIcons.store,
                tintBg: colors.primary.withValues(alpha: 0.1),
                tintFg: colors.primary,
                colors: colors,
                enabled: hasAddress,
                onTap: hasAddress ? () => _sendText(conv, l10n.sendLocationMessage(address)) : null,
              ),
            ],
          ),
          if (quickReplies.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.quickAnswers,
              style: AppTypography.labelMd.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final qr in quickReplies)
                  ActionChip(
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    label: Text(qr.label, style: AppTypography.labelMd),
                    onPressed: () => _sendText(conv, qr.body),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _openContextSheet(BuildContext context, Conversation conv) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.counterlineColors.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (_, controller) => VisitorContextPanel(
          key: const Key('visitor-context-sheet'),
          businessId: widget.businessId,
          conversation: conv,
          inSheet: true,
          scrollController: controller,
        ),
      ),
    );
  }

  Future<void> _sendText(Conversation conv, String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _sending) return;
    final l10n = AppLocalizations.of(context)!;
    final repo = ref.read(chatRepositoryProvider);
    final uid = ref.read(authUidProvider);

    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
      await repo.sendTeamMessage(
        conversationId: conv.id,
        businessId: widget.businessId,
        senderUserId: uid,
        body: text,
      );
      _composer.clear();
      if (_sheetOpen && mounted) {
        setState(() => _sheetOpen = false);
      }
      ref.invalidate(threadProvider((businessId: widget.businessId, conversationId: conv.id)));
      ref.invalidate(conversationsProvider(widget.businessId));
    } catch (e) {
      if (mounted) {
        setState(() => _sendError = l10n.chatSendFailed);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }
}

class _SheetTile extends StatelessWidget {
  const _SheetTile({
    super.key,
    required this.label,
    required this.icon,
    required this.tintBg,
    required this.tintFg,
    required this.colors,
    this.onTap,
    this.enabled = true,
  });

  final String label;
  final CounterlineIconName icon;
  final Color tintBg;
  final Color tintFg;
  final CounterlineColorTokens colors;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        child: Tooltip(
          message: label,
          child: Opacity(
            opacity: enabled ? 1 : 0.45,
            child: InkWell(
              onTap: enabled ? onTap : null,
              borderRadius: BorderRadius.circular(AppRadii.xl),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppRadii.xl),
                  border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
                ),
                child: Center(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: tintBg,
                      borderRadius: BorderRadius.circular(AppRadii.xl),
                    ),
                    child: Center(child: CounterlineIcon(icon, size: 20, color: tintFg)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Desktop 3rd-pane visitor dossier, shared location & shared media panel.
class VisitorContextPanel extends ConsumerWidget {
  const VisitorContextPanel({
    super.key,
    required this.businessId,
    required this.conversation,
    this.inSheet = false,
    this.scrollController,
  });

  final String businessId;
  final Conversation? conversation;
  final bool inSheet;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.counterlineColors;
    final l10n = AppLocalizations.of(context)!;
    final conv = conversation;
    final profile = ref.watch(profileProvider(businessId)).valueOrNull;

    return Container(
      width: inSheet ? double.infinity : 300,
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: inSheet
            ? null
            : Border(left: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.85))),
      ),
      child: conv == null
          ? const SizedBox.shrink()
          : ListView(
              controller: scrollController,
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                _buildDossierCard(colors, conv, l10n),
                const SizedBox(height: AppSpacing.lg),
                _buildSharedLocationCard(colors, profile?.name, profile?.address, l10n),
                const SizedBox(height: AppSpacing.lg),
                _buildSharedMediaCard(colors, l10n),
              ],
            ),
    );
  }

  Widget _buildDossierCard(
    CounterlineColorTokens colors,
    Conversation conv,
    AppLocalizations l10n,
  ) {
    final name = conv.visitorName?.trim().isNotEmpty == true
        ? conv.visitorName!.trim()
        : l10n.visitorFallbackName;
    final verified = conv.visitorContact != null && conv.visitorContact!.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: colors.onSurface.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: colors.surfaceVariant,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.primary.withValues(alpha: 0.25)),
                ),
                alignment: Alignment.center,
                child: Text(
                  _initials(name),
                  style: AppTypography.titleMd.copyWith(color: colors.primary),
                ),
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
                      style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      verified ? l10n.visitorContactOnFile : l10n.visitorNoContact,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppVerificationBadge(
                      verified: verified,
                      label: verified ? l10n.visitorContactOnFile : l10n.visitorNoContact,
                      compact: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: colors.outlineVariant.withValues(alpha: 0.7)),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.dossierChatStatusLabel,
                        style: AppTypography.labelMd.copyWith(color: colors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        conv.status == 'open'
                            ? l10n.conversationStatusActive
                            : l10n.conversationStatusResolved,
                        style: AppTypography.labelMd.copyWith(color: colors.primary),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.dossierChannelLabel,
                        style: AppTypography.labelMd.copyWith(color: colors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.dossierChannelUnknown,
                        style: AppTypography.labelMd.copyWith(color: colors.onSurface),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSharedLocationCard(
    CounterlineColorTokens colors,
    String? shopName,
    String? address,
    AppLocalizations l10n,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(label: l10n.sharedLocationTitle),
        const SizedBox(height: AppSpacing.sm),
        Container(
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadii.xl),
            border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.85)),
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (address?.trim().isNotEmpty ?? false)
                          ? address!.trim()
                          : l10n.locationUnavailable,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMd.copyWith(color: colors.onSurface),
                    ),
                    Text(
                      (shopName?.trim().isNotEmpty ?? false)
                          ? shopName!.trim()
                          : l10n.unknownBusiness,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: colors.surfaceVariant, shape: BoxShape.circle),
                child: Center(
                  child: CounterlineIcon(CounterlineIcons.store, size: 16, color: colors.primary),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSharedMediaCard(CounterlineColorTokens colors, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(
          label: l10n.sharedMediaTitle,
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
            decoration: BoxDecoration(
              color: colors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppRadii.full),
            ),
            child: Text('0', style: AppTypography.monoMd.copyWith(color: colors.primary)),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadii.xl),
            border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.85)),
          ),
          child: Text(
            l10n.dossierSharedMediaBody,
            style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}
