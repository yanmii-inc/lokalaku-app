// Counterline Calls screen (TASK-MOB-051): mobile call log + desktop split
// log/detail view matching Figma Calls Mobile (4:2) and Calls Desktop (4:223).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../auth/auth_providers.dart';
import '../data/call_log_models.dart';
import '../data/call_log_repository.dart';
import '../data/team_repository.dart';
import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';
import '../services/on_duty_service_monitor.dart';

enum _CallFilter { all, missed, incoming, outgoing }

String callInitials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

String formatCallClock(DateTime at, {String localeName = 'en'}) =>
    DateFormat.jm(localeName).format(at).replaceAll('\u202F', ' ');

String formatCallDuration(Duration duration) {
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

int _calendarDayDiff(DateTime at, DateTime reference) {
  final a = DateTime.utc(at.year, at.month, at.day);
  final b = DateTime.utc(reference.year, reference.month, reference.day);
  return b.difference(a).inDays;
}

String callDayLabel(
  DateTime at,
  DateTime reference,
  AppLocalizations l10n, {
  String localeName = 'en',
}) {
  final diff = _calendarDayDiff(at, reference);
  if (diff == 0) return l10n.callsToday;
  if (diff == 1) return l10n.callsYesterday;
  return DateFormat.E(localeName).format(at);
}

String callMobileSubline(
  CallLogEntry entry,
  DateTime reference,
  AppLocalizations l10n, {
  String localeName = 'en',
}) {
  final direction = entry.missed
      ? l10n.callsMissed
      : entry.direction == CallDirection.incoming
      ? l10n.callsDirectionIncoming
      : l10n.callsDirectionOutgoing;
  final day = callDayLabel(entry.startedAt, reference, l10n, localeName: localeName);
  final clock = formatCallClock(entry.startedAt, localeName: localeName);
  final base = '$direction · $day, $clock';
  if (entry.missed) return base;
  return '$base · ${formatCallDuration(entry.duration)}';
}

String callDesktopSubline(
  CallLogEntry entry,
  DateTime reference,
  AppLocalizations l10n, {
  String localeName = 'en',
}) {
  if (entry.missed) {
    final diff = _calendarDayDiff(entry.startedAt, reference);
    if (diff == 0) return l10n.callsMissedCall;
    return '${l10n.callsMissedCall} · '
        '${formatCallClock(entry.startedAt, localeName: localeName)}';
  }
  final direction = entry.direction == CallDirection.incoming
      ? l10n.callsDirectionIncoming
      : l10n.callsDirectionOutgoing;
  return '$direction · ${formatCallDuration(entry.duration)}';
}

String callDesktopTrailing(
  CallLogEntry entry,
  DateTime reference,
  AppLocalizations l10n, {
  String localeName = 'en',
}) {
  final diff = _calendarDayDiff(entry.startedAt, reference);
  if (diff == 0) {
    return formatCallClock(entry.startedAt, localeName: localeName);
  }
  if (diff == 1) return l10n.callsYesterday;
  return DateFormat.E(localeName).format(entry.startedAt);
}

bool _matchesSearch(CallLogEntry entry, String query, AppLocalizations l10n) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  final haystack = <String>[
    entry.name,
    entry.topic ?? '',
    entry.counterNote ?? '',
    entry.counterNoteTag ?? '',
    entry.direction == CallDirection.incoming
        ? l10n.callsDirectionIncoming
        : l10n.callsDirectionOutgoing,
    if (entry.missed) l10n.callsMissed,
  ].join(' ').toLowerCase();
  return haystack.contains(q);
}

class CallsView extends ConsumerStatefulWidget {
  const CallsView({super.key, required this.businessId, this.onOpenOnCall, this.onOpenChat});

  final String businessId;
  final ValueChanged<CallLogEntry>? onOpenOnCall;
  final ValueChanged<CallLogEntry>? onOpenChat;

  @override
  ConsumerState<CallsView> createState() => _CallsViewState();
}

class _CallsViewState extends ConsumerState<CallsView> {
  static const double _splitBreakpoint = 720;

  final _search = TextEditingController();
  _CallFilter _filter = _CallFilter.all;
  String? _selectedId;
  bool _togglingDuty = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final entriesAsync = ref.watch(callLogProvider(widget.businessId));
    final membersAsync = ref.watch(teamMembersProvider(widget.businessId));
    final now = ref.watch(callLogNowProvider)();

    String? activeUserId;
    try {
      activeUserId = ref.watch(authUidProvider);
    } catch (_) {
      activeUserId = null;
    }
    final isOnline = _resolveOnline(membersAsync.valueOrNull, activeUserId);

