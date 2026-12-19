// Responsive Counterline workspace shell (TASK-MOB-045) matching the
// light-navbar mobile and desktop mockups in docs/design/demo-ui/mockup/.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app.dart';
import '../auth/auth_providers.dart';
import '../auth/membership_loader.dart';
import '../data/call_log_models.dart';
import '../data/account_repository.dart';
import '../data/callback_repository.dart';
import '../data/chat_models.dart';
import '../data/chat_repository.dart';
import '../data/notification_repository.dart';
import '../data/profile_repository.dart';
import '../data/team_repository.dart';
import '../demo/demo_mode.dart';
import '../design_system/design_system.dart';
import '../features/calls/on_call_screen.dart';
import '../features/calls/voice_call_controller.dart';
import '../features/generation/generation_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/publish/publish_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shop/shop_components.dart';
import '../features/shop/shop_workspace.dart';
import '../l10n/app_localizations.dart';
import 'active_chat_view.dart';
import 'calls_view.dart';
import 'customers_screen.dart';
import 'feed_view.dart';
import 'notification_health_screen.dart';
import 'photos_screen.dart';
import 'profile_editor_screen.dart';
import 'team_screen.dart';
import 'waiting_line_view.dart';

export 'on_duty_toggle.dart';

final waitingLineCountProvider = FutureProvider.autoDispose.family<int, String>((
  ref,
  businessId,
) async {
  try {
    final convs = await ref.watch(conversationsProvider(businessId).future);
    return convs.where((c) => c.status == 'open' && c.unanswered).length;
  } catch (_) {
    return 0;
  }
});

