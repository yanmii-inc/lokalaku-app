// Counterline Customers directory (TASK-MOB-048): mobile plain grid + desktop
// split directory/detail. The list is derived from the existing conversation
// and callback providers (no new backend endpoints); search and verification
// filters are deterministic over that data.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/callback_repository.dart';
import '../data/chat_models.dart';
import '../data/chat_repository.dart';
import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';
import 'callback_detail_screen.dart';
import 'conversation_screen.dart';
import 'counterline_queue.dart';

enum CustomerFilter { all, verified, unverified }

/// One customer/visitor record merged from conversations and callbacks that
/// share the same visitor id.
class CustomerRecord {
  const CustomerRecord({
    required this.visitorId,
    required this.name,
    required this.verified,
    required this.contact,
    required this.conversations,
    required this.callbacks,
  });

  /// Visitor id, or `callback:<id>` for a callback without a visitor id.
  final String visitorId;

  /// Display name; empty when the source rows carry no name.
  final String name;
  final bool verified;
  final String contact;

  /// Newest activity first.
  final List<Conversation> conversations;

  /// Newest activity first.
  final List<Callback> callbacks;

  int get visits => conversations.length;

  Conversation? get latestConversation => conversations.isEmpty ? null : conversations.first;

  Callback? get latestCallback => callbacks.isEmpty ? null : callbacks.first;

  /// Latest callback note, if any, used as the customer's primary topic.
  String get topic {
    for (final cb in callbacks) {
      final note = (cb.note ?? '').trim();
      if (note.isNotEmpty) return note;
    }
    return '';
  }

  DateTime? get lastActivityAt {
    DateTime? latest;
    void consider(DateTime? t) {
      if (t != null && (latest == null || t.isAfter(latest!))) latest = t;
    }

    for (final c in conversations) {
      consider(c.lastMessageAt ?? c.createdAt);
    }
    for (final cb in callbacks) {
      consider(cb.createdAt);
    }
    return latest;
  }

  DateTime? get firstSeenAt {
    DateTime? earliest;
    void consider(DateTime? t) {
      if (t != null && (earliest == null || t.isBefore(earliest!))) {
        earliest = t;
      }
    }

    for (final c in conversations) {
      consider(c.createdAt ?? c.lastMessageAt);
    }
    for (final cb in callbacks) {
      consider(cb.createdAt);
    }
    return earliest;
  }
}

class _CustomerDraft {
  _CustomerDraft(this.visitorId);

  final String visitorId;
  final conversations = <Conversation>[];
  final callbacks = <Callback>[];
}

int _byConversationActivity(Conversation a, Conversation b) {
  final ta = a.lastMessageAt ?? a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  final tb = b.lastMessageAt ?? b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  return tb.compareTo(ta);
}

int _byCallbackActivity(Callback a, Callback b) {
  final ta = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  final tb = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  return tb.compareTo(ta);
}

