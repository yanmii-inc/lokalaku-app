// Responsive Counterline workspace shell (TASK-MOB-045) matching the
// light-navbar mobile and desktop mockups in docs/design/demo-ui/mockup/.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app.dart';
import '../auth/auth_providers.dart';
import '../auth/membership_loader.dart';
import '../data/call_log_models.dart';
import '../data/chat_models.dart';
import '../data/chat_repository.dart';
import '../data/notification_repository.dart';
import '../data/team_repository.dart';
import '../demo/demo_mode.dart';
import '../design_system/design_system.dart';
import '../features/calls/on_call_screen.dart';
import '../features/calls/voice_call_controller.dart';
import '../features/generation/generation_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/publish/publish_screen.dart';
import '../features/settings/settings_screen.dart';
import '../l10n/app_localizations.dart';
import '../services/on_duty_service_monitor.dart';
import 'active_chat_view.dart';
import 'calls_view.dart';
import 'customers_screen.dart';
import 'notification_health_screen.dart';
import 'photos_screen.dart';
import 'profile_editor_screen.dart';
import 'team_screen.dart';
import 'waiting_line_view.dart';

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

enum _CounterlineTab { chats, calls, customers, shop }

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
        return Scaffold(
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
          bottomNavigationBar: isDesktop ? null : _buildMobileBottomNav(colors, waitingCount),
        );
      },
    );
  }

  // ===== Mobile (< 840dp) =====

  Widget _buildMobile(CounterlineColorTokens colors, int waitingCount) {
    return switch (_tab) {
      _CounterlineTab.chats =>
        _selectedConversation != null
            ? ActiveChatView(
                businessId: _businessId,
                conversation: _selectedConversation,
                onBack: () => setState(() => _selectedConversation = null),
                onStartVoiceCall: () => _openOnCall(
                  visitorName: _selectedConversation?.visitorName ?? 'Visitor',
                  topic: 'Active counter call',
                  verified: _selectedConversation?.visitorContact?.isNotEmpty == true,
                ),
              )
            : WaitingLineView(
                businessId: _businessId,
                activeConversationId: _selectedConversation?.id,
                onSelectConversation: (c) => setState(() => _selectedConversation = c),
                onAcceptCall: (cb) => _openOnCall(
                  visitorName: cb.name,
                  topic: cb.note ?? 'Incoming voice call',
                  verified: true,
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
      _CounterlineTab.shop => _ShopManagementHub(businessId: _businessId, isOwner: _isOwner),
    };
  }

  Widget _buildMobileBottomNav(CounterlineColorTokens colors, int waitingCount) {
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
                label: 'Chats',
                selected: _tab == _CounterlineTab.chats,
                badgeCount: waitingCount,
                colors: colors,
                onTap: () => setState(() => _tab = _CounterlineTab.chats),
              ),
              const SizedBox(width: AppSpacing.xs),
              _MobileNavButton(
                key: const Key('shell-nav-calls'),
                icon: CounterlineIcons.phone,
                label: 'Calls',
                selected: _tab == _CounterlineTab.calls,
                colors: colors,
                onTap: () => setState(() => _tab = _CounterlineTab.calls),
              ),
              const SizedBox(width: AppSpacing.xs),
              _MobileNavButton(
                key: const Key('shell-nav-customers'),
                icon: CounterlineIcons.customers,
                label: 'Customers',
                selected: _tab == _CounterlineTab.customers,
                colors: colors,
                onTap: () => setState(() => _tab = _CounterlineTab.customers),
              ),
              const SizedBox(width: AppSpacing.xs),
              _MobileNavButton(
                key: const Key('shell-nav-shop'),
                icon: CounterlineIcons.store,
                label: 'Shop',
                selected: _tab == _CounterlineTab.shop,
                colors: colors,
                onTap: () => setState(() => _tab = _CounterlineTab.shop),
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
                        topic: cb.note ?? 'Incoming voice call',
                        verified: true,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ActiveChatView(
                    businessId: _businessId,
                    isDesktop: true,
                    conversation: effectiveSelected,
                    onStartVoiceCall: () => _openOnCall(
                      visitorName: effectiveSelected?.visitorName ?? 'Visitor',
                      topic: 'Active counter call',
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
            _CounterlineTab.shop => _ShopManagementHub(businessId: _businessId, isOwner: _isOwner),
          },
        ),
      ],
    );
  }

  Widget _buildDesktopRail(CounterlineColorTokens colors, int waitingCount) {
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
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                ),
                child: Center(
                  child: CounterlineIcon(CounterlineIcons.store, size: 22, color: colors.onPrimary),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              _RailNavButton(
                key: const Key('rail-nav-chats'),
                icon: CounterlineIcons.activeChat,
                tooltip: 'Chats',
                selected: _tab == _CounterlineTab.chats,
                badgeCount: waitingCount,
                colors: colors,
                onTap: () => setState(() => _tab = _CounterlineTab.chats),
              ),
              const SizedBox(height: AppSpacing.sm),
              _RailNavButton(
                key: const Key('rail-nav-calls'),
                icon: CounterlineIcons.phone,
                tooltip: 'Calls',
                selected: _tab == _CounterlineTab.calls,
                colors: colors,
                onTap: () => setState(() => _tab = _CounterlineTab.calls),
              ),
              const SizedBox(height: AppSpacing.sm),
              _RailNavButton(
                key: const Key('rail-nav-customers'),
                icon: CounterlineIcons.customers,
                tooltip: 'Customers',
                selected: _tab == _CounterlineTab.customers,
                colors: colors,
                onTap: () => setState(() => _tab = _CounterlineTab.customers),
              ),
              const SizedBox(height: AppSpacing.sm),
              _RailNavButton(
                key: const Key('rail-nav-shop'),
                icon: CounterlineIcons.store,
                tooltip: 'Shop',
                selected: _tab == _CounterlineTab.shop,
                colors: colors,
                onTap: () => setState(() => _tab = _CounterlineTab.shop),
              ),
            ],
          ),
          _RailNavButton(
            icon: CounterlineIcons.settings,
            tooltip: 'Settings',
            selected: false,
            colors: colors,
            onTap: () => setState(() => _tab = _CounterlineTab.shop),
          ),
        ],
      ),
    );
  }

  void _openCallForEntry(CallLogEntry entry) {
    _openOnCall(
      visitorName: entry.name,
      topic: (entry.topic ?? '').trim().isNotEmpty
          ? entry.topic!.trim()
          : entry.missed
          ? 'Missed call'
          : 'Counter call',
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

  void _openOnCall({required String visitorName, required String topic, required bool verified}) {
    final controller = ref.read(voiceCallControllerProvider.notifier);
    controller.startIncoming(
      VoiceCallSession(
        id: 'call-${DateTime.now().millisecondsSinceEpoch}',
        businessId: _businessId,
        businessName: 'Cedar St. Optical',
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
      child: Semantics(
        label: label,
        selected: selected,
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            decoration: BoxDecoration(
              color: selected ? colors.surfaceVariant : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadii.xl),
              border: selected ? Border.all(color: colors.primary.withValues(alpha: 0.2)) : null,
            ),
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                CounterlineIcon(
                  icon,
                  size: 24,
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                ),
                if (badgeCount > 0)
                  Positioned(
                    top: -4,
                    right: 18,
                    child: Container(
                      key: const Key('waiting-line-badge'),
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: colors.secondary,
                        borderRadius: BorderRadius.circular(AppRadii.full),
                      ),
                      child: Text(
                        '$badgeCount',
                        style: AppTypography.monoSm.copyWith(
                          color: colors.onSecondary,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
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
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: selected ? colors.surfaceVariant : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadii.xl),
            border: selected ? Border.all(color: colors.primary.withValues(alpha: 0.2)) : null,
          ),
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              CounterlineIcon(
                icon,
                size: 22,
                color: selected ? colors.primary : colors.onSurfaceVariant,
              ),
              if (badgeCount > 0)
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: colors.secondary,
                      borderRadius: BorderRadius.circular(AppRadii.full),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: AppTypography.monoSm.copyWith(color: colors.onSecondary, fontSize: 9),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShopManagementHub extends ConsumerWidget {
  const _ShopManagementHub({required this.businessId, required this.isOwner});

  final String businessId;
  final bool isOwner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final locale = ref.watch(localeProvider).value;
    final demoSession = ref.watch(demoSessionProvider);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Shop & Counter',
              style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
            ),
            TextButton(
              onPressed: () {
                final next = (locale?.languageCode ?? 'en') == 'id'
                    ? const Locale('en')
                    : const Locale('id');
                ref.read(localeProvider.notifier).set(next);
              },
              child: Text(
                (locale?.languageCode ?? 'id').toUpperCase(),
                style: AppTypography.monoMd.copyWith(color: colors.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (isOwner) ...[
          _ShopRow(
            key: const Key('home-edit-profile'),
            icon: CounterlineIcons.store,
            title: l10n.profileTitle,
            subtitle: 'Hours, services, location & contact toggles',
            colors: colors,
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => ProfileEditorScreen(businessId: businessId))),
          ),
          _ShopRow(
            key: const Key('home-photos'),
            icon: CounterlineIcons.photo,
            title: l10n.photosTitle,
            subtitle: 'Hero photo, gallery & alt text',
            colors: colors,
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => PhotosScreen(businessId: businessId))),
          ),
          _ShopRow(
            key: const Key('home-generate'),
            icon: CounterlineIcons.sparkle,
            title: l10n.generateTitle,
            subtitle: 'AI copy generation & review',
            colors: colors,
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => GenerationScreen(businessId: businessId))),
          ),
          _ShopRow(
            key: const Key('home-publish'),
            icon: CounterlineIcons.publish,
            title: l10n.publishTitle,
            subtitle: 'Preview site & publish updates',
            colors: colors,
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => PublishScreen(businessId: businessId))),
          ),
          _ShopRow(
            key: const Key('home-team'),
            icon: CounterlineIcons.team,
            title: l10n.teamTitle,
            subtitle: 'Staff invites & counter roster',
            colors: colors,
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => TeamScreen(businessId: businessId))),
          ),
          _ShopRow(
            key: const Key('home-insights'),
            icon: CounterlineIcons.insights,
            title: l10n.insightsTitle,
            subtitle: 'Weekly views, chats & reply times',
            colors: colors,
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => InsightsScreen(businessId: businessId))),
          ),
          _ShopRow(
            key: const Key('home-settings'),
            icon: CounterlineIcons.settings,
            title: l10n.settingsTitle,
            subtitle: 'Auto-reply, language & account',
            colors: colors,
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => SettingsScreen(businessId: businessId))),
          ),
        ],
        _ShopRow(
          key: const Key('home-health'),
          icon: CounterlineIcons.bell,
          title: l10n.healthTitle,
          subtitle: 'Push delivery & device health check',
          colors: colors,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => NotificationHealthScreen(businessId: businessId)),
          ),
        ),
        if (!isOwner)
          _ShopRow(
            key: const Key('home-leave'),
            icon: CounterlineIcons.logout,
            title: l10n.leaveBusiness,
            subtitle: 'Remove your access to this shop',
            colors: colors,
            onTap: () => _confirmLeave(context, ref, l10n, businessId),
          ),
        const SizedBox(height: AppSpacing.md),
        if (demoSession != null) ...[
          AppSecondaryButton(
            key: const Key('demo-reset'),
            label: 'Reset demo fixtures',
            onPressed: () => ref.read(demoSessionProvider.notifier).reset(),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppSecondaryButton(
            key: const Key('demo-exit'),
            label: 'Exit demo',
            onPressed: () => ref.read(demoSessionProvider.notifier).exit(),
          ),
        ] else
          AppSecondaryButton(
            label: l10n.signOut,
            onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
          ),
      ],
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
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppTonalCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.surfaceVariant,
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                  ),
                  child: Center(child: CounterlineIcon(icon, size: 20, color: colors.primary)),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTypography.titleMd.copyWith(color: colors.onSurface)),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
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