    final allEntries = entriesAsync.valueOrNull ?? const <CallLogEntry>[];
    final missedCount = allEntries.where((e) => e.missed).length;
    final filtered = allEntries
        .where((entry) {
          final matchesFilter = switch (_filter) {
            _CallFilter.all => true,
            _CallFilter.missed => entry.missed,
            _CallFilter.incoming => !entry.missed && entry.direction == CallDirection.incoming,
            _CallFilter.outgoing => !entry.missed && entry.direction == CallDirection.outgoing,
          };
          if (!matchesFilter) return false;
          return _matchesSearch(entry, _search.text, l10n);
        })
        .toList(growable: false);

    return LayoutBuilder(
      builder: (context, constraints) {
        final split = constraints.maxWidth >= _splitBreakpoint;
        if (split) {
          final logWidth = constraints.maxWidth >= 1100
              ? 420.0
              : (constraints.maxWidth * 0.44).clamp(320.0, 400.0);
          return _buildDesktop(
            context,
            l10n,
            colors,
            localeName,
            entriesAsync: entriesAsync,
            allEntries: allEntries,
            filtered: filtered,
            logWidth: logWidth,
            now: now,
          );
        }
        return _buildMobile(
          context,
          l10n,
          colors,
          localeName,
          entriesAsync: entriesAsync,
          allEntries: allEntries,
          filtered: filtered,
          missedCount: missedCount,
          isOnline: isOnline,
          now: now,
        );
      },
    );
  }

  bool _resolveOnline(List<dynamic>? members, String? userId) {
    if (members == null || members.isEmpty) return true;
    for (final m in members) {
      if (m.userId == userId) return m.onDuty as bool;
    }
    return members.first.onDuty as bool;
  }

  Future<void> _toggleOnline(bool currentOnline) async {
    if (_togglingDuty) return;
    setState(() => _togglingDuty = true);
    try {
      final repo = ref.read(teamRepositoryProvider);
      final next = !currentOnline;
      await repo.setOnDuty(widget.businessId, next);
      final monitor = ref.read(onDutyServiceMonitorProvider);
      if (next) {
        await monitor.start(title: 'Online');
      } else {
        await monitor.stop();
      }
      ref.invalidate(myOnDutyProvider(widget.businessId));
      ref.invalidate(teamMembersProvider(widget.businessId));
    } finally {
      if (mounted) setState(() => _togglingDuty = false);
    }
  }

  void _callEntry(AppLocalizations l10n, CallLogEntry entry) {
    final topic = (entry.topic ?? '').trim().isNotEmpty
        ? entry.topic!.trim()
        : entry.missed
        ? l10n.callsMissedCall
        : entry.direction == CallDirection.incoming
        ? l10n.callsDirectionIncoming
        : l10n.callsDirectionOutgoing;
    widget.onOpenOnCall?.call(
      CallLogEntry(
        id: entry.id,
        visitorId: entry.visitorId,
        name: entry.name,
        direction: entry.direction,
        missed: entry.missed,
        verified: entry.verified,
        startedAt: entry.startedAt,
        duration: entry.duration,
        avatarTone: entry.avatarTone,
        topic: topic,
        distanceLabel: entry.distanceLabel,
        counterNoteTag: entry.counterNoteTag,
        counterNote: entry.counterNote,
        history: entry.history,
      ),
    );
  }

  // ===== Mobile =====

  Widget _buildMobile(
    BuildContext context,
    AppLocalizations l10n,
    CounterlineColorTokens colors,
    String localeName, {
    required AsyncValue<List<CallLogEntry>> entriesAsync,
    required List<CallLogEntry> allEntries,
    required List<CallLogEntry> filtered,
    required int missedCount,
    required bool isOnline,
    required DateTime now,
  }) {
    return ColoredBox(
      color: colors.surface,
      child: Column(
        children: [
          _buildMobileHeader(
            context,
            l10n,
            colors,
            isOnline: isOnline,
            totalCount: allEntries.length,
            missedCount: missedCount,
          ),
          Expanded(
            child: entriesAsync.when(
              loading: () => Center(child: CircularProgressIndicator(color: colors.primary)),
              error: (_, _) => _buildErrorState(l10n, colors),
              data: (_) => _buildMobileLog(
                context,
                l10n,
                colors,
                localeName,
                allEntries: allEntries,
                visible: filtered,
                now: now,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileHeader(
    BuildContext context,
    AppLocalizations l10n,
    CounterlineColorTokens colors, {
    required bool isOnline,
    required int totalCount,
    required int missedCount,
  }) {
    return Container(
      key: const Key('calls-header'),
      decoration: BoxDecoration(color: colors.surfaceContainerLowest.withValues(alpha: 0.9)),
      foregroundDecoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 40,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      l10n.callsCounterAvailability,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMd.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Semantics(
                    toggled: isOnline,
                    label: l10n.callsCounterAvailability,
                    child: InkWell(
                      key: const Key('calls-availability-toggle'),
                      borderRadius: BorderRadius.circular(AppRadii.full),
                      onTap: () => _toggleOnline(isOnline),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isOnline ? l10n.statusOnline : l10n.statusAway,
                            style: AppTypography.labelMd.copyWith(
                              color: isOnline ? colors.primary : colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          AnimatedContainer(
                            duration: AppMotion.duration(context, AppMotion.stateChange),
                            curve: AppMotion.stateCurve,
                            width: 44,
                            height: 24,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: isOnline ? colors.primary : colors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(AppRadii.full),
                              border: isOnline ? null : Border.all(color: colors.outlineVariant),
                            ),
                            child: AnimatedAlign(
                              duration: AppMotion.duration(context, AppMotion.stateChange),
                              curve: AppMotion.stateCurve,
                              alignment: isOnline ? Alignment.centerRight : Alignment.centerLeft,
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: colors.surfaceContainerLowest,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: colors.onSurface.withValues(alpha: 0.12),
                                      blurRadius: 2,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 26,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          l10n.callsTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        key: const Key('calls-count-badge'),
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.surfaceVariant,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '$totalCount',
                          style: AppTypography.monoMd.copyWith(color: colors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  l10n.callsSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: AppSpacing.sm),
                _CallSearchField(
                  controller: _search,
                  l10n: l10n,
                  colors: colors,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(height: 26, child: _buildFilterChips(l10n, colors, missedCount)),
                const SizedBox(height: 13),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(AppLocalizations l10n, CounterlineColorTokens colors, int missedCount) {
    Widget chip(_CallFilter filter, Key key, String label) {
      return _CallFilterChip(
        key: key,
        label: label,
        selected: _filter == filter,
        colors: colors,
        onTap: () => setState(() => _filter = filter),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          chip(_CallFilter.all, const Key('calls-filter-all'), l10n.callsFilterAll),
          const SizedBox(width: AppSpacing.xs),
          chip(
            _CallFilter.missed,
            const Key('calls-filter-missed'),
            l10n.callsFilterMissed(missedCount),
          ),
          const SizedBox(width: AppSpacing.xs),
          chip(_CallFilter.incoming, const Key('calls-filter-incoming'), l10n.callsFilterIncoming),
          const SizedBox(width: AppSpacing.xs),
          chip(_CallFilter.outgoing, const Key('calls-filter-outgoing'), l10n.callsFilterOutgoing),
        ],
      ),
    );
  }

  Widget _buildMobileLog(
    BuildContext context,
    AppLocalizations l10n,
    CounterlineColorTokens colors,
    String localeName, {
    required List<CallLogEntry> allEntries,
    required List<CallLogEntry> visible,
    required DateTime now,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 40,
          alignment: Alignment.topLeft,
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 17.5, AppSpacing.lg, 0),
          child: Text(
            l10n.callsRecent,
            style: AppTypography.labelMd.copyWith(color: colors.onSurfaceVariant),
          ),
        ),
        Expanded(
          child: allEntries.isEmpty
              ? _centeredEmpty(
                  AppEmptyState(
                    counterlineIcon: CounterlineIcons.phone,
                    title: l10n.callsEmptyTitle,
                    message: l10n.callsEmptyBody,
                  ),
                )
              : visible.isEmpty
              ? _centeredEmpty(
                  AppEmptyState(
                    counterlineIcon: CounterlineIcons.search,
                    title: l10n.callsNoMatchTitle,
                    message: l10n.callsNoMatchBody,
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final entry = visible[index];
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: colors.outlineVariant.withValues(alpha: 0.5),
                        ),
                        _MobileCallRow(
                          key: Key('call-row-${entry.id}'),
                          entry: entry,
                          l10n: l10n,
                          colors: colors,
                          localeName: localeName,
                          now: now,
                          onCall: () => _callEntry(l10n, entry),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _centeredEmpty(Widget child) => Center(child: child);

  // ===== Desktop =====

  Widget _buildDesktop(
    BuildContext context,
    AppLocalizations l10n,
    CounterlineColorTokens colors,
    String localeName, {
    required AsyncValue<List<CallLogEntry>> entriesAsync,
    required List<CallLogEntry> allEntries,
    required List<CallLogEntry> filtered,
    required double logWidth,
    required DateTime now,
  }) {
    CallLogEntry? selected;
    if (filtered.isNotEmpty) {
      selected = filtered.where((e) => e.id == _selectedId).firstOrNull;
      selected ??= filtered.where((e) => e.missed).firstOrNull ?? filtered.first;
    }
    final missedCount = allEntries.where((e) => e.missed).length;

    return ColoredBox(
      color: colors.background,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: logWidth,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                border: Border(
                  right: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6)),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.only(right: 1),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildDesktopHeader(
                      context,
                      l10n,
                      colors,
                      totalCount: allEntries.length,
                      missedCount: missedCount,
                    ),
                    Expanded(
                      child: entriesAsync.when(
                        loading: () =>
                            Center(child: CircularProgressIndicator(color: colors.primary)),
                        error: (_, _) => _buildErrorState(l10n, colors),
                        data: (_) {
                          if (allEntries.isEmpty) {
                            return _centeredEmpty(
                              AppEmptyState(
                                counterlineIcon: CounterlineIcons.phone,
                                title: l10n.callsEmptyTitle,
                                message: l10n.callsEmptyBody,
                              ),
                            );
                          }
                          if (filtered.isEmpty) {
                            return _centeredEmpty(
                              AppEmptyState(
                                counterlineIcon: CounterlineIcons.search,
                                title: l10n.callsNoMatchTitle,
                                message: l10n.callsNoMatchBody,
                              ),
                            );
                          }
                          return ListView.builder(
                            padding: EdgeInsets.zero,
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final entry = filtered[index];
                              final isSelected = selected?.id == entry.id;
                              return _DesktopCallRow(
                                key: Key('call-row-${entry.id}'),
                                entry: entry,
                                selected: isSelected,
                                showTopBorder: index > 0,
                                l10n: l10n,
                                colors: colors,
                                localeName: localeName,
                                now: now,
                                onTap: () => setState(() => _selectedId = entry.id),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [colors.surface, colors.surface, colors.surfaceContainerLow],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
              child: entriesAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
                data: (_) => _buildDetailPane(context, l10n, colors, localeName, selected, now),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopHeader(
    BuildContext context,
    AppLocalizations l10n,
    CounterlineColorTokens colors, {
    required int totalCount,
    required int missedCount,
  }) {
    return Container(
      key: const Key('calls-header'),
      decoration: BoxDecoration(color: colors.surfaceContainerLowest.withValues(alpha: 0.9)),
      foregroundDecoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6))),
      ),
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 42,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.callsTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
                      ),
                      Text(
                        l10n.callsSubtitleDesktop,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  key: const Key('calls-count-badge'),
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: colors.surfaceVariant, shape: BoxShape.circle),
                  child: Text(
                    '$totalCount',
                    style: AppTypography.monoMd.copyWith(color: colors.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _CallSearchField(
            controller: _search,
            l10n: l10n,
            colors: colors,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(height: 24, child: _buildFilterChips(l10n, colors, missedCount)),
        ],
      ),
    );
  }

  Widget _buildDetailPane(
    BuildContext context,
    AppLocalizations l10n,
    CounterlineColorTokens colors,
    String localeName,
    CallLogEntry? entry,
    DateTime now,
  ) {
    if (entry == null) {
      return Center(
        child: AppEmptyState(
          counterlineIcon: CounterlineIcons.phone,
          title: l10n.callsSelectPrompt,
          message: l10n.callsSelectPromptBody,
        ),
      );
    }
    return SingleChildScrollView(
      key: const Key('calls-detail-pane'),
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSummaryCard(context, l10n, colors, localeName, entry, now),
          const SizedBox(height: AppSpacing.xl),
          _buildDetailCards(context, l10n, colors, localeName, entry, now),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    AppLocalizations l10n,
    CounterlineColorTokens colors,
    String localeName,
    CallLogEntry entry,
    DateTime now,
  ) {
    final day = callDayLabel(entry.startedAt, now, l10n, localeName: localeName);
    final clock = formatCallClock(entry.startedAt, localeName: localeName);
    final subtitleParts = <String>[
      entry.verified ? l10n.callsVerifiedVisitor : l10n.callsUnverifiedVisitor,
      if ((entry.topic ?? '').trim().isNotEmpty) entry.topic!.trim(),
      if ((entry.distanceLabel ?? '').trim().isNotEmpty) entry.distanceLabel!.trim(),
    ];

    return Container(
      key: const Key('call-summary-card'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.xxl),
        boxShadow: [
          BoxShadow(
            color: colors.onSurface.withValues(alpha: 0.05),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
          BoxShadow(color: colors.outlineVariant.withValues(alpha: 0.6), spreadRadius: 1),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 80,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [colors.primary, colors.primaryContainer],
              ),
            ),
            child: Container(
              key: const Key('call-detail-time-pill'),
              height: 26,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.primaryContainer.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(AppRadii.full),
              ),
              child: Text(
                '$day · $clock',
                style: AppTypography.monoMd.copyWith(
                  color: colors.onPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 600;
                final avatar = _DetailAvatar(entry: entry, colors: colors);
                final textColumn = _buildSummaryText(context, l10n, colors, entry, subtitleParts);
                final actions = _buildSummaryActions(context, l10n, colors, entry);

                if (wide) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 80,
                            height: 50,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [Positioned(left: 0, top: -35, child: avatar)],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(child: textColumn),
                          const SizedBox(width: AppSpacing.md),
                          Padding(padding: const EdgeInsets.only(top: 9), child: actions),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _buildMetricTiles(context, l10n, colors, localeName, entry, divided: true),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Transform.translate(offset: const Offset(0, -35), child: avatar),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: textColumn),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Align(alignment: Alignment.centerLeft, child: actions),
                    const SizedBox(height: AppSpacing.lg),
                    _buildMetricTiles(context, l10n, colors, localeName, entry),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryText(
    BuildContext context,
    AppLocalizations l10n,
    CounterlineColorTokens colors,
    CallLogEntry entry,
    List<String> subtitleParts,
  ) {
    final statusLabel = entry.missed
        ? l10n.callsMissedCallStatus
        : entry.direction == CallDirection.incoming
        ? l10n.callsIncomingCallStatus
        : l10n.callsOutgoingCallStatus;
    final statusIcon = entry.missed
        ? CounterlineIcons.missed
        : entry.direction == CallDirection.incoming
        ? CounterlineIcons.incoming
        : CounterlineIcons.outgoing;
    final statusBackground = entry.missed ? colors.errorContainer : colors.surfaceVariant;
    final statusForeground = entry.missed ? colors.onErrorContainer : colors.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            Text(entry.name, style: AppTypography.headlineLg.copyWith(color: colors.onSurface)),
            Container(
              key: const Key('call-detail-status-chip'),
              height: 24,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              decoration: BoxDecoration(
                color: statusBackground,
                borderRadius: BorderRadius.circular(AppRadii.full),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CounterlineIcon(statusIcon, size: 14, color: statusForeground),
                  const SizedBox(width: AppSpacing.xs),
                  Text(statusLabel, style: AppTypography.labelMd.copyWith(color: statusForeground)),
                ],
              ),
            ),
          ],
        ),
        Text(
          subtitleParts.join(' · '),
          style: AppTypography.bodyMd.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _buildSummaryActions(
    BuildContext context,
    AppLocalizations l10n,
    CounterlineColorTokens colors,
    CallLogEntry entry,
  ) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        _DetailActionPill(
          key: const Key('call-detail-open-chat'),
          label: l10n.customersOpenChat,
          icon: CounterlineIcons.chat,
          background: colors.surfaceVariant,
          foreground: colors.primary,
          boxShadow: [BoxShadow(color: colors.primary.withValues(alpha: 0.2), spreadRadius: 1)],
          onTap: () => widget.onOpenChat?.call(entry),
        ),
        _DetailActionPill(
          key: const Key('call-detail-call-back'),
          label: l10n.callsActionCallBack,
          icon: CounterlineIcons.phone,
          background: colors.primary,
          foreground: colors.onPrimary,
          horizontalPadding: AppSpacing.lg,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
          onTap: () => widget.onOpenOnCall?.call(entry),
        ),
      ],
    );
  }

  Widget _buildMetricTiles(
    BuildContext context,
    AppLocalizations l10n,
    CounterlineColorTokens colors,
    String localeName,
    CallLogEntry entry, {
    bool divided = false,
  }) {
    final directionLabel = entry.missed
        ? l10n.callsMissed
        : entry.direction == CallDirection.incoming
        ? l10n.callsDirectionIncoming
        : l10n.callsDirectionOutgoing;
    final tiles = [
      _MetricTile(
        key: const Key('call-metric-direction'),
        label: l10n.callsMetricDirection,
        value: directionLabel,
        valueColor: entry.missed ? colors.error : colors.onSurface,
        colors: colors,
      ),
      _MetricTile(
        key: const Key('call-metric-ring-time'),
        label: l10n.callsMetricRingTime,
        value: formatCallClock(entry.startedAt, localeName: localeName),
        valueColor: colors.onSurface,
        colors: colors,
      ),
      _MetricTile(
        key: const Key('call-metric-audio-quality'),
        label: l10n.callsMetricAudioQuality,
        value: entry.missed ? l10n.callsAudioUnanswered : l10n.callsAudioHdVoice,
        valueColor: colors.onSurface,
        colors: colors,
      ),
    ];
    final grid = LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 520) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: tiles[0]),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: tiles[1]),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: tiles[2]),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            tiles[0],
            const SizedBox(height: AppSpacing.sm),
            tiles[1],
            const SizedBox(height: AppSpacing.sm),
            tiles[2],
          ],
        );
      },
    );
    if (!divided) return grid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(height: 1, color: colors.outlineVariant.withValues(alpha: 0.5)),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: grid,
        ),
      ],
    );
  }

  Widget _buildDetailCards(
    BuildContext context,
    AppLocalizations l10n,
    CounterlineColorTokens colors,
    String localeName,
    CallLogEntry entry,
    DateTime now,
  ) {
    final historyCard = _buildHistoryCard(context, l10n, colors, localeName, entry);
    final noteCard = _buildNoteCard(l10n, colors, entry);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 600) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: historyCard),
                const SizedBox(width: AppSpacing.xl),
                Expanded(child: noteCard),
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            historyCard,
            const SizedBox(height: AppSpacing.xl),
            noteCard,
          ],
        );
      },
    );
  }

  Widget _buildHistoryCard(
    BuildContext context,
    AppLocalizations l10n,
    CounterlineColorTokens colors,
    String localeName,
    CallLogEntry entry,
  ) {
    final events = entry.effectiveHistory;
    final children = <Widget>[];
    for (var i = 0; i < events.length; i++) {
      if (i > 0) {
        children.add(
          Divider(height: 1, thickness: 1, color: colors.outlineVariant.withValues(alpha: 0.5)),
        );
      }
      children.add(_buildHistoryEntry(l10n, colors, localeName, events[i]));
    }

    return _DetailCard(
      key: const Key('call-history-card'),
      colors: colors,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.callsHistoryTitle(entry.name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                l10n.callsHistoryCount(events.length),
                style: AppTypography.monoMd.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ...children,
        ],
      ),
    );
  }

  Widget _buildHistoryEntry(
    AppLocalizations l10n,
    CounterlineColorTokens colors,
    String localeName,
    CallHistoryEvent event,
  ) {
    final (title, subtitle, icon, titleColor, iconColor) = switch (event.kind) {
      CallHistoryKind.missedIncoming => (
        l10n.callsHistoryMissedIncoming,
        l10n.callsHistoryUnansweredSub,
        CounterlineIcons.missed,
        colors.error,
        colors.error,
      ),
      CallHistoryKind.incoming => (
        l10n.callsHistoryIncoming,
        l10n.callsHistoryHdSub,
        CounterlineIcons.incoming,
        colors.onSurface,
        colors.primary,
      ),
      CallHistoryKind.outgoing => (
        l10n.callsHistoryOutgoing,
        l10n.callsHistoryHdSub,
        CounterlineIcons.outgoing,
        colors.onSurface,
        colors.primary,
      ),
      CallHistoryKind.chat => (
        l10n.callsHistoryFollowedUp,
        event.subtitle ?? '',
        CounterlineIcons.incoming,
        colors.onSurface,
        colors.primary,
      ),
    };
    final subtitleLines = subtitle.isEmpty ? 0 : subtitle.split('\n').length;
    final timeTop = subtitleLines <= 1 ? 7.0 : 15.0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: CounterlineIcon(icon, size: 16, color: iconColor, strokeWidth: 2),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.labelMd.copyWith(color: titleColor)),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Padding(
            padding: EdgeInsets.only(top: timeTop),
            child: Text(
              formatCallClock(event.at, localeName: localeName),
              style: AppTypography.monoMd.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteCard(AppLocalizations l10n, CounterlineColorTokens colors, CallLogEntry entry) {
    final note = (entry.counterNote ?? '').trim();
    final tag = (entry.counterNoteTag ?? '').trim();
    return _DetailCard(
      key: const Key('call-note-card'),
      colors: colors,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.customersCounterNote,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                ),
              ),
              if (tag.isNotEmpty) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(tag, style: AppTypography.monoMd.copyWith(color: colors.onSurfaceVariant)),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 104),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(AppRadii.xl),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.callsReasonForCall,
                  style: AppTypography.labelMd.copyWith(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  note.isNotEmpty ? note : l10n.callNoNotes,
                  style: AppTypography.bodyMd.copyWith(
                    color: note.isNotEmpty ? colors.onSurface : colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(AppLocalizations l10n, CounterlineColorTokens colors) {
    return Center(
      child: AppEmptyState(
        counterlineIcon: CounterlineIcons.phone,
        title: l10n.error,
        message: l10n.callsLoadErrorBody,
        action: AppPrimaryButton(
          label: l10n.retry,
          expand: false,
          onPressed: () {
            ref.invalidate(callLogProvider(widget.businessId));
          },
        ),
      ),
    );
  }
}

class _CallSearchField extends StatelessWidget {
  const _CallSearchField({
    required this.controller,
    required this.l10n,
    required this.colors,
    required this.onChanged,
  });

  final TextEditingController controller;
  final AppLocalizations l10n;
  final CounterlineColorTokens colors;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final textStyle = AppTypography.bodyMd.copyWith(
      fontSize: 14,
      height: 17.64 / 14,
      letterSpacing: 0,
      color: colors.onSurface,
    );
    return Container(
      height: 28,
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadii.full),
      ),
      child: Row(
        children: [
          const SizedBox(width: AppSpacing.md),
          CounterlineIcon(
            CounterlineIcons.search,
            size: 16,
            color: colors.onSurfaceVariant,
            semanticLabel: l10n.callsSearchLabel,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: TextField(
              key: const Key('calls-search-field'),
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: textStyle,
              cursorColor: colors.primary,
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: l10n.callsSearchHint,
                hintStyle: textStyle.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
        ],
      ),
    );
  }
}

class _CallFilterChip extends StatelessWidget {
  const _CallFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final CounterlineColorTokens colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? colors.primary : colors.surfaceContainerLow,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 24,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            label,
            style: AppTypography.labelMd.copyWith(
              color: selected ? colors.onPrimary : colors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailAvatar extends StatelessWidget {
  const _DetailAvatar({required this.entry, required this.colors});

  final CallLogEntry entry;
  final CounterlineColorTokens colors;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (entry.avatarTone) {
      CallAvatarTone.orange => (colors.secondaryContainer, colors.onSecondaryContainer),
      CallAvatarTone.pink => (colors.tertiaryContainer, colors.onTertiaryContainer),
      CallAvatarTone.pine || CallAvatarTone.flat => (colors.surfaceVariant, colors.primary),
    };
    return Container(
      width: 80,
      height: 80,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        boxShadow: [
          const BoxShadow(
            color: Color(0x1A000000),
            offset: Offset(0, 2),
            blurRadius: 4,
            spreadRadius: -2,
          ),
          const BoxShadow(
            color: Color(0x1A000000),
            offset: Offset(0, 4),
            blurRadius: 6,
            spreadRadius: -1,
          ),
          BoxShadow(color: colors.surfaceContainerLowest, spreadRadius: 4),
        ],
      ),
      child: Text(
        callInitials(entry.name),
        style: AppTypography.headlineLg.copyWith(color: foreground),
      ),
    );
  }
}

class _DetailActionPill extends StatelessWidget {
  const _DetailActionPill({
    super.key,
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.horizontalPadding = AppSpacing.md,
    this.boxShadow = const [],
  });

  final String label;
  final CounterlineIconName icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;
  final double horizontalPadding;
  final List<BoxShadow> boxShadow;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.full),
        boxShadow: boxShadow,
      ),
      child: Material(
        color: Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 32,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CounterlineIcon(icon, size: 16, color: foreground),
                  const SizedBox(width: AppSpacing.xs),
                  Text(label, style: AppTypography.labelMd.copyWith(color: foreground)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    super.key,
    required this.label,
    required this.value,
    required this.valueColor,
    required this.colors,
  });

  final String label;
  final String value;
  final Color valueColor;
  final CounterlineColorTokens colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(AppRadii.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelMd.copyWith(color: colors.onSurfaceVariant),
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.titleMd.copyWith(color: valueColor),
          ),
        ],
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({super.key, required this.colors, required this.child});

  final CounterlineColorTokens colors;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 179),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.xxl),
        boxShadow: [
          BoxShadow(
            color: colors.onSurface.withValues(alpha: 0.05),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
          BoxShadow(color: colors.outlineVariant.withValues(alpha: 0.6), spreadRadius: 1),
        ],
      ),
      child: child,
    );
  }
}

