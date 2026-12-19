// Shared Counter availability / on-duty toggle (TASK-MOB-012, TASK-MOB-056).
// Powers Waiting Line, Calls, and legacy home surfaces with optimistic updates,
// pending disabled state, error SnackBar + rollback, and foreground service sync.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/team_repository.dart';
import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';
import '../services/on_duty_service_monitor.dart';

class OnDutyToggle extends ConsumerStatefulWidget {
  const OnDutyToggle({super.key, required this.businessId, this.compact = false, this.toggleKey});

  final String businessId;
  final bool compact;
  final Key? toggleKey;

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
      final l10n = AppLocalizations.of(context)!;
      await ref.read(onDutyServiceMonitorProvider).start(title: l10n.onDutyReady);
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
        key: widget.toggleKey ?? const Key('home-on-duty'),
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
    final busy = _optimistic != null;
    return Semantics(
      button: true,
      toggled: shown,
      enabled: !busy,
      label: '${l10n.callsCounterAvailability}: $label',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: widget.toggleKey ?? const Key('home-on-duty'),
          borderRadius: BorderRadius.circular(AppRadii.full),
          onTap: busy ? null : () => _toggle(!shown),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (busy) ...[
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: scheme.primary),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Text(
                    label,
                    style: AppTypography.labelMd.copyWith(
                      color: shown ? scheme.primary : scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  ExcludeSemantics(
                    child: Switch(
                      value: shown,
                      onChanged: busy ? null : _toggle,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
