// Demo-only application shell (TASK-MOB-042, slice S1).
//
// The shell is reached only while a DemoSession is active: it keeps the demo
// mode visible, exposes the role-appropriate destinations from
// docs/design/demo-ui/owner-app.md, and never replaces the production home
// or auth flow. Owner: Inbox / Bisnis / Tim / Lainnya. Staff: Inbox /
// Ketersediaan / Lainnya.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';
import '../screens/inbox_screen.dart';
import 'demo_mode.dart';
import 'demo_tabs.dart';

class DemoShell extends ConsumerStatefulWidget {
  const DemoShell({super.key, required this.businessId, required this.role});

  final String businessId;
  final DemoRole role;

  @override
  ConsumerState<DemoShell> createState() => _DemoShellState();
}

class _DemoShellState extends ConsumerState<DemoShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isOwner = widget.role == DemoRole.owner;
    final destinations = <_Destination>[
      _Destination(
        slug: 'inbox',
        label: l10n.inboxTitle,
        icon: Icons.forum_outlined,
        selectedIcon: Icons.forum,
        builder: (_) => InboxScreen(businessId: widget.businessId, embedded: true),
      ),
      if (isOwner)
        _Destination(
          slug: 'business',
          label: l10n.navBusiness,
          icon: Icons.storefront_outlined,
          selectedIcon: Icons.storefront,
          builder: (_) => BusinessTab(businessId: widget.businessId),
        ),
      if (isOwner)
        _Destination(
          slug: 'team',
          label: l10n.navTeam,
          icon: Icons.group_outlined,
          selectedIcon: Icons.group,
          builder: (_) => TeamTab(businessId: widget.businessId),
        ),
      if (!isOwner)
        _Destination(
          slug: 'availability',
          label: l10n.navAvailability,
          icon: Icons.notifications_active_outlined,
          selectedIcon: Icons.notifications_active,
          builder: (_) => AvailabilityTab(businessId: widget.businessId),
        ),
      _Destination(
        slug: 'more',
        label: l10n.navMore,
        icon: Icons.more_horiz,
        selectedIcon: Icons.more_horiz,
        builder: (_) => MoreTab(businessId: widget.businessId, isOwner: isOwner),
      ),
    ];
    final current = destinations[_index.clamp(0, destinations.length - 1)];

    return Scaffold(
      appBar: AppBar(title: Text(current.label)),
      body: Column(
        children: [
          DemoModeBanner(role: widget.role),
          Expanded(
            child: IndexedStack(
              index: _index,
              children: [for (final d in destinations) d.builder(context)],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        key: const Key('demo-nav'),
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final d in destinations)
            NavigationDestination(
              key: Key('demo-nav-${d.slug}'),
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon),
              label: d.label,
            ),
        ],
      ),
    );
  }
}

class _Destination {
  const _Destination({
    required this.slug,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.builder,
  });

  final String slug;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final WidgetBuilder builder;
}

/// Persistent demo-mode reminder with reset/exit. A quiet surface, not an
/// error: it tells the reviewer which role is being shown and keeps demo
/// data disposable. The banner is never dismissible by design.
class DemoModeBanner extends ConsumerWidget {
  const DemoModeBanner({super.key, required this.role});

  final DemoRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final roleLabel = role == DemoRole.owner ? l10n.demoRoleOwner : l10n.demoRoleStaff;
    final theme = Theme.of(context);

    return Container(
      key: const Key('demo-banner'),
      width: double.infinity,
      color: AppColors.mist,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            '${l10n.demoBannerMode} · $roleLabel',
            style: theme.textTheme.labelLarge?.copyWith(color: AppColors.forest),
          ),
          TextButton(
            key: const Key('demo-reset'),
            onPressed: () {
              ref.read(demoSessionProvider.notifier).reset();
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(l10n.demoResetDone)));
            },
            child: Text(l10n.demoReset),
          ),
          TextButton(
            key: const Key('demo-exit'),
            onPressed: () => ref.read(demoSessionProvider.notifier).exit(),
            child: Text(l10n.demoExit),
          ),
        ],
      ),
    );
  }
}

/// Staff session guard for an owner-only destination. The production service
/// still enforces permissions; this state only explains why the surface is
/// unavailable instead of rendering a form that cannot save.
class OwnerOnlyNotice extends StatelessWidget {
  const OwnerOnlyNotice({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      key: const Key('owner-only-notice'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 40, color: AppColors.forest),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.ownerOnlyTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.ownerOnlyBody,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (onBack != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppSecondaryButton(label: l10n.ownerOnlyBack, onPressed: onBack),
            ],
          ],
        ),
      ),
    );
  }
}
