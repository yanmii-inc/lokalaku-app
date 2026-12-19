// Demo-only application shell (TASK-MOB-042, slice S1).
//
// The shell is reached only while a DemoSession is active: it keeps the demo
// mode visible, exposes the role-appropriate destinations from
// docs/design/demo-ui/owner-app.md, and never replaces the production home
// or auth flow. Owner: Inbox / Bisnis / Tim / Lainnya. Staff: Inbox /
// Ketersediaan / Lainnya.
//
// TASK-MOB-049: Counterline tonal banner, custom destination icons and
// Fraunces headings; demo fixture behavior and keys stay unchanged.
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
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final destinations = <_Destination>[
      _Destination(
        slug: 'inbox',
        label: l10n.inboxTitle,
        icon: CounterlineIcons.activeChat,
        builder: (_) => InboxScreen(businessId: widget.businessId, embedded: true),
      ),
      if (isOwner)
        _Destination(
          slug: 'business',
          label: l10n.navBusiness,
          icon: CounterlineIcons.store,
          builder: (_) => BusinessTab(businessId: widget.businessId),
        ),
      if (isOwner)
        _Destination(
          slug: 'team',
          label: l10n.navTeam,
          icon: CounterlineIcons.team,
          builder: (_) => TeamTab(businessId: widget.businessId),
        ),
      if (!isOwner)
        _Destination(
          slug: 'availability',
          label: l10n.navAvailability,
          icon: CounterlineIcons.bell,
          builder: (_) => AvailabilityTab(businessId: widget.businessId),
        ),
      _Destination(
        slug: 'more',
        label: l10n.navMore,
        icon: CounterlineIcons.more,
        builder: (_) => MoreTab(businessId: widget.businessId, isOwner: isOwner),
      ),
    ];
    final current = destinations[_index.clamp(0, destinations.length - 1)];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          current.label,
          style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
        ),
      ),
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
              icon: CounterlineIcon(d.icon, size: 24, color: scheme.onSurfaceVariant),
              selectedIcon: CounterlineIcon(d.icon, size: 24, color: scheme.primary),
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
    required this.builder,
  });

  final String slug;
  final String label;
  final CounterlineIconName icon;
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
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;

    return Container(
      key: const Key('demo-banner'),
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        border: Border(bottom: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6))),
      ),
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
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CounterlineIcon(CounterlineIcons.sparkle, size: 16, color: scheme.primary),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '${l10n.demoBannerMode} · $roleLabel',
                style: AppTypography.labelMd.copyWith(color: scheme.primary),
              ),
            ],
          ),
          AppPillButton(
            key: const Key('demo-reset'),
            label: l10n.demoReset,
            onPressed: () {
              ref.read(demoSessionProvider.notifier).reset();
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(l10n.demoResetDone)));
            },
          ),
          AppPillButton(
            key: const Key('demo-exit'),
            label: l10n.demoExit,
            onPressed: () => ref.read(demoSessionProvider.notifier).exit(),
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
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    return Center(
      key: const Key('owner-only-notice'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: AppSurface(
            radius: AppRadii.xxl,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CounterlineIcon(CounterlineIcons.lock, size: 40, color: scheme.primary),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.ownerOnlyTitle,
                  textAlign: TextAlign.center,
                  style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.ownerOnlyBody,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMd.copyWith(color: colors.onSurfaceVariant),
                ),
                if (onBack != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppSecondaryButton(label: l10n.ownerOnlyBack, onPressed: onBack),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