enum _CounterlineTab { chats, calls, customers, feed, shop }

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, required this.active});

  final ActiveMembership active;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const double _desktopBreakpoint = 840;
  static const double _contextPaneBreakpoint = 1100;

  _CounterlineTab _tab = _CounterlineTab.chats;
  Conversation? _selectedConversation;
  ShopSection _shopSection = ShopSection.presence;
  ShopSection _shopLastMain = ShopSection.presence;

  void _selectTab(_CounterlineTab next) => setState(() {
    _tab = next;
    if (next == _CounterlineTab.shop) {
      _shopSection = ShopSection.presence;
      _shopLastMain = ShopSection.presence;
    }
  });

  void _setShopSection(ShopSection next) => setState(() {
    if (next == ShopSection.account) {
      if (_shopSection != ShopSection.account) {
        _shopLastMain = _shopSection == ShopSection.staffs
            ? ShopSection.staffs
            : ShopSection.presence;
      }
    } else {
      _shopLastMain = next;
    }
    _shopSection = next;
  });

  void _openShopAccount() => setState(() {
    if (_tab != _CounterlineTab.shop) {
      _shopLastMain = ShopSection.presence;
    } else if (_shopSection != ShopSection.account) {
      _shopLastMain = _shopSection == ShopSection.staffs
          ? ShopSection.staffs
          : ShopSection.presence;
    }
    _tab = _CounterlineTab.shop;
    _shopSection = ShopSection.account;
  });

  Widget _buildShop() => ShopWorkspace(
    businessId: _businessId,
    isOwner: _isOwner,
    section: _shopSection,
    accountBackSection: _shopLastMain,
    onSectionChanged: _setShopSection,
    tools: _ShopToolsPanel(businessId: _businessId, isOwner: _isOwner),
  );

  bool _canPopInShell(bool isDesktop) =>
      (!isDesktop && _tab == _CounterlineTab.chats && _selectedConversation != null) ||
      _tab != _CounterlineTab.chats;

  void _handleInShellBack(bool isDesktop) {
    if (!isDesktop && _tab == _CounterlineTab.chats && _selectedConversation != null) {
      setState(() => _selectedConversation = null);
      return;
    }
    if (_tab != _CounterlineTab.chats) {
      _selectTab(_CounterlineTab.chats);
    }
  }

  String get _businessId => widget.active.businessId;
  bool get _isOwner => widget.active.role == 'owner';

  @override
  Widget build(BuildContext context) {
    final colors = context.counterlineColors;
    final l10n = AppLocalizations.of(context)!;
    final waitingCount = ref.watch(waitingLineCountProvider(_businessId)).valueOrNull ?? 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= _desktopBreakpoint;
        final showContextPane = constraints.maxWidth >= _contextPaneBreakpoint;
        // Active Chat is a leaf detail on mobile: hide the bottom nav so the
        // composer and thread get the full height without stacked bars.
        final isMobileChatDetail =
            !isDesktop && _tab == _CounterlineTab.chats && _selectedConversation != null;
        return PopScope(
          canPop: !_canPopInShell(isDesktop),
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _handleInShellBack(isDesktop);
          },
          child: Scaffold(
            key: Key(isDesktop ? 'home-shell-desktop' : 'home-shell-mobile'),
            backgroundColor: colors.background,
            body: SafeArea(
              child: Column(
                children: [
                  _healthWarning(context, ref, l10n, _businessId),
                  Expanded(
                    child: isDesktop
                        ? _buildDesktop(colors, waitingCount, showContextPane)
                        : _buildMobile(colors, waitingCount),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: isDesktop || isMobileChatDetail
                ? null
                : _buildMobileBottomNav(colors, waitingCount),
          ),
        );
      },
    );
  }

  // ===== Mobile (< 840dp) =====

  String _callbackTopic(Callback cb, AppLocalizations l10n) {
    final note = cb.note?.trim() ?? '';
    return note.isEmpty ? l10n.incomingVoiceCallTopic : note;
  }

  Widget _buildMobile(CounterlineColorTokens colors, int waitingCount) {
    final l10n = AppLocalizations.of(context)!;
    return switch (_tab) {
      _CounterlineTab.chats =>
        _selectedConversation != null
            ? ActiveChatView(
                businessId: _businessId,
                conversation: _selectedConversation,
                showContextButton: true,
                onBack: () => setState(() => _selectedConversation = null),
                onStartVoiceCall: () => _openOnCall(
                  visitorName: _selectedConversation?.visitorName ?? l10n.visitorFallbackName,
                  topic: l10n.callTopicActiveCounter,
                  verified: _selectedConversation?.visitorContact?.isNotEmpty == true,
                ),
              )
            : WaitingLineView(
                businessId: _businessId,
                activeConversationId: _selectedConversation?.id,
                onSelectConversation: (c) => setState(() => _selectedConversation = c),
                onAcceptCall: (cb) => _openOnCall(
                  visitorName: cb.name,
                  topic: _callbackTopic(cb, l10n),
                  verified: cb.phone.trim().isNotEmpty,
                ),
              ),
      _CounterlineTab.calls => CallsView(
        businessId: _businessId,
        onOpenOnCall: _openCallForEntry,
        onOpenChat: _openChatForEntry,
      ),
      _CounterlineTab.customers => CustomersDirectory(
        businessId: _businessId,
        onOpenConversation: (c) => setState(() {
          _selectedConversation = c;
          _tab = _CounterlineTab.chats;
        }),
      ),
      _CounterlineTab.feed => FeedView(businessId: _businessId),
      _CounterlineTab.shop => _buildShop(),
    };
  }

  Widget _buildMobileBottomNav(CounterlineColorTokens colors, int waitingCount) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      key: const Key('shell-bottom-nav'),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest.withValues(alpha: 0.95),
        border: Border(top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6))),
        boxShadow: [
          BoxShadow(
            color: colors.onSurface.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
          child: Row(
            children: [
              _MobileNavButton(
                key: const Key('shell-nav-chats'),
                icon: CounterlineIcons.activeChat,
                label: l10n.navChats,
                selected: _tab == _CounterlineTab.chats,
                badgeCount: waitingCount,
                colors: colors,
                onTap: () => _selectTab(_CounterlineTab.chats),
              ),
              const SizedBox(width: AppSpacing.xs),
              _MobileNavButton(
                key: const Key('shell-nav-calls'),
                icon: CounterlineIcons.phone,
                label: l10n.callsTitle,
                selected: _tab == _CounterlineTab.calls,
                colors: colors,
                onTap: () => _selectTab(_CounterlineTab.calls),
              ),
              const SizedBox(width: AppSpacing.xs),
              _MobileNavButton(
                key: const Key('shell-nav-customers'),
                icon: CounterlineIcons.customers,
                label: l10n.navCustomers,
                selected: _tab == _CounterlineTab.customers,
                colors: colors,
                onTap: () => _selectTab(_CounterlineTab.customers),
              ),
              if (_isOwner) ...[
                const SizedBox(width: AppSpacing.xs),
                _MobileNavButton(
                  key: const Key('shell-nav-feed'),
                  icon: CounterlineIcons.feed,
                  label: l10n.feedShopTitle,
                  selected: _tab == _CounterlineTab.feed,
                  colors: colors,
                  onTap: () => _selectTab(_CounterlineTab.feed),
                ),
              ],
              const SizedBox(width: AppSpacing.xs),
              _MobileNavButton(
                key: const Key('shell-nav-shop'),
                icon: CounterlineIcons.store,
                label: l10n.navShop,
                selected: _tab == _CounterlineTab.shop,
                colors: colors,
                onTap: () => _selectTab(_CounterlineTab.shop),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===== Desktop (>= 840dp) =====

  Widget _buildDesktop(CounterlineColorTokens colors, int waitingCount, bool showContextPane) {
    final convs =
        ref.watch(conversationsProvider(_businessId)).valueOrNull ?? const <Conversation>[];
    final effectiveSelected = _selectedConversation ?? (convs.isNotEmpty ? convs.first : null);
    final l10n = AppLocalizations.of(context)!;

    return Row(
      children: [
        _buildDesktopRail(colors, waitingCount),
        Expanded(
          child: switch (_tab) {
            _CounterlineTab.chats => Row(
              children: [
                SizedBox(
                  width: 340,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border(
                        right: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6)),
                      ),
                    ),
                    child: WaitingLineView(
                      businessId: _businessId,
                      compact: true,
                      activeConversationId: effectiveSelected?.id,
                      onSelectConversation: (c) => setState(() => _selectedConversation = c),
                      onAcceptCall: (cb) => _openOnCall(
                        visitorName: cb.name,
                        topic: _callbackTopic(cb, l10n),
                        verified: cb.phone.trim().isNotEmpty,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ActiveChatView(
                    businessId: _businessId,
                    isDesktop: true,
                    showContextButton: !showContextPane,
                    conversation: effectiveSelected,
                    onStartVoiceCall: () => _openOnCall(
                      visitorName: effectiveSelected?.visitorName ?? l10n.visitorFallbackName,
                      topic: l10n.callTopicActiveCounter,
                      verified: effectiveSelected?.visitorContact?.isNotEmpty == true,
                    ),
                  ),
                ),
                if (showContextPane)
                  VisitorContextPanel(businessId: _businessId, conversation: effectiveSelected),
              ],
            ),
            _CounterlineTab.calls => CallsView(
              businessId: _businessId,
              onOpenOnCall: _openCallForEntry,
              onOpenChat: _openChatForEntry,
            ),
            _CounterlineTab.customers => CustomersDirectory(
              businessId: _businessId,
              onOpenConversation: (c) => setState(() {
                _selectedConversation = c;
                _tab = _CounterlineTab.chats;
              }),
            ),
            _CounterlineTab.feed => FeedView(businessId: _businessId),
            _CounterlineTab.shop => _buildShop(),
          },
        ),
      ],
    );
  }

  Widget _buildDesktopRail(CounterlineColorTokens colors, int waitingCount) {
    final l10n = AppLocalizations.of(context)!;
    final profileName = ref.watch(profileProvider(_businessId)).valueOrNull?.name.trim() ?? '';
    final brandLabel = profileName.isEmpty ? l10n.unknownBusiness : profileName;
    final roleLabel = _isOwner ? l10n.roleOwnerLabel : l10n.roleStaffLabel;
    return Container(
      key: const Key('shell-nav-rail'),
      width: 76,
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        border: Border(right: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6))),
      ),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            children: [
              Tooltip(
                message: '$brandLabel · $roleLabel',
                child: Semantics(
                  label: '$brandLabel · $roleLabel',
                  child: Container(
                    key: const Key('rail-brand-mark'),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                    ),
                    child: Center(
                      child: CounterlineIcon(
                        CounterlineIcons.brandMark,
                        size: 22,
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              _RailNavButton(
                key: const Key('rail-nav-chats'),
                icon: CounterlineIcons.activeChat,
                tooltip: l10n.navChats,
                selected: _tab == _CounterlineTab.chats,
                badgeCount: waitingCount,
                colors: colors,
                onTap: () => _selectTab(_CounterlineTab.chats),
              ),
              const SizedBox(height: AppSpacing.sm),
              _RailNavButton(
                key: const Key('rail-nav-calls'),
                icon: CounterlineIcons.phone,
                tooltip: l10n.callsTitle,
                selected: _tab == _CounterlineTab.calls,
                colors: colors,
                onTap: () => _selectTab(_CounterlineTab.calls),
              ),
              const SizedBox(height: AppSpacing.sm),
              _RailNavButton(
                key: const Key('rail-nav-customers'),
                icon: CounterlineIcons.customers,
                tooltip: l10n.navCustomers,
                selected: _tab == _CounterlineTab.customers,
                colors: colors,
                onTap: () => _selectTab(_CounterlineTab.customers),
              ),
              if (_isOwner) ...[
                const SizedBox(height: AppSpacing.sm),
                _RailNavButton(
                  key: const Key('rail-nav-feed'),
                  icon: CounterlineIcons.feed,
                  tooltip: l10n.feedShopTitle,
                  selected: _tab == _CounterlineTab.feed,
                  colors: colors,
                  onTap: () => _selectTab(_CounterlineTab.feed),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              _RailNavButton(
                key: const Key('rail-nav-shop'),
                icon: CounterlineIcons.store,
                tooltip: l10n.navShop,
                selected: _tab == _CounterlineTab.shop,
                colors: colors,
                onTap: () => _selectTab(_CounterlineTab.shop),
              ),
            ],
          ),
          Builder(
            builder: (context) {
              final accountName =
                  ref.watch(accountProfileProvider).valueOrNull?.displayName.trim() ?? '';
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_isOwner)
                    _RailNavButton(
                      key: const Key('rail-nav-settings'),
                      icon: CounterlineIcons.settings,
                      tooltip: l10n.settingsTitle,
                      selected: false,
                      colors: colors,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => SettingsScreen(businessId: _businessId)),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.xs),
                  _RailAccountAvatar(
                    initials: shopInitials(accountName.isNotEmpty ? accountName : roleLabel),
                    tooltip: l10n.shopAccountTitle,
                    colors: colors,
                    onTap: _openShopAccount,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  void _openCallForEntry(CallLogEntry entry) {
    final l10n = AppLocalizations.of(context)!;
    _openOnCall(
      visitorName: entry.name,
      topic: (entry.topic ?? '').trim().isNotEmpty
          ? entry.topic!.trim()
          : entry.missed
          ? l10n.callTopicMissed
          : l10n.callTopicCounter,
      verified: entry.verified,
    );
  }

  void _openChatForEntry(CallLogEntry entry) {
    final convs =
        ref.read(conversationsProvider(_businessId)).valueOrNull ?? const <Conversation>[];
    Conversation? match;
    for (final c in convs) {
      if (entry.visitorId != null && c.visitorId == entry.visitorId) {
        match = c;
        break;
      }
    }
    if (match == null) {
      final target = entry.name.trim().toLowerCase();
      for (final c in convs) {
        if ((c.visitorName ?? '').trim().toLowerCase() == target) {
          match = c;
          break;
        }
      }
    }
    setState(() {
      _selectedConversation = match;
      _tab = _CounterlineTab.chats;
    });
  }

  Future<void> _openOnCall({
    required String visitorName,
    required String topic,
    required bool verified,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    String rawName = '';
    try {
      rawName = (await ref.read(profileProvider(_businessId).future)).name.trim();
    } catch (_) {
      rawName = '';
    }
    if (!mounted) return;
    final businessName = rawName.isEmpty ? l10n.unknownBusiness : rawName;
    final controller = ref.read(voiceCallControllerProvider.notifier);
    controller.startIncoming(
      VoiceCallSession(
        id: 'call-${DateTime.now().millisecondsSinceEpoch}',
        businessId: _businessId,
        businessName: businessName,
        visitorId: 'vis-$visitorName',
        visitorName: visitorName,
        visitorVerified: verified,
        topic: topic,
      ),
    );
    controller.accept();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OnCallScreen(onOpenChat: () => Navigator.of(context).pop()),
      ),
    );
  }
}

class _MobileNavButton extends StatelessWidget {
  const _MobileNavButton({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.colors,
    required this.onTap,
    this.badgeCount = 0,
  });

  final CounterlineIconName icon;
  final String label;
  final bool selected;
  final CounterlineColorTokens colors;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppNavigationButton(
        icon: icon,
        label: label,
        selected: selected,
        layout: AppNavLayout.bar,
        badgeCount: badgeCount,
        badgeKey: badgeCount > 0 ? const Key('waiting-line-badge') : null,
        onTap: onTap,
      ),
    );
  }
}

class _RailNavButton extends StatelessWidget {
  const _RailNavButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.colors,
    required this.onTap,
    this.badgeCount = 0,
  });

  final CounterlineIconName icon;
  final String tooltip;
  final bool selected;
  final CounterlineColorTokens colors;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return AppNavigationButton(
      icon: icon,
      label: tooltip,
      selected: selected,
      layout: AppNavLayout.rail,
      badgeCount: badgeCount,
      badgeKey: badgeCount > 0 ? const Key('waiting-line-badge') : null,
      onTap: onTap,
    );
  }
}

class _RailAccountAvatar extends StatelessWidget {
  const _RailAccountAvatar({
    required this.initials,
    required this.tooltip,
    required this.colors,
    required this.onTap,
  });

  final String initials;
  final String tooltip;
  final CounterlineColorTokens colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: SizedBox(
          key: const Key('rail-account-avatar'),
          width: 48,
          height: 48,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Center(
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.surfaceVariant,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
                ),
                child: Text(
                  initials,
                  style: AppTypography.labelLg.copyWith(
                    color: scheme.primary,
                    fontFamily: AppTypography.displayFamily,
                    fontWeight: FontWeight.w600,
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

class _ShopToolsPanel extends ConsumerWidget {
  const _ShopToolsPanel({required this.businessId, required this.isOwner});

  final String businessId;
  final bool isOwner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final locale = ref.watch(localeProvider).value;
    final demoSession = ref.watch(demoSessionProvider);
    final rawName = ref.watch(profileProvider(businessId)).valueOrNull?.name.trim() ?? '';
    final businessName = rawName.isEmpty ? l10n.unknownBusiness : rawName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: AppSectionHeader(label: l10n.shopTools)),
            const SizedBox(width: AppSpacing.sm),
            _LanguageMenuButton(locale: locale, colors: colors),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        _HubSection(
          title: l10n.hubSectionCounter,
          colors: colors,
          rows: [
            _ShopRow(
              key: const Key('home-health'),
              icon: CounterlineIcons.bell,
              title: l10n.healthTitle,
              subtitle: l10n.hubHealthSubtitle,
              colors: colors,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => NotificationHealthScreen(businessId: businessId)),
              ),
            ),
          ],
        ),
        if (isOwner) ...[
          const SizedBox(height: AppSpacing.lg),
          _HubSection(
            title: l10n.hubSectionBusiness,
            colors: colors,
            rows: [
              _ShopRow(
                key: const Key('home-edit-profile'),
                icon: CounterlineIcons.store,
                title: l10n.profileTitle,
                subtitle: l10n.hubProfileSubtitle,
                colors: colors,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => ProfileEditorScreen(businessId: businessId)),
                ),
              ),
              _ShopRow(
                key: const Key('home-photos'),
                icon: CounterlineIcons.photo,
                title: l10n.photosTitle,
                subtitle: l10n.hubPhotosSubtitle,
                colors: colors,
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => PhotosScreen(businessId: businessId))),
              ),
              _ShopRow(
                key: const Key('home-generate'),
                icon: CounterlineIcons.sparkle,
                title: l10n.generateTitle,
                subtitle: l10n.hubGenerateSubtitle,
                colors: colors,
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => GenerationScreen(businessId: businessId))),
              ),
              _ShopRow(
                key: const Key('home-publish'),
                icon: CounterlineIcons.publish,
                title: l10n.publishTitle,
                subtitle: l10n.hubPublishSubtitle,
                colors: colors,
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => PublishScreen(businessId: businessId))),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _HubSection(
            title: l10n.hubSectionTeam,
            colors: colors,
            rows: [
              _ShopRow(
                key: const Key('home-team'),
                icon: CounterlineIcons.team,
                title: l10n.teamTitle,
                subtitle: l10n.hubTeamSubtitle,
                colors: colors,
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => TeamScreen(businessId: businessId))),
              ),
              _ShopRow(
                key: const Key('home-insights'),
                icon: CounterlineIcons.insights,
                title: l10n.insightsTitle,
                subtitle: l10n.hubInsightsSubtitle,
                colors: colors,
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => InsightsScreen(businessId: businessId))),
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        _HubSection(
          title: l10n.hubSectionAccount,
          colors: colors,
          rows: [
            if (isOwner)
              _ShopRow(
                key: const Key('home-settings'),
                icon: CounterlineIcons.settings,
                title: l10n.settingsTitle,
                subtitle: l10n.hubSettingsSubtitle,
                colors: colors,
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => SettingsScreen(businessId: businessId))),
              ),
            if (!isOwner)
              _ShopRow(
                key: const Key('home-leave'),
                icon: CounterlineIcons.logout,
                title: l10n.leaveBusiness,
                subtitle: l10n.hubLeaveSubtitle,
                colors: colors,
                onTap: () => _confirmLeave(context, ref, l10n, businessId),
              ),
            if (demoSession == null)
              _ShopRow(
                key: const Key('home-sign-out'),
                icon: CounterlineIcons.logout,
                title: l10n.signOut,
                subtitle: businessName,
                colors: colors,
                onTap: () => ref.read(authControllerProvider.notifier).signOut(),
              ),
          ],
        ),
        if (demoSession != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: AppSecondaryButton(
                  key: const Key('demo-reset'),
                  label: l10n.hubDemoReset,
                  onPressed: () => ref.read(demoSessionProvider.notifier).reset(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppSecondaryButton(
                  key: const Key('demo-exit'),
                  label: l10n.hubDemoExit,
                  onPressed: () => ref.read(demoSessionProvider.notifier).exit(),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _HubSection extends StatelessWidget {
  const _HubSection({required this.title, required this.colors, required this.rows});

  final String title;
  final CounterlineColorTokens colors;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: AppSectionHeader(label: title),
        ),
        AppTonalCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (int i = 0; i < rows.length; i++) ...[
                rows[i],
                if (i < rows.length - 1)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: colors.outlineVariant.withValues(alpha: 0.6),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _LanguageMenuButton extends ConsumerWidget {
  const _LanguageMenuButton({required this.locale, required this.colors});

  final Locale? locale;
  final CounterlineColorTokens colors;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final active = locale?.languageCode == 'en' ? 'en' : 'id';
    final activeName = active == 'en' ? l10n.languageEnglish : l10n.languageIndonesian;
    return PopupMenuButton<String>(
      key: const Key('language-menu-btn'),
      tooltip: l10n.languageMenuTooltip,
      initialValue: active,
      onSelected: (code) => ref.read(localeProvider.notifier).set(Locale(code)),
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          key: const Key('language-option-id'),
          value: 'id',
          child: _languageOption(context, label: l10n.languageIndonesian, selected: active == 'id'),
        ),
        PopupMenuItem<String>(
          key: const Key('language-option-en'),
          value: 'en',
          child: _languageOption(context, label: l10n.languageEnglish, selected: active == 'en'),
        ),
      ],
      child: Semantics(
        button: true,
        label: l10n.languageLabel,
        value: activeName,
        child: Container(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadii.full),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.languageLabel,
                style: AppTypography.labelMd.copyWith(color: colors.primary),
              ),
              const SizedBox(width: AppSpacing.xs),
              CounterlineIcon(CounterlineIcons.chevronDown, size: 16, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _languageOption(BuildContext context, {required String label, required bool selected}) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: ExcludeSemantics(
        child: Row(
          children: [
            SizedBox(
              width: 24,
              child: selected
                  ? CounterlineIcon(CounterlineIcons.check, size: 16, color: colors.primary)
                  : null,
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMd,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShopRow extends StatelessWidget {
  const _ShopRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.colors,
    required this.onTap,
  });

  final CounterlineIconName icon;
  final String title;
  final String subtitle;
  final CounterlineColorTokens colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colors.surfaceVariant,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  child: Center(child: CounterlineIcon(icon, size: 18, color: colors.primary)),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTypography.titleMd.copyWith(color: colors.onSurface)),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                CounterlineIcon(
                  CounterlineIcons.chevronRight,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _confirmLeave(
  BuildContext context,
  WidgetRef ref,
  AppLocalizations l10n,
  String businessId,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      key: const Key('leave-confirm-dialog'),
      title: Text(l10n.leaveConfirmTitle),
      content: Text(l10n.leaveConfirmBody),
      actions: [
        TextButton(
          key: const Key('leave-cancel'),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('leave-confirm-button'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.leaveConfirmButton),
        ),
      ],
    ),
  );
  if (ok != true) return;
  try {
    await ref.read(teamRepositoryProvider).leaveBusiness(businessId);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.error)));
    }
    return;
  }
  await ref.read(membershipControllerProvider.notifier).reload();
  if (!context.mounted) return;
  if (ref.read(membershipControllerProvider) is! MembershipsReady) {
    await ref.read(authControllerProvider.notifier).signOut();
  }
}

Widget _healthWarning(
  BuildContext context,
  WidgetRef ref,
  AppLocalizations l10n,
  String businessId,
) {
  final health = ref.watch(notificationHealthProvider(businessId));

  Widget banner({required Key key, required String message}) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
      child: Semantics(
        button: true,
        label: message,
        child: Material(
          key: key,
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(AppRadii.card),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.card),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => NotificationHealthScreen(businessId: businessId)),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    CounterlineIcon(
                      CounterlineIcons.bell,
                      color: scheme.onErrorContainer,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        message,
                        style: AppTypography.bodySm.copyWith(color: scheme.onErrorContainer),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    CounterlineIcon(
                      CounterlineIcons.chevronRight,
                      color: scheme.onErrorContainer,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  return health.when(
    loading: () => const SizedBox.shrink(),
    error: (_, __) => banner(key: const Key('home-health-error'), message: l10n.healthErrorBanner),
    data: (h) => (h.isUnknown || h.isHealthy)
        ? const SizedBox.shrink()
        : banner(key: const Key('home-health-warning'), message: l10n.healthWarning),
  );
}