class OnDutyToggle extends ConsumerStatefulWidget {
  const OnDutyToggle({super.key, required this.businessId, this.compact = false});

  final String businessId;
  final bool compact;

  @override
  ConsumerState<OnDutyToggle> createState() => _OnDutyToggleState();
}

class _OnDutyToggleState extends ConsumerState<OnDutyToggle> {
  bool? _optimistic;
  bool? _lastKnown;
  bool _monitorChecked = false;

  String get _businessId => widget.businessId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncMonitor());
  }

  Future<void> _syncMonitor() async {
    if (_monitorChecked || !mounted) return;
    _monitorChecked = true;
    try {
      final on = await ref.read(myOnDutyProvider(_businessId).future);
      if (!mounted || !on) return;
      final l10n = AppLocalizations.of(context);
      await ref.read(onDutyServiceMonitorProvider).start(title: l10n?.onDutyReady ?? 'Lokalaku');
    } catch (_) {}
  }

  Future<void> _toggle(bool value) async {
    if (_optimistic != null) return;
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final monitor = ref.read(onDutyServiceMonitorProvider);
    setState(() => _optimistic = value);
    try {
      await ref.read(teamRepositoryProvider).setOnDuty(_businessId, value);
      ref.invalidate(myOnDutyProvider(_businessId));
      await ref.read(myOnDutyProvider(_businessId).future);
      if (!mounted) return;
      setState(() => _optimistic = null);
      _monitorChecked = true;
      if (value) {
        await monitor.start(title: l10n.onDutyReady);
      } else {
        await monitor.stop();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _optimistic = null);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.onDutyUpdateFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final duty = ref.watch(myOnDutyProvider(_businessId));
    final serverValue = duty.valueOrNull;
    if (serverValue != null) _lastKnown = serverValue;
    final shown = _optimistic ?? _lastKnown;
    if (shown == null || duty.hasError) {
      return const SizedBox.shrink();
    }
    if (!widget.compact) {
      return SwitchListTile(
        key: const Key('home-on-duty'),
        value: shown,
        onChanged: _optimistic != null ? null : _toggle,
        title: Text(l10n.onDutyReady),
        secondary: Icon(
          shown ? Icons.notifications_active : Icons.notifications_off,
          color: shown ? Theme.of(context).colorScheme.primary : null,
        ),
      );
    }
    final scheme = Theme.of(context).colorScheme;
    final label = shown ? l10n.statusOnline : l10n.statusAway;
    return Semantics(
      button: true,
      toggled: shown,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('home-on-duty'),
          borderRadius: BorderRadius.circular(AppRadii.full),
          onTap: _optimistic != null ? null : () => _toggle(!shown),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
            decoration: BoxDecoration(
              color: shown ? context.counterlineColors.surfaceVariant : scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadii.full),
              border: Border.all(
                color: shown ? scheme.primary.withValues(alpha: 0.35) : scheme.outlineVariant,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: shown ? scheme.primary : scheme.outline,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppTypography.labelSm.copyWith(
                    color: shown ? scheme.primary : scheme.onSurfaceVariant,
                  ),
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
  return health.maybeWhen(
    data: (h) => (h.isUnknown || h.isHealthy)
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
            child: Material(
              key: const Key('home-health-warning'),
              color: Theme.of(context).colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(AppRadii.card),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadii.card),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => NotificationHealthScreen(businessId: businessId),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      CounterlineIcon(
                        CounterlineIcons.bell,
                        color: Theme.of(context).colorScheme.onErrorContainer,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          l10n.healthWarning,
                          style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
    orElse: () => const SizedBox.shrink(),
  );
}
