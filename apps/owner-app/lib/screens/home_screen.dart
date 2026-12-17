// Responsive Counterline workspace shell (TASK-MOB-045) for a signed-in
// member: persistent light bottom navigation bar on mobile (< 840dp), deep
// pine left navigation rail and multi-pane workspace on desktop/tablet
// (>= 840dp), top-bar Online/Away toggle and role-gated management access.
//
// TASK-MOB-011 (§6.12): the roster is role-gated. Owners get profile edit,
// photos, generate, publish, insights, settings and the team screen; staff get
// the workspace tabs, notification health check, and self-leave/account
// controls. The server enforces permissions regardless.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app.dart';
import '../auth/auth_providers.dart';
import '../auth/membership_loader.dart';
import '../data/callback_repository.dart';
import '../data/notification_repository.dart';
import '../data/team_repository.dart';
import '../demo/demo_mode.dart';
import '../demo/demo_shell.dart';
import '../design_system/design_system.dart';
import '../features/generation/generation_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/publish/publish_screen.dart';
import '../features/settings/settings_screen.dart';
import '../l10n/app_localizations.dart';
import '../services/on_duty_service_monitor.dart';
import 'customers_screen.dart';
import 'inbox_screen.dart';
import 'notification_health_screen.dart';
import 'photos_screen.dart';
import 'profile_editor_screen.dart';
import 'team_screen.dart';

/// Waiting-line badge count: new callback requests waiting for a response.
/// Failures collapse to zero so the shell never blocks on a queue read.
final waitingLineCountProvider = FutureProvider.autoDispose.family<int, String>((
  ref,
  businessId,
) async {
  try {
    final callbacks = await ref.watch(callbacksProvider(businessId).future);
    return callbacks.where((c) => c.status == 'new').length;
  } catch (_) {
    return 0;
  }
});

enum _WorkspaceTab { activeChat, waitingLine, customers }

class _WorkspaceAction {
  const _WorkspaceAction({
    required this.actionKey,
    required this.counterlineIcon,
    required this.label,
    required this.onTap,
    this.aliasKey,
  });

