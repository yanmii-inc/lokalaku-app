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

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

String _formatTime(DateTime dt) {
  final local = dt.toLocal();
  final h = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final m = local.minute.toString().padLeft(2, '0');
  final ampm = local.hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $ampm';
}

class ActiveChatView extends ConsumerStatefulWidget {
  const ActiveChatView({
    super.key,
    required this.businessId,
    required this.conversation,
    this.onBack,
    this.onStartVoiceCall,
    this.isDesktop = false,
  });

  final String businessId;
  final Conversation? conversation;
  final VoidCallback? onBack;
  final VoidCallback? onStartVoiceCall;
  final bool isDesktop;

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
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: AppEmptyState(
              counterlineIcon: CounterlineIcons.activeChat,
              title: 'Select a visitor',
              message: 'Choose a visitor from the waiting line to reply.',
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

    final name = conv.visitorName?.trim().isNotEmpty == true ? conv.visitorName!.trim() : 'Visitor';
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
                    title: 'Could not load messages',
                    message: 'Tap retry to reload this conversation.',
                    action: AppPrimaryButton(
                      label: 'Retry',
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
    final subtitle = conv.handledByUserId != null
        ? 'Active counter chat · Claimed'
        : 'Active counter chat · Local visitor';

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
            InkWell(
              key: const Key('chat-back-btn'),
              onTap: widget.onBack,
              borderRadius: BorderRadius.circular(AppRadii.full),
              child: Padding(
                padding: const EdgeInsets.all(6),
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
                      label: verified ? 'Verified' : 'Unverified',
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
          if (widget.isDesktop)
            FilledButton.icon(
              key: const Key('chat-voice-call-btn'),
              onPressed: widget.onStartVoiceCall,
              style: FilledButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                textStyle: AppTypography.labelLg,
              ),
              icon: CounterlineIcon(CounterlineIcons.phone, size: 16, color: colors.onPrimary),
              label: const Text('Voice Call'),
            )
          else
            InkWell(
              key: const Key('chat-voice-call-btn'),
              onTap: widget.onStartVoiceCall,
              borderRadius: BorderRadius.circular(AppRadii.full),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle),
                child: Center(
                  child: CounterlineIcon(CounterlineIcons.phone, size: 18, color: colors.onPrimary),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMessageStream(CounterlineColorTokens colors, List<ChatMessage> messages) {
    if (messages.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: AppEmptyState(
            counterlineIcon: CounterlineIcons.activeChat,
            title: 'No messages yet',
            message: 'Send a reply below to start helping this visitor.',
          ),
        ),
      );
    }

    final firstTime = messages.first.createdAt != null
        ? 'Today · ${_formatTime(messages.first.createdAt!)}'
        : 'Today';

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
        final timeText = msg.createdAt != null ? _formatTime(msg.createdAt!) : 'Just now';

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
                          border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
                          boxShadow: [
                            BoxShadow(
                              color: colors.onSurface.withValues(alpha: 0.04),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                  child: Text(
                    msg.body,
                    style: AppTypography.bodyMd.copyWith(
                      color: isStaff ? colors.onPrimary : colors.onSurface,
                    ),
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
              'Dismiss',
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
                InkWell(
                  key: const Key('toggle-attachment-sheet-btn'),
                  onTap: () => setState(() => _sheetOpen = !_sheetOpen),
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle),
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
                              hintText: 'Message $visitorName...',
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
                          onPressed: () {},
                          icon: CounterlineIcon(
                            CounterlineIcons.mic,
                            size: 16,
                            color: colors.primary,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                InkWell(
                  key: const Key('send'),
                  onTap: _sending ? null : () => _sendText(conv, _composer.text),
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle),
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
                icon: CounterlineIcons.photo,
                tintBg: colors.primary.withValues(alpha: 0.1),
                tintFg: colors.primary,
                colors: colors,
                onTap: () => _sendText(conv, 'Attached: Camera photo'),
              ),
              const SizedBox(width: AppSpacing.sm),
              _SheetTile(
                icon: CounterlineIcons.photo,
                tintBg: colors.secondaryContainer,
                tintFg: colors.onSecondaryContainer,
                colors: colors,
                onTap: () => _sendText(conv, 'Attached: Gallery media'),
              ),
              const SizedBox(width: AppSpacing.sm),
              _SheetTile(
                icon: CounterlineIcons.publish,
                tintBg: colors.surfaceVariant,
                tintFg: colors.primary,
                colors: colors,
                onTap: () => _sendText(conv, 'Attached: Document file'),
              ),
              const SizedBox(width: AppSpacing.sm),
              _SheetTile(
                key: const Key('send-location-btn'),
                icon: CounterlineIcons.store,
                tintBg: colors.primary.withValues(alpha: 0.1),
                tintFg: colors.primary,
                colors: colors,
                onTap: () =>
                    _sendText(conv, 'Location: ${shopAddress ?? "412 Cedar St, Downtown"}'),
              ),
            ],
          ),
          if (quickReplies.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Quick answers',
              style: AppTypography.labelMd.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final qr in quickReplies)
                  ActionChip(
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

  Future<void> _sendText(Conversation conv, String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _sending) return;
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
        setState(() => _sendError = 'Failed to send message. Please retry.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }
}

class _SheetTile extends StatelessWidget {
  const _SheetTile({
    super.key,
    required this.icon,
    required this.tintBg,
    required this.tintFg,
    required this.colors,
    required this.onTap,
  });

  final CounterlineIconName icon;
  final Color tintBg;
  final Color tintFg;
  final CounterlineColorTokens colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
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
    );
  }
}

/// Desktop 3rd-pane visitor dossier, shared location & shared media panel.
class VisitorContextPanel extends ConsumerWidget {
  const VisitorContextPanel({super.key, required this.businessId, required this.conversation});

  final String businessId;
  final Conversation? conversation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.counterlineColors;
    final conv = conversation;
    final profile = ref.watch(profileProvider(businessId)).valueOrNull;

    return Container(
      width: 300,
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border(left: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6))),
      ),
      child: conv == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                _buildDossierCard(colors, conv),
                const SizedBox(height: AppSpacing.lg),
                _buildSharedLocationCard(colors, profile?.name, profile?.address),
                const SizedBox(height: AppSpacing.lg),
                _buildSharedMediaCard(colors),
              ],
            ),
    );
  }

  Widget _buildDossierCard(CounterlineColorTokens colors, Conversation conv) {
    final name = conv.visitorName?.trim().isNotEmpty == true ? conv.visitorName!.trim() : 'Visitor';
    final verified = conv.visitorContact != null && conv.visitorContact!.trim().isNotEmpty;
    final timeStr = conv.createdAt != null ? _formatTime(conv.createdAt!) : '10:36 AM';

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            height: 56,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [colors.primary, colors.primaryContainer]),
            ),
            padding: const EdgeInsets.all(AppSpacing.md),
            alignment: Alignment.topRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
              decoration: BoxDecoration(
                color: colors.primaryContainer.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(AppRadii.full),
                border: Border.all(color: colors.onPrimary.withValues(alpha: 0.2)),
              ),
              child: Text(timeStr, style: AppTypography.monoMd.copyWith(color: colors.onPrimary)),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -32),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: colors.surfaceVariant,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.surfaceContainerLowest, width: 4),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _initials(name),
                      style: AppTypography.headlineMd.copyWith(color: colors.primary),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
                  ),
                  Text(
                    verified ? 'Verified · Local visitor' : 'Local visitor · Inquiry',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppVerificationBadge(
                    verified: verified,
                    label: verified ? 'Verified Visitor' : 'Unverified Visitor',
                    compact: true,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Divider(height: 1, color: colors.outlineVariant.withValues(alpha: 0.5)),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerLow.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(AppRadii.md),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Chat Status',
                                style: AppTypography.labelSm.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Active Chat',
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
                            color: colors.surfaceContainerLow.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(AppRadii.md),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Channel',
                                style: AppTypography.labelSm.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Web Chat',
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
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSharedLocationCard(
    CounterlineColorTokens colors,
    String? shopName,
    String? address,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Shared Location',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleMd.copyWith(color: colors.onSurface),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text('0.3 mi', style: AppTypography.monoMd.copyWith(color: colors.primary)),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadii.xl),
            border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      address ?? '412 Cedar St',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMd.copyWith(color: colors.onSurface),
                    ),
                    Text(
                      shopName ?? 'Near Cedar St. Optical',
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

  Widget _buildSharedMediaCard(CounterlineColorTokens colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Shared Media',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleMd.copyWith(color: colors.onSurface),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
              decoration: BoxDecoration(
                color: colors.surfaceVariant,
                borderRadius: BorderRadius.circular(AppRadii.full),
              ),
              child: Text('0', style: AppTypography.monoMd.copyWith(color: colors.primary)),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadii.xl),
            border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
          ),
          child: Text(
            'Photos and files shared in chat appear here.',
            style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}