/// Builds the deterministic customer directory from the frozen conversation
/// and callback lists. Conversations and callbacks with the same visitor id
/// fold into one record; a callback with no visitor id stays its own record.
List<CustomerRecord> buildCustomerRecords({
  required List<Conversation> conversations,
  required List<Callback> callbacks,
}) {
  final grouped = <String, _CustomerDraft>{};
  _CustomerDraft ensure(String visitorId) =>
      grouped.putIfAbsent(visitorId, () => _CustomerDraft(visitorId));

  for (final c in conversations) {
    ensure(c.visitorId).conversations.add(c);
  }
  for (final cb in callbacks) {
    final vid = (cb.visitorId ?? '').trim();
    final key = vid.isNotEmpty ? vid : 'callback:${cb.id}';
    ensure(key).callbacks.add(cb);
  }

  final records = <CustomerRecord>[];
  for (final draft in grouped.values) {
    draft.conversations.sort(_byConversationActivity);
    draft.callbacks.sort(_byCallbackActivity);

    String name = '';
    for (final c in draft.conversations) {
      final n = (c.visitorName ?? '').trim();
      if (n.isNotEmpty) {
        name = n;
        break;
      }
    }
    if (name.isEmpty) {
      for (final cb in draft.callbacks) {
        final n = cb.name.trim();
        if (n.isNotEmpty) {
          name = n;
          break;
        }
      }
    }

    var verified = false;
    for (final c in draft.conversations) {
      if (isConversationVerified(c)) {
        verified = true;
        break;
      }
    }
    if (!verified) {
      for (final cb in draft.callbacks) {
        if (isCallbackVerified(cb)) {
          verified = true;
          break;
        }
      }
    }

    String contact = '';
    for (final c in draft.conversations) {
      final v = (c.visitorContact ?? '').trim();
      if (v.isNotEmpty) {
        contact = v;
        break;
      }
    }
    if (contact.isEmpty) {
      for (final cb in draft.callbacks) {
        final v = cb.phone.trim();
        if (v.isNotEmpty) {
          contact = v;
          break;
        }
      }
    }

    records.add(
      CustomerRecord(
        visitorId: draft.visitorId,
        name: name,
        verified: verified,
        contact: contact,
        conversations: List.unmodifiable(draft.conversations),
        callbacks: List.unmodifiable(draft.callbacks),
      ),
    );
  }

  records.sort((a, b) {
    final ta = a.lastActivityAt;
    final tb = b.lastActivityAt;
    if (ta != null && tb != null) {
      final cmp = tb.compareTo(ta);
      if (cmp != 0) return cmp;
    } else if (ta != null) {
      return -1;
    } else if (tb != null) {
      return 1;
    }
    final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    if (byName != 0) return byName;
    return a.visitorId.compareTo(b.visitorId);
  });

  return List.unmodifiable(records);
}

/// Matches a customer name, contact, callback note (topic), or conversation
/// visitor name; empty query matches everything.
bool customerMatchesQuery(CustomerRecord record, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  final haystack = <String>[
    record.name,
    record.contact,
    for (final cb in record.callbacks) cb.note ?? '',
    for (final c in record.conversations) c.visitorName ?? '',
  ].join(' ').toLowerCase();
  return haystack.contains(q);
}

class CustomersDirectory extends ConsumerStatefulWidget {
  const CustomersDirectory({super.key, required this.businessId, this.onOpenConversation});

  final String businessId;
  final ValueChanged<Conversation>? onOpenConversation;

  @override
  ConsumerState<CustomersDirectory> createState() => _CustomersDirectoryState();
}

class _CustomersDirectoryState extends ConsumerState<CustomersDirectory> {
  static const double _splitBreakpoint = 720;