  final Key actionKey;
  final Key? aliasKey;
  final CounterlineIconName counterlineIcon;
  final String label;
  final VoidCallback onTap;
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, required this.active});

  final ActiveMembership active;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const double _desktopBreakpoint = 840;
  static const double _contextPaneBreakpoint = 1100;

  _WorkspaceTab _tab = _WorkspaceTab.activeChat;

  String get _businessId => widget.active.businessId;
  bool get _isOwner => widget.active.role == 'owner';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = ref.watch(localeProvider).value;
    final demoSession = ref.watch(demoSessionProvider);
    final waitingCount = ref.watch(waitingLineCountProvider(_businessId)).valueOrNull ?? 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= _desktopBreakpoint;
        final showContextPane = constraints.maxWidth >= _contextPaneBreakpoint;
        return Scaffold(
          key: Key(isDesktop ? 'home-shell-desktop' : 'home-shell-mobile'),
          backgroundColor: context.counterlineColors.background,
          body: SafeArea(
            child: isDesktop
                ? _desktopShell(
                    context,
                    ref,
                    l10n,
                    locale,
                    demoSession,
                    waitingCount,
                    showContextPane: showContextPane,
                  )
                : _mobileShell(context, ref, l10n, locale, demoSession, waitingCount),
          ),
        );
      },
    );
  }

  // ===== Mobile shell (< 840dp) =====

  Widget _mobileShell(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    Locale? locale,
    DemoSession? demoSession,
    int waitingCount,
  ) {
    return Column(
      children: [
        _topBar(context, ref, l10n, locale),
        if (demoSession != null) DemoModeBanner(role: demoSession.role),
        Expanded(
          child: _tab == _WorkspaceTab.customers
              ? Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                      child: _healthWarning(context, ref, l10n, _businessId),
                    ),
                    Expanded(
                      child: CustomersDirectory(
                        key: const Key('shell-customers-panel'),
                        businessId: _businessId,
                      ),
                    ),
                  ],
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _healthWarning(context, ref, l10n, _businessId),
                      _destinationStage(context, l10n, waitingCount, compact: true),
                      const SizedBox(height: AppSpacing.lg),
                      _managementSection(context, ref, l10n),
                    ],
                  ),
                ),
        ),
        _mobileBottomNav(context, l10n, waitingCount),
      ],
    );
  }

  Widget _mobileBottomNav(BuildContext context, AppLocalizations l10n, int waitingCount) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const Key('shell-bottom-nav'),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6))),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: KeyedSubtree(
              key: const Key('home-inbox'),
              child: _bottomNavItem(
                context,
                key: const Key('shell-nav-active-chat'),
                icon: CounterlineIcons.activeChat,
                label: l10n.navActiveChat,
                selected: _tab == _WorkspaceTab.activeChat,
                onTap: () => _selectTab(_WorkspaceTab.activeChat),
              ),
            ),
          ),
          Expanded(
            child: _bottomNavItem(
              context,
              key: const Key('shell-nav-waiting-line'),
              icon: CounterlineIcons.waitingLine,
              label: l10n.navWaitingLine,
              selected: _tab == _WorkspaceTab.waitingLine,
              onTap: () => _selectTab(_WorkspaceTab.waitingLine),
              badge: waitingCount,
            ),
          ),
          Expanded(
            child: _bottomNavItem(
              context,
              key: const Key('shell-nav-customers'),
              icon: CounterlineIcons.customers,
              label: l10n.navCustomers,
              selected: _tab == _WorkspaceTab.customers,
              onTap: () => _selectTab(_WorkspaceTab.customers),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomNavItem(
    BuildContext context, {
    required Key key,
    required CounterlineIconName icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
    int? badge,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          onTap: onTap,
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: selected ? context.counterlineColors.surfaceVariant : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadii.xl),
              border: selected ? Border.all(color: scheme.primary.withValues(alpha: 0.2)) : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CounterlineIcon(icon, size: 22, color: color),
                    if (badge != null && badge > 0)
                      Positioned(
                        right: -12,
                        top: -6,
                        child: _numericBadge(context, badge, key: const Key('waiting-line-badge')),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSm.copyWith(
                    color: color,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===== Desktop / tablet shell (>= 840dp) =====

  Widget _desktopShell(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    Locale? locale,
    DemoSession? demoSession,
    int waitingCount, {
    required bool showContextPane,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        _desktopRail(context, ref, l10n, waitingCount),
        Expanded(
          child: Column(
            children: [
              _topBar(context, ref, l10n, locale),
              if (demoSession != null) DemoModeBanner(role: demoSession.role),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: _healthWarning(context, ref, l10n, _businessId),
              ),
              Expanded(
                child: _tab == _WorkspaceTab.customers
                    ? CustomersDirectory(
                        key: const Key('shell-customers-panel'),
                        businessId: _businessId,
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(width: 280, child: _queuePane(context, l10n, waitingCount)),
                          VerticalDivider(
                            width: 1,
                            thickness: 1,
                            color: scheme.outlineVariant.withValues(alpha: 0.6),
                          ),
                          Expanded(child: _centerStage(context, l10n, waitingCount)),
                          if (showContextPane) ...[
                            VerticalDivider(
                              width: 1,
                              thickness: 1,
                              color: scheme.outlineVariant.withValues(alpha: 0.6),
                            ),
                            SizedBox(width: 280, child: _contextPane(context, l10n)),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _desktopRail(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    int waitingCount,
  ) {
    final actions = _managementActions(context, ref, l10n);
    return Container(
      key: const Key('shell-nav-rail'),
      width: 112,
      color: AppColors.forest,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.lg),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(color: Color(0x2BFFFDF9), shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const CounterlineIcon(
                CounterlineIcons.store,
                size: 24,
                color: AppColors.onForest,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.appTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSm.copyWith(color: AppColors.onForest),
            ),
            const SizedBox(height: AppSpacing.lg),
            KeyedSubtree(
              key: const Key('home-inbox'),
              child: _railItem(
                context,
                key: const Key('shell-nav-active-chat'),
                icon: CounterlineIcons.activeChat,
                label: l10n.navActiveChat,
                selected: _tab == _WorkspaceTab.activeChat,
                onTap: () => _selectTab(_WorkspaceTab.activeChat),
              ),
            ),
            _railItem(
              context,
              key: const Key('shell-nav-waiting-line'),
              icon: CounterlineIcons.waitingLine,
              label: l10n.navWaitingLine,
              selected: _tab == _WorkspaceTab.waitingLine,
              onTap: () => _selectTab(_WorkspaceTab.waitingLine),
              badge: waitingCount,
            ),
            _railItem(
              context,
              key: const Key('shell-nav-customers'),
              icon: CounterlineIcons.customers,
              label: l10n.navCustomers,
              selected: _tab == _WorkspaceTab.customers,
              onTap: () => _selectTab(_WorkspaceTab.customers),
            ),
            const SizedBox(height: AppSpacing.lg),
            Divider(height: 1, color: AppColors.onForest.withValues(alpha: 0.18)),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.shellManage,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: AppTypography.labelSm.copyWith(
                color: AppColors.onForest.withValues(alpha: 0.72),
                fontSize: 9,
                height: 1.2,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final action in actions) _railActionItem(context, action),
          ],
        ),
      ),
    );
  }

  Widget _railItem(
    BuildContext context, {
    required Key key,
    required CounterlineIconName icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
    int? badge,
  }) {
    final color = selected ? AppColors.onForest : AppColors.onForest.withValues(alpha: 0.74);
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          onTap: onTap,
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(vertical: 2),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: AppSpacing.sm),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFF19694B) : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CounterlineIcon(icon, size: 22, color: color),
                    if (badge != null && badge > 0)
                      Positioned(
                        right: -10,
                        top: -6,
                        child: _numericBadge(
                          context,
                          badge,
                          key: const Key('waiting-line-badge'),
                          onDarkRail: true,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.labelSm.copyWith(color: color, fontSize: 10, height: 1.2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _railActionItem(BuildContext context, _WorkspaceAction action) {
    final child = Semantics(
      button: true,
      label: action.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: action.actionKey,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          onTap: action.onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: AppSpacing.sm),
            margin: const EdgeInsets.symmetric(vertical: 1),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CounterlineIcon(
                  action.counterlineIcon,
                  size: 19,
                  color: AppColors.onForest.withValues(alpha: 0.82),
                ),
                const SizedBox(height: 3),
                Text(
                  action.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.onForest.withValues(alpha: 0.82),
                    fontSize: 9,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (action.aliasKey == null) return child;
    return KeyedSubtree(key: action.aliasKey, child: child);
  }

  Widget _queuePane(BuildContext context, AppLocalizations l10n, int waitingCount) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const Key('shell-queue-pane'),
      color: scheme.surfaceContainerLow,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(l10n.shellQueueTitle, style: Theme.of(context).textTheme.titleMedium),
              ),
              Text(
                _businessId,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.monoSm.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (final tab in _WorkspaceTab.values)
            _queueRow(
              context,
              tab,
              l10n,
              waitingCount: tab == _WorkspaceTab.waitingLine ? waitingCount : null,
            ),
        ],
      ),
    );
  }

  Widget _queueRow(
    BuildContext context,
    _WorkspaceTab tab,
    AppLocalizations l10n, {
    int? waitingCount,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final selected = _tab == tab;
    final slug = _tabSlug(tab);
    final label = _tabLabel(l10n, tab);
    final icon = _tabIcon(tab);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: selected ? scheme.surfaceContainerLowest : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: InkWell(
          key: Key('shell-queue-$slug'),
          borderRadius: BorderRadius.circular(AppRadii.lg),
          onTap: () => _selectTab(tab),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.lg),
              border: Border.all(
                color: selected
                    ? scheme.primary.withValues(alpha: 0.22)
                    : scheme.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              children: [
                CounterlineIcon(
                  icon,
                  size: 20,
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelMd.copyWith(
                      color: selected ? scheme.primary : scheme.onSurface,
                    ),
                  ),
                ),
                if (waitingCount != null && waitingCount > 0)
                  Container(
                    key: const Key('queue-waiting-badge'),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(AppRadii.full),
                    ),
                    child: Text(
                      '$waitingCount',
                      style: AppTypography.monoSm.copyWith(color: scheme.onSecondaryContainer),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _centerStage(BuildContext context, AppLocalizations l10n, int waitingCount) {
    return Container(
      key: const Key('shell-center-stage'),
      color: context.counterlineColors.background,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_tabLabel(l10n, _tab), style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.lg),
          Expanded(
            child: SingleChildScrollView(
              child: _destinationStage(context, l10n, waitingCount, compact: false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _contextPane(BuildContext context, AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    final roleLabel = _isOwner ? l10n.demoRoleOwner : l10n.demoRoleStaff;
    return Container(
      key: const Key('shell-context-pane'),
      color: scheme.surfaceContainerLowest,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.shellContextTitle, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              AppAvatar(name: _businessId, icon: CounterlineIcons.store, size: 44),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _businessId,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.monoMd.copyWith(color: scheme.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(roleLabel, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTonalCard(
            tone: AppSurfaceTone.quiet,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CounterlineIcon(CounterlineIcons.shield, size: 18, color: scheme.primary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: Text(roleLabel, style: Theme.of(context).textTheme.labelLarge)),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(l10n.shellActiveChatIdle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===== Shared shell chrome =====

  Widget _topBar(BuildContext context, WidgetRef ref, AppLocalizations l10n, Locale? locale) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const Key('shell-top-bar'),
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(bottom: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.65))),
      ),
      child: Row(
        children: [
          CounterlineIcon(CounterlineIcons.store, size: 22, color: scheme.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              l10n.appTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          OnDutyToggle(businessId: _businessId, compact: true),
          const SizedBox(width: AppSpacing.xs),
          PopupMenuButton<String>(
            key: const Key('home-language-menu'),
            tooltip: l10n.moreLanguage,
            onSelected: (code) {
              ref.read(localeProvider.notifier).set(Locale(code));
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'id', child: Text('Bahasa Indonesia')),
              PopupMenuItem(value: 'en', child: Text('English')),
            ],
            icon: Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                (locale?.languageCode ?? 'id').toUpperCase(),
                style: AppTypography.labelMd.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          ),
          PopupMenuButton<String>(
            key: const Key('home-account-menu'),
            tooltip: l10n.shellManage,
            onSelected: (action) {
              if (action == 'logout') {
                ref.read(authControllerProvider.notifier).signOut();
              }
              // 'delete_account' is the route stub (AC3); the confirmation
              // + edge-function flow ships with account management.
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'logout', child: Text(l10n.signOut)),
              PopupMenuItem(value: 'delete_account', child: Text(l10n.deleteAccount)),
            ],
            icon: CounterlineIcon(CounterlineIcons.more, size: 20, color: scheme.onSurface),
          ),
        ],
      ),
    );
  }

  Widget _destinationStage(
    BuildContext context,
    AppLocalizations l10n,
    int waitingCount, {
    required bool compact,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final slug = _tabSlug(_tab);
    final Widget content = switch (_tab) {
      _WorkspaceTab.activeChat => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stageHeader(context, l10n.navActiveChat, CounterlineIcons.activeChat),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.shellActiveChatIdle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.md),
          AppPrimaryButton(
            key: const Key('home-open-inbox'),
            label: l10n.shellOpenInbox,
            expand: false,
            onPressed: () => _push(context, InboxScreen(businessId: _businessId)),
          ),
        ],
      ),
      _WorkspaceTab.waitingLine => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stageHeader(context, l10n.navWaitingLine, CounterlineIcons.waitingLine),
          const SizedBox(height: AppSpacing.sm),
          Text(
            waitingCount > 0 ? l10n.shellWaitingCount(waitingCount) : l10n.shellWaitingEmpty,
            key: const Key('waiting-line-summary'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
      _WorkspaceTab.customers => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stageHeader(context, l10n.navCustomers, CounterlineIcons.customers),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.shellCustomersEmpty,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    };

    return AppSurface(
      key: Key('shell-$slug-panel'),
      padding: EdgeInsets.all(compact ? AppSpacing.lg : AppSpacing.xl),
      child: content,
    );
  }

  Widget _stageHeader(BuildContext context, String title, CounterlineIconName icon) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        CounterlineIcon(icon, size: 22, color: scheme.primary),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
      ],
    );
  }

  Widget _managementSection(BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    final actions = _managementActions(context, ref, l10n);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(l10n.shellManage, style: Theme.of(context).textTheme.titleMedium)),
            Text(
              _businessId,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.monoSm.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [for (final action in actions) _managementPill(action)],
        ),
      ],
    );
  }

  Widget _managementPill(_WorkspaceAction action) {
    final pill = AppPillButton(
      key: action.actionKey,
      counterlineIcon: action.counterlineIcon,
      label: action.label,
      onPressed: action.onTap,
    );
    if (action.aliasKey == null) return pill;
    return KeyedSubtree(key: action.aliasKey, child: pill);
  }

  List<_WorkspaceAction> _managementActions(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) {
    final actions = <_WorkspaceAction>[];
    if (_isOwner) {
      actions.addAll([
        _WorkspaceAction(
          actionKey: const Key('home-edit-profile'),
          aliasKey: const Key('home-setup'),
          counterlineIcon: CounterlineIcons.store,
          label: l10n.profileTitle,
          onTap: () => _push(context, ProfileEditorScreen(businessId: _businessId)),
        ),
        _WorkspaceAction(
          actionKey: const Key('home-photos'),
          counterlineIcon: CounterlineIcons.photo,
          label: l10n.photosTitle,
          onTap: () => _push(context, PhotosScreen(businessId: _businessId)),
        ),
        _WorkspaceAction(
          actionKey: const Key('home-generate'),
          counterlineIcon: CounterlineIcons.sparkle,
          label: l10n.generateTitle,
          onTap: () => _push(context, GenerationScreen(businessId: _businessId)),
        ),
        _WorkspaceAction(
          actionKey: const Key('home-publish'),
          counterlineIcon: CounterlineIcons.publish,
          label: l10n.publishTitle,
          onTap: () => _push(context, PublishScreen(businessId: _businessId)),
        ),
        _WorkspaceAction(
          actionKey: const Key('home-team'),
          counterlineIcon: CounterlineIcons.team,
          label: l10n.teamTitle,
          onTap: () => _push(context, TeamScreen(businessId: _businessId)),
        ),
        _WorkspaceAction(
          actionKey: const Key('home-insights'),
          counterlineIcon: CounterlineIcons.insights,
          label: l10n.insightsTitle,
          onTap: () => _push(context, InsightsScreen(businessId: _businessId)),
        ),
        _WorkspaceAction(
          actionKey: const Key('home-settings'),
          counterlineIcon: CounterlineIcons.settings,
          label: l10n.settingsTitle,
          onTap: () => _push(context, SettingsScreen(businessId: _businessId)),
        ),
      ]);
    } else {
      actions.addAll([
        _WorkspaceAction(
          actionKey: const Key('home-health'),
          counterlineIcon: CounterlineIcons.bell,
          label: l10n.healthTitle,
          onTap: () => _push(context, NotificationHealthScreen(businessId: _businessId)),
        ),
        _WorkspaceAction(
          actionKey: const Key('home-leave'),
          counterlineIcon: CounterlineIcons.logout,
          label: l10n.leaveBusiness,
          onTap: () => _confirmLeave(context, ref, l10n),
        ),
      ]);
    }
    return actions;
  }

  void _selectTab(_WorkspaceTab tab) {
    if (_tab == tab) return;
    setState(() => _tab = tab);
  }

  String _tabSlug(_WorkspaceTab tab) => switch (tab) {
    _WorkspaceTab.activeChat => 'active-chat',
    _WorkspaceTab.waitingLine => 'waiting',
    _WorkspaceTab.customers => 'customers',
  };

  String _tabLabel(AppLocalizations l10n, _WorkspaceTab tab) => switch (tab) {
    _WorkspaceTab.activeChat => l10n.navActiveChat,
    _WorkspaceTab.waitingLine => l10n.navWaitingLine,
    _WorkspaceTab.customers => l10n.navCustomers,
  };

  CounterlineIconName _tabIcon(_WorkspaceTab tab) => switch (tab) {
    _WorkspaceTab.activeChat => CounterlineIcons.activeChat,
    _WorkspaceTab.waitingLine => CounterlineIcons.waitingLine,
    _WorkspaceTab.customers => CounterlineIcons.customers,
  };

  Widget _numericBadge(BuildContext context, int count, {Key? key, bool onDarkRail = false}) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: key,
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.secondary,
        borderRadius: BorderRadius.circular(AppRadii.full),
        border: Border.all(
          color: onDarkRail ? AppColors.forest : scheme.surfaceContainerLowest,
          width: 1.5,
        ),
      ),
      child: Text(
        '$count',
        style: AppTypography.monoSm.copyWith(color: scheme.onSecondary, fontSize: 10, height: 1.1),
      ),
    );
  }

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  /// AC5: self-leave with confirmation. After leaving, a staff account has
  /// no membership left — return to sign-in rather than the owner setup
  /// flow (memberships reload drives the gate; empty → sign out).
  Future<void> _confirmLeave(BuildContext context, WidgetRef ref, AppLocalizations l10n) async {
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
      await ref.read(teamRepositoryProvider).leaveBusiness(_businessId);
    } catch (_) {
      // Last-owner guard or network: stay put and say so.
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

  /// AC4: persistent warning while the device is known-unhealthy; unknown
  /// states (no probe wired yet) stay quiet. Tap opens the health screen.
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
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Material(
                key: const Key('home-health-warning'),
                color: Theme.of(context).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(AppRadii.card),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  onTap: () => _push(context, NotificationHealthScreen(businessId: businessId)),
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
}

/// "Saya siap menerima panggilan" (TASK-MOB-012 AC3, PRD §6.5): optimistic
/// on-duty toggle for both roles. The switch flips immediately, the server
/// write (business_members.on_duty, migration 52 grant) is the truth — on
/// success the provider is refetched and the persistent notification is
/// started/stopped; on failure the switch rolls back and a snack says so.
/// Renders nothing while the flag is loading or failed, so the home hub
/// never depends on it.
class OnDutyToggle extends ConsumerStatefulWidget {
  const OnDutyToggle({super.key, required this.businessId, this.compact = false});

  final String businessId;

  /// Compact top-bar Online/Away pill (TASK-MOB-045). Defaults to the
  /// original SwitchListTile so existing surfaces and tests keep working.
  final bool compact;

  @override
  ConsumerState<OnDutyToggle> createState() => _OnDutyToggleState();
}

class _OnDutyToggleState extends ConsumerState<OnDutyToggle> {
  /// Non-null while a write is in flight — it wins over the provider so the
  /// switch reflects the tap before the server answers.
  bool? _optimistic;

  /// Last value the server reported; keeps the switch steady through the
  /// post-write refetch (no shrink flash) and across invalidations.
  bool? _lastKnown;
  bool _monitorChecked = false;

  String get _businessId => widget.businessId;

  @override
  void initState() {
    super.initState();
    // A member who was already on duty when the app opens still needs the
    // persistent notification (process restarts lose the service).
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncMonitor());
  }

  Future<void> _syncMonitor() async {
    if (_monitorChecked || !mounted) return;
    _monitorChecked = true;
    try {
      // Await the read: at post-frame time the provider is usually still
      // loading, so valueOrNull would see nothing.
      final on = await ref.read(myOnDutyProvider(_businessId).future);
      if (!mounted || !on) return;
      final l10n = AppLocalizations.of(context);
      await ref.read(onDutyServiceMonitorProvider).start(title: l10n?.onDutyReady ?? 'Lokalaku');
    } catch (_) {
      // The flag is unreachable (offline/signed out) — no notification
      // either; the health screen is the place that surfaces this.
    }
  }

  Future<void> _toggle(bool value) async {
    if (_optimistic != null) return; // one write at a time
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final monitor = ref.read(onDutyServiceMonitorProvider);
    setState(() => _optimistic = value);
    try {
      await ref.read(teamRepositoryProvider).setOnDuty(_businessId, value);
      // The server state is authoritative (a teammate or admin may have
      // flipped it meanwhile) — reread before showing it again.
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
      // Rollback: with the optimistic override gone the switch shows the
      // last server state again.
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
    // First load, or the flag is unreachable (signed out / offline): the
    // home hub must not depend on the toggle.
    if (shown == null || duty.hasError) {
      return const SizedBox.shrink();
    }
    if (!widget.compact) {
      return SwitchListTile(
        key: const Key('home-on-duty'),
        value: shown,
        // One in-flight write at a time — the optimistic value is shown.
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
