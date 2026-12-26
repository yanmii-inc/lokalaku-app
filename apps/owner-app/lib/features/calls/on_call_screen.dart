// Full-screen On-Call experience (TASK-MOB-050).
//
// Mirrors docs/design/demo-ui/mockup/on_call_full_screen_mobile/code.html:
// full-bleed warm pine surface, concentric caller aura with verified badge,
// Fraunces visitor heading, Source Code Pro tabular timer, translucent counter
// note + queue cards, four utility controls and full-pill Accept/End actions.
// State comes from TASK-MOB-050's UI call-state controller; no WebRTC or
// signaling calls happen here.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/design_system.dart';
import '../../l10n/app_localizations.dart';
import 'voice_call_controller.dart';

class OnCallScreen extends ConsumerWidget {
  const OnCallScreen({super.key, this.onOpenChat});

  /// Used when the host wants to route back to an active chat. Without it the
  /// screen pops back to the previous route (the chat it was launched from).
  final VoidCallback? onOpenChat;

  void _openChat(BuildContext context) {
    if (onOpenChat != null) {
      onOpenChat!();
      return;
    }
    final navigator = Navigator.of(context);
    if (navigator.canPop()) navigator.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final session = ref.watch(voiceCallControllerProvider);
    if (session == null) {
      return const Scaffold(key: Key('on-call-empty'), body: SizedBox.shrink());
    }
    final controller = ref.read(voiceCallControllerProvider.notifier);
    final palette = _palette(context);
    final live = session.phase == VoiceCallPhase.incoming || session.phase == VoiceCallPhase.active;

    return Scaffold(
      key: const Key('on-call-screen'),
      backgroundColor: palette.bottom,
      body: Semantics(
        label: l10n.callScreenLabel,
        container: true,
        child: Container(
          key: const Key('call-background'),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [palette.top, palette.top, palette.bottom],
              stops: const [0.0, 0.45, 1.0],
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final minHeight = constraints.maxHeight > 24 ? constraints.maxHeight - 24 : 0.0;
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: minHeight),
                    child: IntrinsicHeight(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _Header(
                                session: session,
                                palette: palette,
                                l10n: l10n,
                                onBack: () => _openChat(context),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                                child: live
                                    ? _CallerStage(
                                        session: session,
                                        palette: palette,
                                        l10n: l10n,
                                        onOpenChat: () => _openChat(context),
                                      )
                                    : _TerminalCard(
                                        session: session,
                                        palette: palette,
                                        l10n: l10n,
                                        onBackToChat: () => _openChat(context),
                                      ),
                              ),
                              if (live)
                                _Footer(
                                  session: session,
                                  palette: palette,
                                  l10n: l10n,
                                  controller: controller,
                                  onOpenChat: () => _openChat(context),
                                )
                              else
                                const SizedBox.shrink(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _CallPalette {
  const _CallPalette({
    required this.top,
    required this.bottom,
    required this.onCall,
    required this.onCallMuted,
    required this.accent,
    required this.tint,
    required this.stroke,
    required this.selectedBg,
    required this.selectedFg,
    required this.danger,
    required this.onDanger,
  });

  final Color top;
  final Color bottom;
  final Color onCall;
  final Color onCallMuted;
  final Color accent;
  final Color tint;
  final Color stroke;
  final Color selectedBg;
  final Color selectedFg;
  final Color danger;
  final Color onDanger;
}

_CallPalette _palette(BuildContext context) {
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final isDark = theme.brightness == Brightness.dark;
  final top = isDark ? scheme.primaryContainer : scheme.primary;
  final bottom = isDark ? scheme.surfaceContainerLowest : scheme.inverseSurface;
  final onCall = isDark ? scheme.onSurface : scheme.onPrimary;
  final onCallMuted = isDark ? scheme.onSurfaceVariant : scheme.onPrimaryContainer;
  return _CallPalette(
    top: top,
    bottom: bottom,
    onCall: onCall,
    onCallMuted: onCallMuted,
    accent: isDark ? CounterlineColors.light.inversePrimary : scheme.inversePrimary,
    tint: onCall.withValues(alpha: isDark ? 0.10 : 0.12),
    stroke: onCall.withValues(alpha: 0.18),
    selectedBg: isDark ? scheme.surfaceContainerLowest : scheme.onPrimary,
    selectedFg: scheme.primary,
    danger: scheme.error,
    onDanger: scheme.onError,
  );
}

class _Header extends StatelessWidget {
  const _Header({
    required this.session,
    required this.palette,
    required this.l10n,
    required this.onBack,
  });

  final VoiceCallSession session;
  final _CallPalette palette;
  final AppLocalizations l10n;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: l10n.callMinimize,
          child: Material(
            color: palette.tint,
            shape: CircleBorder(side: BorderSide(color: palette.stroke)),
            child: InkWell(
              key: const Key('call-minimize'),
              customBorder: const CircleBorder(),
              onTap: onBack,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: CounterlineIcon(
                    CounterlineIcons.chevronDown,
                    size: 22,
                    color: palette.onCall,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            children: [
              Text(
                session.businessName,
                key: const Key('call-business-name'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTypography.labelMd.copyWith(color: palette.onCall),
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(color: palette.accent, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      l10n.callEncrypted,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.monoSm.copyWith(color: palette.onCallMuted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        if (session.queueCount > 0)
          Container(
            key: const Key('call-queue-count'),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
            decoration: BoxDecoration(
              color: scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(AppRadii.full),
            ),
            child: Text(
              l10n.callInLine(session.queueCount),
              style: AppTypography.monoSm.copyWith(color: scheme.onSecondaryContainer),
            ),
          )
        else
          const SizedBox(width: 48),
      ],
    );
  }
}

class _CallerStage extends StatelessWidget {
  const _CallerStage({
    required this.session,
    required this.palette,
    required this.l10n,
    required this.onOpenChat,
  });

  final VoiceCallSession session;
  final _CallPalette palette;
  final AppLocalizations l10n;
  final VoidCallback onOpenChat;

  String _meta() {
    final parts = <String>[];
    if (session.topic.isNotEmpty) parts.add(session.topic);
    if (session.visits > 0) parts.add(l10n.callVisits(session.visits));
    return parts.isEmpty ? l10n.visitorFallback : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final name = session.visitorName.trim().isEmpty ? l10n.visitorFallback : session.visitorName;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 176,
          height: 176,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 176,
                height: 176,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.stroke.withValues(alpha: 0.55)),
                ),
              ),
              Container(
                width: 144,
                height: 144,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.stroke),
                ),
              ),
              AppAvatar(
                key: const Key('call-avatar'),
                name: name,
                size: 112,
                verified: session.visitorVerified,
                verifiedLabel: l10n.visitorVerified,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          name,
          key: const Key('call-visitor-name'),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.displayLgMobile.copyWith(color: palette.onCall),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          _meta(),
          key: const Key('call-visitor-meta'),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.bodyMd.copyWith(color: palette.onCallMuted),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppVerificationBadge(
          key: const Key('call-verified-badge'),
          verified: session.visitorVerified,
          label: session.visitorVerified ? l10n.visitorVerified : l10n.visitorUnverified,
          compact: true,
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          key: const Key('call-status-pill'),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
          decoration: BoxDecoration(
            color: palette.tint,
            borderRadius: BorderRadius.circular(AppRadii.full),
            border: Border.all(color: palette.stroke),
          ),
          child: _CallTimer(phase: session.phase, palette: palette),
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          key: const Key('call-counter-note'),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          decoration: BoxDecoration(
            color: palette.tint,
            borderRadius: BorderRadius.circular(AppRadii.xl),
            border: Border.all(color: palette.stroke),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.counterNote.trim().isEmpty ? l10n.callNoNotes : session.counterNote,
                      key: const Key('call-counter-note-title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMd.copyWith(color: palette.onCall),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      session.visitorVerified
                          ? l10n.customersVerifiedCustomer
                          : l10n.customersUnverifiedVisitor,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySm.copyWith(color: palette.onCallMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _GlassPill(
                key: const Key('call-notes'),
                label: l10n.callNotes,
                palette: palette,
                onPressed: onOpenChat,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Live call timer / incoming status. Source Code Pro monoMd carries tabular
/// numerals; the periodic tick is cancelled outside the active phase.
class _CallTimer extends StatefulWidget {
  const _CallTimer({required this.phase, required this.palette});

  final VoiceCallPhase phase;
  final _CallPalette palette;

  @override
  State<_CallTimer> createState() => _CallTimerState();
}

class _CallTimerState extends State<_CallTimer> {
  Timer? _timer;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    _startIfActive();
  }

  @override
  void didUpdateWidget(covariant _CallTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.phase != widget.phase) {
      _timer?.cancel();
      _timer = null;
      _seconds = 0;
      _startIfActive();
    }
  }

  void _startIfActive() {
    if (widget.phase != VoiceCallPhase.active) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds += 1);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final style = AppTypography.monoMd.copyWith(fontSize: 16, color: widget.palette.onCall);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CounterlineIcon(CounterlineIcons.phone, size: 18, color: widget.palette.accent),
        const SizedBox(width: AppSpacing.sm),
        if (widget.phase == VoiceCallPhase.active)
          Text(_formatDuration(_seconds), key: const Key('call-timer'), style: style)
        else
          Text(l10n.callIncoming, key: const Key('call-status'), style: style),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.session,
    required this.palette,
    required this.l10n,
    required this.controller,
    required this.onOpenChat,
  });

  final VoiceCallSession session;
  final _CallPalette palette;
  final AppLocalizations l10n;
  final VoiceCallController controller;
  final VoidCallback onOpenChat;

  String _nextMeta(VoiceCallNext next) {
    final parts = <String>[];
    if (next.topic.isNotEmpty) parts.add(next.topic);
    if (next.waitingSeconds != null && next.waitingSeconds! > 0) {
      parts.add(l10n.callWaitingMinutes((next.waitingSeconds! / 60).ceil()));
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final next = session.nextCaller;
    final active = session.phase == VoiceCallPhase.active;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (next != null) ...[
          Container(
            key: const Key('call-next-card'),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: palette.tint,
              borderRadius: BorderRadius.circular(AppRadii.xl),
              border: Border.all(color: palette.stroke),
            ),
            child: Row(
              children: [
                AppAvatar(name: next.visitorName, size: 40, verified: next.verified),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.callNext(next.visitorName),
                        key: const Key('call-next-name'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelMd.copyWith(color: palette.onCall),
                      ),
                      if (_nextMeta(next).isNotEmpty)
                        Text(
                          _nextMeta(next),
                          key: const Key('call-next-meta'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySm.copyWith(color: palette.onCallMuted),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilledButton(
                  key: const Key('call-end-and-next'),
                  onPressed: active ? controller.endAndNext : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.selectedBg,
                    foregroundColor: palette.selectedFg,
                    disabledBackgroundColor: palette.tint,
                    disabledForegroundColor: palette.onCallMuted,
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    shape: const StadiumBorder(),
                    textStyle: AppTypography.labelMd,
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  child: Text(l10n.callEndAndNext),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (active) ...[
          Row(
            children: [
              Expanded(
                child: _CallControl(
                  id: 'mute',
                  icon: session.muted ? CounterlineIcons.micOff : CounterlineIcons.mic,
                  label: l10n.callMute,
                  selected: session.muted,
                  palette: palette,
                  onTap: controller.toggleMute,
                ),
              ),
              Expanded(
                child: _CallControl(
                  id: 'speaker',
                  icon: CounterlineIcons.speaker,
                  label: l10n.callSpeaker,
                  selected: session.speakerOn,
                  palette: palette,
                  onTap: controller.toggleSpeaker,
                ),
              ),
              Expanded(
                child: _CallControl(
                  id: 'hold',
                  icon: CounterlineIcons.hold,
                  label: l10n.callHold,
                  selected: session.held,
                  palette: palette,
                  onTap: controller.toggleHold,
                ),
              ),
              Expanded(
                child: _CallControl(
                  id: 'chat',
                  icon: CounterlineIcons.activeChat,
                  label: l10n.callChat,
                  selected: false,
                  palette: palette,
                  onTap: onOpenChat,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (active)
          _PillAction(
            key: const Key('call-end'),
            label: l10n.callEnd,
            icon: CounterlineIcons.callEnd,
            background: palette.danger,
            foreground: palette.onDanger,
            onPressed: controller.end,
          )
        else ...[
          _PillAction(
            key: const Key('call-accept'),
            label: l10n.callAccept,
            icon: CounterlineIcons.phone,
            background: palette.selectedBg,
            foreground: palette.selectedFg,
            onPressed: controller.accept,
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            key: const Key('call-decline'),
            onPressed: controller.decline,
            style: OutlinedButton.styleFrom(
              foregroundColor: palette.onCall,
              side: BorderSide(color: palette.onCall.withValues(alpha: 0.35)),
              minimumSize: const Size.fromHeight(52),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              shape: const StadiumBorder(),
              textStyle: AppTypography.labelLg,
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            child: Text(l10n.callDecline),
          ),
        ],
      ],
    );
  }
}

class _CallControl extends StatelessWidget {
  const _CallControl({
    required this.id,
    required this.icon,
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String id;
  final CounterlineIconName icon;
  final String label;
  final bool selected;
  final _CallPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.state(context);
    final circleBg = selected ? palette.selectedBg : palette.tint;
    final fg = selected ? palette.selectedFg : palette.onCall;
    return Semantics(
      button: true,
      toggled: selected,
      label: label,
      child: InkWell(
        key: Key('call-$id'),
        borderRadius: BorderRadius.circular(AppRadii.xl),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                key: Key('call-$id-circle'),
                duration: motion,
                curve: AppMotion.stateCurve,
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: circleBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: selected ? palette.selectedBg : palette.stroke),
                ),
                alignment: Alignment.center,
                child: CounterlineIcon(icon, size: 24, color: fg),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTypography.labelSm.copyWith(
                  color: selected ? palette.onCall : palette.onCallMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TerminalCard extends StatelessWidget {
  const _TerminalCard({
    required this.session,
    required this.palette,
    required this.l10n,
    required this.onBackToChat,
  });

  final VoiceCallSession session;
  final _CallPalette palette;
  final AppLocalizations l10n;
  final VoidCallback onBackToChat;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final failed = session.phase == VoiceCallPhase.failed;
    final declined = session.outcome == VoiceCallOutcome.declined;
    final title = failed
        ? l10n.callFailedTitle
        : declined
        ? l10n.callDeclinedTitle
        : l10n.callEndedTitle;
    final body = failed
        ? l10n.callFailedBody
        : declined
        ? l10n.callDeclinedBody
        : l10n.callEndedBody;
    final cardBg = failed ? scheme.errorContainer : palette.tint;
    final cardBorder = failed ? scheme.error.withValues(alpha: 0.55) : palette.stroke;
    final titleColor = failed ? scheme.onErrorContainer : palette.onCall;
    final bodyColor = failed
        ? scheme.onErrorContainer.withValues(alpha: 0.85)
        : palette.onCallMuted;
    final iconColor = failed ? scheme.error : palette.onCall;

    return Container(
      key: Key(failed ? 'call-failed-state' : 'call-ended-state'),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppRadii.xxl),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: failed ? scheme.errorContainer : palette.tint,
              shape: BoxShape.circle,
              border: Border.all(color: cardBorder),
            ),
            alignment: Alignment.center,
            child: CounterlineIcon(
              failed ? CounterlineIcons.shield : CounterlineIcons.callEnd,
              size: 26,
              color: iconColor,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            title,
            key: const Key('call-terminal-title'),
            textAlign: TextAlign.center,
            style: AppTypography.headlineLg.copyWith(color: titleColor),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            body,
            textAlign: TextAlign.center,
            style: AppTypography.bodyMd.copyWith(color: bodyColor),
          ),
          if (failed && (session.errorDetail ?? '').isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              session.errorDetail!,
              key: const Key('call-error-detail'),
              textAlign: TextAlign.center,
              style: AppTypography.monoSm.copyWith(color: titleColor),
            ),
          ],
          if (!failed && (session.claimedByDisplay ?? '').isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              session.claimedByDisplay!,
              key: const Key('call-claimed-by'),
              textAlign: TextAlign.center,
              style: AppTypography.labelLg.copyWith(color: titleColor),
            ),
          ],
          if (!failed && !declined && (session.claimedByDisplay ?? '').isEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Durasi: ${session.durationSeconds ~/ 60}:${(session.durationSeconds % 60).toString().padLeft(2, '0')}',
              key: const Key('call-logged-duration'),
              style: AppTypography.monoSm.copyWith(color: bodyColor),
            ),
            const SizedBox(height: AppSpacing.md),
            _PostCallNoteField(session: session, palette: palette),
          ],
          const SizedBox(height: AppSpacing.xl),
          _PillAction(
            key: const Key('call-back-to-chat'),
            label: l10n.callBackToChat,
            icon: CounterlineIcons.activeChat,
            background: failed ? scheme.onErrorContainer : palette.selectedBg,
            foreground: failed ? scheme.errorContainer : palette.selectedFg,
            onPressed: onBackToChat,
          ),
        ],
      ),
    );
  }
}

class _PillAction extends StatelessWidget {
  const _PillAction({
    super.key,
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onPressed,
  });

  final String label;
  final CounterlineIconName icon;
  final Color background;
  final Color foreground;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: CounterlineIcon(icon, size: 20, color: foreground),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        minimumSize: const Size.fromHeight(56),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        shape: const StadiumBorder(),
        textStyle: AppTypography.labelLg,
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    );
  }
}

class _PostCallNoteField extends ConsumerStatefulWidget {
  const _PostCallNoteField({required this.session, required this.palette});

  final VoiceCallSession session;
  final _CallPalette palette;

  @override
  ConsumerState<_PostCallNoteField> createState() => _PostCallNoteFieldState();
}

class _PostCallNoteFieldState extends ConsumerState<_PostCallNoteField> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.session.postCallNote);
  bool _saved = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('call-post-note-input'),
          controller: _ctrl,
          maxLines: 2,
          style: AppTypography.bodyMd.copyWith(color: widget.palette.onCall),
          decoration: InputDecoration(
            hintText: 'Tambah catatan panggilan…',
            hintStyle: AppTypography.bodyMd.copyWith(color: widget.palette.onCallMuted),
            filled: true,
            fillColor: widget.palette.tint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.md),
              borderSide: BorderSide(color: widget.palette.stroke),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.md),
              borderSide: BorderSide(color: widget.palette.stroke),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            key: const Key('call-post-note-save'),
            onPressed: () {
              ref
                  .read(voiceCallControllerProvider.notifier)
                  .setPostCallNote(_ctrl.text.trim());
              setState(() => _saved = true);
            },
            child: Text(
              _saved ? 'Catatan tersimpan' : 'Tambah catatan',
              style: AppTypography.labelMd.copyWith(color: widget.palette.onCall),
            ),
          ),
        ),
      ],
    );
  }
}

class _GlassPill extends StatelessWidget {
  const _GlassPill({
    super.key,
    required this.label,
    required this.palette,
    required this.onPressed,
  });

  final String label;
  final _CallPalette palette;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: palette.tint,
        foregroundColor: palette.onCall,
        side: BorderSide(color: palette.stroke),
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        shape: const StadiumBorder(),
        textStyle: AppTypography.labelMd,
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      child: Text(label),
    );
  }
}