  final _search = TextEditingController();
  CustomerFilter _filter = CustomerFilter.all;
  String? _selectedId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final conversationsAsync = ref.watch(conversationsProvider(widget.businessId));
    final callbacksAsync = ref.watch(callbacksProvider(widget.businessId));
    final loading = conversationsAsync.isLoading && callbacksAsync.isLoading;
    final hasError = conversationsAsync.hasError || callbacksAsync.hasError;
    final records = loading || hasError
        ? const <CustomerRecord>[]
        : buildCustomerRecords(
            conversations: conversationsAsync.valueOrNull ?? const <Conversation>[],
            callbacks: callbacksAsync.valueOrNull ?? const <Callback>[],
          );
    final verifiedCount = records.where((r) => r.verified).length;
    final unverifiedCount = records.length - verifiedCount;
    final visible = records.where((r) {
      if (_filter == CustomerFilter.verified && !r.verified) return false;
      if (_filter == CustomerFilter.unverified && r.verified) return false;
      return customerMatchesQuery(r, _search.text);
    }).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final split = constraints.maxWidth >= _splitBreakpoint;
        if (split) {
          CustomerRecord? selected;
          if (visible.isNotEmpty) {
            selected = visible.firstWhere(
              (r) => r.visitorId == _selectedId,
              orElse: () => visible.first,
            );
          }
          return ColoredBox(
            color: colors.background,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: constraints.maxWidth >= 1000 ? 380 : 300,
                  child: ColoredBox(
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                    child: Column(
                      children: [
                        _header(
                          context,
                          l10n,
                          total: records.length,
                          verified: verifiedCount,
                          unverified: unverifiedCount,
                          split: true,
                        ),
                        Expanded(
                          child: _listArea(
                            context,
                            l10n,
                            loading: loading,
                            hasError: hasError,
                            visible: visible,
                            selectedId: selected?.visitorId,
                            split: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
                Expanded(
                  child: _detailPane(context, l10n, selected, loading: loading, hasError: hasError),
                ),
              ],
            ),
          );
        }

        return ColoredBox(
          color: colors.background,
          child: Column(
            children: [
              _header(
                context,
                l10n,
                total: records.length,
                verified: verifiedCount,
                unverified: unverifiedCount,
                split: false,
              ),
              Expanded(
                child: _listArea(
                  context,
                  l10n,
                  loading: loading,
                  hasError: hasError,
                  visible: visible,
                  selectedId: null,
                  split: false,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _header(
    BuildContext context,
    AppLocalizations l10n, {
    required int total,
    required int verified,
    required int unverified,
    required bool split,
  }) {
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(split ? AppRadii.full : AppRadii.md);
    return Container(
      key: const Key('customers-header'),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest.withValues(alpha: 0.94),
        border: Border(bottom: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    l10n.customersTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  key: const Key('customers-count'),
                  constraints: const BoxConstraints(minWidth: 24),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.surfaceVariant,
                    borderRadius: BorderRadius.circular(split ? AppRadii.full : AppRadii.sm),
                  ),
                  child: Text(
                    '$total',
                    style: AppTypography.monoMd.copyWith(color: colors.primary),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const Spacer(),
                Flexible(
                  child: Text(
                    l10n.customersLocalVisitors,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
            child: TextField(
              key: const Key('customers-search'),
              controller: _search,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              style: AppTypography.bodyMd.copyWith(color: colors.onSurface),
              decoration: InputDecoration(
                hintText: l10n.customersSearchHint,
                hintStyle: AppTypography.bodyMd.copyWith(color: colors.onSurfaceVariant),
                prefixIcon: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.md,
                    end: AppSpacing.sm,
                  ),
                  child: CounterlineIcon(
                    CounterlineIcons.search,
                    size: 18,
                    color: colors.onSurfaceVariant,
                    semanticLabel: l10n.customersSearchLabel,
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                isDense: true,
                filled: true,
                fillColor: colors.surfaceContainerLow,
                contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: radius,
                  borderSide: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: radius,
                  borderSide: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: radius,
                  borderSide: BorderSide(color: scheme.primary, width: 1.75),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                _filterPill(
                  context,
                  key: const Key('customers-filter-all'),
                  label: l10n.customersFilterAll(total),
                  selected: _filter == CustomerFilter.all,
                  onTap: () => setState(() => _filter = CustomerFilter.all),
                ),
                _filterPill(
                  context,
                  key: const Key('customers-filter-verified'),
                  label: l10n.customersFilterVerified(verified),
                  selected: _filter == CustomerFilter.verified,
                  onTap: () => setState(() => _filter = CustomerFilter.verified),
                ),
                _filterPill(
                  context,
                  key: const Key('customers-filter-unverified'),
                  label: l10n.customersFilterUnverified(unverified),
                  selected: _filter == CustomerFilter.unverified,
                  onTap: () => setState(() => _filter = CustomerFilter.unverified),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterPill(
    BuildContext context, {
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.counterlineColors;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(AppRadii.full),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
            decoration: BoxDecoration(
              color: selected ? scheme.primary : colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadii.full),
              border: Border.all(
                color: selected ? scheme.primary : colors.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: Text(
              label,
              style: AppTypography.labelMd.copyWith(
                color: selected ? scheme.onPrimary : colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _listArea(
    BuildContext context,
    AppLocalizations l10n, {
    required bool loading,
    required bool hasError,
    required List<CustomerRecord> visible,
    required String? selectedId,
    required bool split,
  }) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (hasError) {
      return SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.only(top: split ? 24 : 48),
          child: AppEmptyState(
            key: const Key('customers-error'),
            counterlineIcon: CounterlineIcons.customers,
            title: l10n.error,
            action: AppSecondaryButton(
              key: const Key('customers-retry'),
              label: l10n.retry,
              onPressed: () {
                ref.invalidate(conversationsProvider(widget.businessId));
                ref.invalidate(callbacksProvider(widget.businessId));
              },
            ),
          ),
        ),
      );
    }
    if (visible.isEmpty) {
      final filtered = _filter != CustomerFilter.all || _search.text.trim().isNotEmpty;
      return SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.only(top: split ? 24 : 64),
          child: AppEmptyState(
            key: const Key('customers-empty'),
            counterlineIcon: CounterlineIcons.customers,
            title: filtered ? l10n.customersNoMatchTitle : l10n.customersEmptyTitle,
            message: filtered ? l10n.customersNoMatchBody : l10n.shellCustomersEmpty,
          ),
        ),
      );
    }
    if (!split) {
      return GridView.builder(
        key: const Key('customers-grid'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: AppSpacing.sm,
          mainAxisSpacing: AppSpacing.lg,
          mainAxisExtent: 132,
        ),
        itemCount: visible.length,
        itemBuilder: (context, i) => _gridTile(context, l10n, visible[i]),
      );
    }
    return ListView.separated(
      key: const Key('customers-list'),
      padding: EdgeInsets.zero,
      itemCount: visible.length,
      separatorBuilder: (_, __) => Divider(
        height: 1,
        thickness: 1,
        color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5),
      ),
      itemBuilder: (context, i) =>
          _listRow(context, l10n, visible[i], selected: visible[i].visitorId == selectedId),
    );
  }

  Widget _gridTile(BuildContext context, AppLocalizations l10n, CustomerRecord r) {
    final colors = context.counterlineColors;
    final name = _displayName(l10n, r);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('customer-tile-${r.visitorId}'),
        borderRadius: BorderRadius.circular(AppRadii.card),
        onTap: () => _openCustomer(context, r),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _CustomerAvatar(
                name: name,
                verified: r.verified,
                size: 64,
                semanticLabel: r.verified ? l10n.visitorVerified : l10n.visitorUnverified,
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.labelLg.copyWith(color: colors.onSurface),
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                width: double.infinity,
                child: Text(
                  _gridSubtitle(l10n, r),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySm.copyWith(
                    color: colors.onSurfaceVariant.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _listRow(
    BuildContext context,
    AppLocalizations l10n,
    CustomerRecord r, {
    required bool selected,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.counterlineColors;
    final name = _displayName(l10n, r);
    return Material(
      color: selected ? colors.surfaceContainerLowest : Colors.transparent,
      child: InkWell(
        key: Key('customer-row-${r.visitorId}'),
        onTap: () => setState(() => _selectedId = r.visitorId),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: selected ? scheme.primary : Colors.transparent, width: 4),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          child: Row(
            children: [
              _CustomerAvatar(
                name: name,
                verified: r.verified,
                size: 44,
                semanticLabel: r.verified ? l10n.visitorVerified : l10n.visitorUnverified,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          _visitLabel(l10n, r),
                          maxLines: 1,
                          style: AppTypography.monoSm.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _listSubtitle(l10n, r),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailPane(
    BuildContext context,
    AppLocalizations l10n,
    CustomerRecord? selected, {
    required bool loading,
    required bool hasError,
  }) {
    final colors = context.counterlineColors;
    final Widget child;
    if (loading) {
      child = const Center(child: CircularProgressIndicator());
    } else if (hasError) {
      child = Center(
        child: AppEmptyState(
          key: const Key('customer-detail-empty'),
          counterlineIcon: CounterlineIcons.customers,
          title: l10n.error,
          action: AppSecondaryButton(
            key: const Key('customer-detail-retry'),
            label: l10n.retry,
            onPressed: () {
              ref.invalidate(conversationsProvider(widget.businessId));
              ref.invalidate(callbacksProvider(widget.businessId));
            },
          ),
        ),
      );
    } else if (selected == null) {
      child = Center(
        child: AppEmptyState(
          key: const Key('customer-detail-empty'),
          counterlineIcon: CounterlineIcons.customers,
          title: l10n.customersSelectPrompt,
          message: l10n.customersSelectPromptBody,
        ),
      );
    } else {
      child = _detailBody(context, l10n, selected);
    }
    return Container(
      key: const Key('customer-detail-pane'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colors.background, colors.background, colors.surfaceContainerLow],
        ),
      ),
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: child,
    );
  }

  Widget _detailBody(BuildContext context, AppLocalizations l10n, CustomerRecord r) {
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final name = _displayName(l10n, r);
    final verifiedLabel = r.verified
        ? l10n.customersVerifiedCustomer
        : l10n.customersUnverifiedVisitor;
    final latestConv = r.latestConversation;
    final firstSeen = r.firstSeenAt;
    final topicText = r.topic.isNotEmpty ? r.topic : l10n.customersNoTopic;

    return ListView(
      key: const Key('customer-detail'),
      padding: EdgeInsets.zero,
      children: [
        AppSurface(
          key: const Key('customer-profile-card'),
          padding: EdgeInsets.zero,
          radius: AppRadii.xxl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 72,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                alignment: Alignment.centerRight,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [colors.primary, colors.primaryContainer]),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadii.xxl)),
                ),
                child: firstSeen == null
                    ? null
                    : Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius: BorderRadius.circular(AppRadii.full),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                        ),
                        child: Text(
                          l10n.customersFirstSeen(_formatWhen(localeName, firstSeen)),
                          style: AppTypography.monoSm.copyWith(color: colors.onPrimary),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final info = Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _CustomerAvatar(
                              name: name,
                              verified: r.verified,
                              size: 72,
                              semanticLabel: r.verified
                                  ? l10n.visitorVerified
                                  : l10n.visitorUnverified,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    spacing: AppSpacing.sm,
                                    runSpacing: AppSpacing.xs,
                                    children: [
                                      Text(
                                        name,
                                        style: AppTypography.headlineLg.copyWith(
                                          color: colors.onSurface,
                                        ),
                                      ),
                                      AppVerificationBadge(
                                        key: const Key('customer-detail-badge'),
                                        verified: r.verified,
                                        label: verifiedLabel,
                                        compact: true,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    r.contact.isNotEmpty ? r.contact : l10n.customersNoContact,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.bodyMd.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                        final openChat = FilledButton.icon(
                          key: const Key('customer-open-chat'),
                          onPressed: latestConv == null
                              ? null
                              : () => _openConversation(context, latestConv),
                          style: FilledButton.styleFrom(
                            backgroundColor: scheme.primary,
                            foregroundColor: scheme.onPrimary,
                            minimumSize: const Size(48, 40),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.sm,
                            ),
                            shape: const StadiumBorder(),
                            textStyle: AppTypography.labelMd,
                          ),
                          icon: CounterlineIcon(
                            CounterlineIcons.activeChat,
                            size: 16,
                            color: latestConv == null ? scheme.onSurfaceVariant : scheme.onPrimary,
                          ),
                          label: Text(l10n.customersOpenChat),
                        );
                        if (constraints.maxWidth < 520) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              info,
                              const SizedBox(height: AppSpacing.md),
                              openChat,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: info),
                            const SizedBox(width: AppSpacing.md),
                            openChat,
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Container(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.5)),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _metric(
                              context,
                              l10n.customersVisitsLabel,
                              _visitLabel(l10n, r),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(child: _metric(context, l10n.customersPrimaryTopic, topicText)),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: _metric(
                              context,
                              l10n.sharedLocationTitle,
                              l10n.customersNotShared,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        LayoutBuilder(
          builder: (context, constraints) {
            final interactions = _interactionsCard(context, l10n, r, localeName);
            final media = _mediaNotesCard(context, l10n, r.topic);
            if (constraints.maxWidth >= 620) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: interactions),
                  const SizedBox(width: AppSpacing.xl),
                  Expanded(child: media),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                interactions,
                const SizedBox(height: AppSpacing.lg),
                media,
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _metric(BuildContext context, String label, String value) {
    final colors = context.counterlineColors;
    return AppSurface(
      tone: AppSurfaceTone.quiet,
      radius: AppRadii.md,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelMd.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.titleMd.copyWith(color: colors.onSurface),
          ),
        ],
      ),
    );
  }

  Widget _interactionsCard(
    BuildContext context,
    AppLocalizations l10n,
    CustomerRecord r,
    String localeName,
  ) {
    final colors = context.counterlineColors;
    final rows = _interactionRows(context, l10n, r, localeName);
    return AppSurface(
      key: const Key('customer-recent-interactions'),
      radius: AppRadii.xxl,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.customersRecentInteractions,
            style: AppTypography.titleMd.copyWith(color: colors.onSurface),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (rows.isEmpty)
            Text(
              l10n.customersNoInteractions,
              style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
            )
          else
            ...rows,
        ],
      ),
    );
  }

  List<Widget> _interactionRows(
    BuildContext context,
    AppLocalizations l10n,
    CustomerRecord r,
    String localeName,
  ) {
    final colors = context.counterlineColors;
    final entries = <_Interaction>[];
    for (final c in r.conversations) {
      final contact = (c.visitorContact ?? '').trim();
      entries.add(
        _Interaction(
          when: c.lastMessageAt ?? c.createdAt,
          title: l10n.customersChatThread,
          subtitle: contact.isNotEmpty
              ? contact
              : (c.isOpen ? l10n.conversationStatusActive : l10n.conversationStatusResolved),
        ),
      );
    }
    for (final cb in r.callbacks) {
      final note = (cb.note ?? '').trim();
      final phone = cb.phone.trim();
      entries.add(
        _Interaction(
          when: cb.createdAt,
          title: l10n.customersCallbackRequest,
          subtitle: note.isNotEmpty
              ? note
              : (phone.isNotEmpty
                    ? phone
                    : (cb.isNew ? l10n.callbackStatusNew : l10n.callbackStatusHandled)),
        ),
      );
    }
    entries.sort((a, b) {
      final ta = a.when;
      final tb = b.when;
      if (ta == null && tb == null) return 0;
      if (ta == null) return 1;
      if (tb == null) return -1;
      return tb.compareTo(ta);
    });
    return [
      for (final e in entries.take(6))
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMd.copyWith(color: colors.onSurface),
                    ),
                    if (e.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        e.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
              if (e.when != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(
                  _formatWhen(localeName, e.when!),
                  maxLines: 1,
                  style: AppTypography.monoSm.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
    ];
  }

  Widget _mediaNotesCard(BuildContext context, AppLocalizations l10n, String note) {
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    return AppSurface(
      key: const Key('customer-shared-media-notes'),
      radius: AppRadii.xxl,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.customersSharedMediaNotes,
            style: AppTypography.titleMd.copyWith(color: colors.onSurface),
          ),
          const SizedBox(height: AppSpacing.md),
          AppSurface(
            tone: AppSurfaceTone.quiet,
            radius: AppRadii.md,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.customersCounterNote,
                  style: AppTypography.labelMd.copyWith(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  note.isNotEmpty ? note : l10n.customersNoNotes,
                  style: AppTypography.bodyMd.copyWith(color: colors.onSurface),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              CounterlineIcon(CounterlineIcons.photo, size: 20, color: scheme.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.sharedMediaEmpty,
                  style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _displayName(AppLocalizations l10n, CustomerRecord r) =>
      r.name.isEmpty ? l10n.visitorFallback : r.name;

  String _visitLabel(AppLocalizations l10n, CustomerRecord r) {
    if (r.visits <= 0) return '—';
    if (r.visits == 1) return l10n.customersFirstVisit;
    return l10n.customersVisitMany(r.visits);
  }

  String _gridSubtitle(AppLocalizations l10n, CustomerRecord r) {
    if (r.topic.isNotEmpty) return r.topic;
    if (r.contact.isNotEmpty) return r.contact;
    return _visitLabel(l10n, r);
  }

  String _listSubtitle(AppLocalizations l10n, CustomerRecord r) {
    final parts = <String>[];
    if (r.topic.isNotEmpty) parts.add(r.topic);
    if (r.contact.isNotEmpty) parts.add(r.contact);
    if (parts.isEmpty) parts.add(_visitLabel(l10n, r));
    return parts.join(' · ');
  }

  String _formatWhen(String localeName, DateTime when) {
    final local = when.toLocal();
    final now = DateTime.now();
    final sameDay = local.year == now.year && local.month == now.month && local.day == now.day;
    return sameDay
        ? DateFormat.jm(localeName).format(local)
        : DateFormat.MMMd(localeName).format(local);
  }

  void _openCustomer(BuildContext context, CustomerRecord r) {
    final conversation = r.latestConversation;
    if (conversation != null) {
      _openConversation(context, conversation);
      return;
    }
    final callback = r.latestCallback;
    if (callback != null) _openCallback(context, callback);
  }

  void _openConversation(BuildContext context, Conversation conversation) {
    if (widget.onOpenConversation != null) {
      widget.onOpenConversation!(conversation);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ConversationScreen(businessId: widget.businessId, conversation: conversation),
      ),
    );
  }

  void _openCallback(BuildContext context, Callback callback) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CallbackDetailScreen(
          businessId: widget.businessId,
          callbackId: callback.id,
          fallback: callback,
        ),
      ),
    );
  }
}

class _Interaction {
  const _Interaction({required this.when, required this.title, required this.subtitle});

  final DateTime? when;
  final String title;
  final String subtitle;
}

class _CustomerAvatar extends StatelessWidget {
  const _CustomerAvatar({
    required this.name,
    required this.verified,
    required this.size,
    required this.semanticLabel,
  });

  final String name;
  final bool verified;
  final double size;
  final String semanticLabel;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts[1].characters.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.counterlineColors;
    final badge = size * (size >= 60 ? 0.3 : 0.36);
    final badgeBackground = verified ? CounterlineColors.verified : scheme.secondary;
    final badgeForeground = verified ? CounterlineColors.onVerified : scheme.onSecondary;
    final initialsStyle = size >= 60 ? AppTypography.headlineMd : AppTypography.labelMd;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: verified ? scheme.primaryContainer : scheme.secondaryContainer,
              border: Border.all(color: colors.surfaceContainerLowest, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              _initials,
              style: initialsStyle.copyWith(
                color: verified ? scheme.onPrimaryContainer : scheme.onSecondaryContainer,
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: badge,
              height: badge,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: badgeBackground,
                border: Border.all(color: colors.surfaceContainerLowest, width: 2),
              ),
              child: CounterlineIcon(
                verified ? CounterlineIcons.verified : CounterlineIcons.shield,
                size: badge * 0.62,
                color: badgeForeground,
                semanticLabel: semanticLabel,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