class _CallAvatar extends StatelessWidget {
  const _CallAvatar({required this.entry, required this.colors});

  final CallLogEntry entry;
  final CounterlineColorTokens colors;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (entry.avatarTone) {
      CallAvatarTone.orange => (colors.secondaryContainer, colors.onSecondaryContainer),
      CallAvatarTone.pink => (colors.tertiaryContainer, colors.onTertiaryContainer),
      CallAvatarTone.pine => (colors.surfaceVariant, colors.primary),
      CallAvatarTone.flat => (Colors.transparent, colors.onSurfaceVariant),
    };
    final badgeColor = entry.verified ? colors.verified : colors.secondary;
    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (entry.avatarTone != CallAvatarTone.flat)
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: background, shape: BoxShape.circle),
              child: Text(
                callInitials(entry.name),
                style: AppTypography.labelMd.copyWith(color: foreground),
              ),
            ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 16,
              height: 16,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: badgeColor, shape: BoxShape.circle),
              child: entry.verified
                  ? CounterlineIcon(
                      CounterlineIcons.check,
                      size: 10,
                      color: colors.onPrimary,
                      strokeWidth: 3.2,
                    )
                  : Text(
                      '?',
                      style: AppTypography.labelSm.copyWith(
                        color: colors.onPrimary,
                        fontSize: 10,
                        height: 1,
                        letterSpacing: 0,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileCallRow extends StatelessWidget {
  const _MobileCallRow({
    super.key,
    required this.entry,
    required this.l10n,
    required this.colors,
    required this.localeName,
    required this.now,
    required this.onCall,
  });

  final CallLogEntry entry;
  final AppLocalizations l10n;
  final CounterlineColorTokens colors;
  final String localeName;
  final DateTime now;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final foreground = entry.missed ? colors.error : colors.onSurface;
    final sublineColor = entry.missed ? colors.error : colors.onSurfaceVariant;
    final directionIcon = entry.missed
        ? CounterlineIcons.missed
        : entry.direction == CallDirection.incoming
        ? CounterlineIcons.incoming
        : CounterlineIcons.outgoing;

    return SizedBox(
      height: 68,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _CallAvatar(entry: entry, colors: colors),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleMd.copyWith(color: foreground),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      CounterlineIcon(directionIcon, size: 14, color: sublineColor, strokeWidth: 2),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          callMobileSubline(entry, now, l10n, localeName: localeName),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySm.copyWith(color: sublineColor),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Semantics(
              button: true,
              label: l10n.callsCallAction(entry.name),
              child: Material(
                color: colors.surfaceVariant,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: Key('call-row-action-${entry.id}'),
                  onTap: onCall,
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: Center(
                      child: CounterlineIcon(
                        CounterlineIcons.phone,
                        size: 16,
                        color: colors.primary,
                        strokeWidth: 2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DesktopCallRow extends StatelessWidget {
  const _DesktopCallRow({
    super.key,
    required this.entry,
    required this.selected,
    required this.showTopBorder,
    required this.l10n,
    required this.colors,
    required this.localeName,
    required this.now,
    required this.onTap,
  });

  final CallLogEntry entry;
  final bool selected;
  final bool showTopBorder;
  final AppLocalizations l10n;
  final CounterlineColorTokens colors;
  final String localeName;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = entry.missed ? colors.error : colors.onSurface;
    final sublineColor = entry.missed ? colors.error : colors.onSurfaceVariant;
    final directionIcon = entry.missed
        ? CounterlineIcons.missed
        : entry.direction == CallDirection.incoming
        ? CounterlineIcons.incoming
        : CounterlineIcons.outgoing;
    final borderColor = colors.outlineVariant.withValues(alpha: 0.5);

    return SizedBox(
      height: showTopBorder ? 69 : 68,
      child: ColoredBox(
        color: selected ? colors.surfaceContainerLowest : Colors.transparent,
        child: Column(
          children: [
            if (showTopBorder) Container(height: 1, color: borderColor),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: selected ? Border(left: BorderSide(color: borderColor, width: 4)) : null,
                ),
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: selected ? AppSpacing.lg + AppSpacing.xs : AppSpacing.lg,
                      right: AppSpacing.lg,
                    ),
                    child: Row(
                      children: [
                        _CallAvatar(entry: entry, colors: colors),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      entry.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.titleMd.copyWith(color: foreground),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Text(
                                    callDesktopTrailing(entry, now, l10n, localeName: localeName),
                                    style: AppTypography.monoMd.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  CounterlineIcon(
                                    directionIcon,
                                    size: 16,
                                    color: sublineColor,
                                    strokeWidth: 2,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Expanded(
                                    child: Text(
                                      callDesktopSubline(entry, now, l10n, localeName: localeName),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.bodySm.copyWith(color: sublineColor),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
