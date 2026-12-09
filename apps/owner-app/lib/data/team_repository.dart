// Team + invite repository (TASK-MOB-011, PRD §6.12). Data access follows
// the SupabaseNotificationRepository pattern: an interface for tests/fakes,
// the Supabase implementation talks to the BACK-010 lifecycle RPCs
// (migration 50) and the underlying tables through RLS.
//
// RPCs wired (migration 50 — exact signatures):
//   create_invite(p_business_id uuid, p_role member_role, p_invited_name text)
//     -> text (raw token, shown once; only its SHA-256 hash is stored)
//   accept_invite(p_token text, p_ip_hash text default '') -> uuid
//   revoke_invite(p_invite_id uuid) -> void
//   remove_member(p_business_id uuid, p_user_id uuid) -> void
//   leave_business(p_business_id uuid) -> void
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/auth_providers.dart';
import '../providers/config_provider.dart';
import 'team_models.dart';

/// Activity window for the §6.12 "light activity" columns (replies sent,
/// median first-reply, last active).
const Duration kTeamActivityWindow = Duration(days: 30);

abstract class TeamRepository {
  /// Active members of [businessId] (owner + staff), joined with profile
  /// display names.
  Future<List<TeamMember>> members(String businessId);

  /// Per-member [MemberActivity] inside [window], keyed by user id. Computed
  /// client-side from conversations + team messages (no per-member RPC yet).
  Future<Map<String, MemberActivity>> activity(
    String businessId, {
    Duration window = kTeamActivityWindow,
  });

  /// Notification health per user id. The devices table is self-scoped by
  /// RLS, so only the caller's own rows come back; everyone else stays
  /// [MemberNotificationHealth.unknown] (flagged as a backend gap in
  /// TASK-MOB-011).
  Future<Map<String, MemberNotificationHealth>> notificationHealth(
    String businessId,
    List<String> userIds,
  );

  /// The owner's still-redeemable invites (single-use, 48 h).
  Future<List<PendingInvite>> pendingInvites(String businessId);

  /// Owner creates a single-use staff invite; returns the RAW token exactly
  /// once (the server stores only its hash).
  Future<String> createInvite({
    required String businessId,
    required String invitedName,
  });

  Future<void> revokeInvite(String inviteId);

  /// Owner removes a member. Takes effect immediately server-side: access
  /// revoked, device tokens unregistered, on-duty cleared.
  Future<void> removeMember({
    required String businessId,
    required String userId,
  });

  /// Staff self-leave (AC5). The server refuses when the caller is the last
  /// owner — that path is owner-only in the UI anyway.
  Future<void> leaveBusiness(String businessId);

  /// Redeems a raw invite token; returns the business id joined.
  Future<String> acceptInvite(String token);

  /// The caller's own on-duty flag (TASK-MOB-012 AC3, §6.5). Availability
  /// itself is server-derived (any member on duty) — never computed here.
  Future<bool> myOnDuty(String businessId);

  /// Self-toggle (migration 52 grants members update on on_duty /
  /// off_duty_alerts only; the on_duty_toggled event is logged server-side).
  Future<void> setOnDuty(String businessId, bool onDuty);
}

class SupabaseTeamRepository implements TeamRepository {
  SupabaseTeamRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<TeamMember>> members(String businessId) async {
    final rows = await _client
        .from('business_members')
        .select('user_id, role, on_duty, joined_at, profiles(display_name)')
        .eq('business_id', businessId)
        .eq('status', 'active')
        .order('joined_at');
    return rows.map<TeamMember>((r) {
      final row = r as Map;
      return TeamMember(
        userId: row['user_id'] as String,
        displayName: ((row['profiles'] as Map?)?['display_name'] ?? '') as String,
        role: row['role'] as String,
        onDuty: row['on_duty'] as bool,
        joinedAt: DateTime.parse(row['joined_at'] as String).toUtc(),
      );
    }).toList();
  }

  @override
  Future<Map<String, MemberActivity>> activity(
    String businessId, {
    Duration window = kTeamActivityWindow,
  }) async {
    final since =
        DateTime.now().toUtc().subtract(window).toIso8601String();

    // First visitor message per conversation anchors first-reply latency
    // (the same definition metrics_first_reply uses, migration 43).
    final convs = await _client
        .from('conversations')
        .select('id, first_message_at')
        .eq('business_id', businessId)
        .gte('first_message_at', since);
    final firstAt = <String, DateTime>{
      for (final c in convs.cast<Map>())
        if (c['first_message_at'] != null)
          c['id'] as String: DateTime.parse(c['first_message_at'] as String)
              .toUtc(),
    };

    final msgs = await _client
        .from('messages')
        .select('conversation_id, sender_user_id, created_at')
        .eq('business_id', businessId)
        .eq('sender', 'team')
        .gte('created_at', since);

    final replies = <String, int>{};
    final lastActive = <String, DateTime>{};
    final firstReplyLatencies = <String, List<int>>{}; // ms, per conversation
    final seenConversations = <String, String>{}; // conversation -> first user
    for (final m in msgs.cast<Map>()) {
      final userId = m['sender_user_id'] as String?;
      if (userId == null) continue; // auto-reply system rows have no sender
      final at = DateTime.parse(m['created_at'] as String).toUtc();
      replies[userId] = (replies[userId] ?? 0) + 1;
      final known = lastActive[userId];
      if (known == null || at.isAfter(known)) lastActive[userId] = at;

      final conversationId = m['conversation_id'] as String;
      if (!firstAt.containsKey(conversationId)) continue;
      // First team reply of the conversation gets the attribution.
      final current = seenConversations[conversationId];
      if (current == null) {
        seenConversations[conversationId] = userId;
        firstReplyLatencies.putIfAbsent(userId, () => []).add(
              at.difference(firstAt[conversationId]!).inMilliseconds,
            );
      }
    }

    return {
      for (final userId in {
        ...replies.keys,
        ...lastActive.keys,
        ...firstReplyLatencies.keys,
      })
        userId: MemberActivity(
          repliesSent: replies[userId] ?? 0,
          medianFirstReplySeconds: _medianSeconds(
            firstReplyLatencies[userId] ?? const [],
          ),
          lastActiveAt: lastActive[userId],
        ),
    };
  }

  /// Median in whole seconds (round-half-up); null when the list is empty.
  static int? _medianSeconds(List<int> milliseconds) {
    if (milliseconds.isEmpty) return null;
    final sorted = [...milliseconds]..sort();
    final mid = sorted.length ~/ 2;
    final medianMs = sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) ~/ 2;
    return (medianMs / 1000).round();
  }

  @override
  Future<Map<String, MemberNotificationHealth>> notificationHealth(
    String businessId,
    List<String> userIds,
  ) async {
    if (userIds.isEmpty) return const {};
    final rows = await _client
        .from('devices')
        .select('user_id, last_push_ok_at')
        .inFilter('user_id', userIds);
    // RLS (devices_self_select) returns only the caller's own rows; the rest
    // stay absent -> unknown. token + a delivered push = ok, token without
    // one = problem.
    return {
      for (final r in rows.cast<Map>())
        r['user_id'] as String:
            r['last_push_ok_at'] == null
                ? MemberNotificationHealth.problem
                : MemberNotificationHealth.ok,
    };
  }

  @override
  Future<List<PendingInvite>> pendingInvites(String businessId) async {
    final rows = await _client
        .from('invites')
        .select('id, invited_name, created_at, expires_at')
        .eq('business_id', businessId)
        .eq('status', 'pending')
        .order('created_at', ascending: false);
    return rows.map<PendingInvite>((r) {
      final row = r as Map;
      return PendingInvite(
        id: row['id'] as String,
        invitedName: (row['invited_name'] ?? '') as String,
        createdAt: DateTime.parse(row['created_at'] as String).toUtc(),
        expiresAt: DateTime.parse(row['expires_at'] as String).toUtc(),
      );
    }).toList();
  }

  @override
  Future<String> createInvite({
    required String businessId,
    required String invitedName,
  }) async {
    final res = await _client.rpc('create_invite', params: {
      'p_business_id': businessId,
      'p_role': 'staff',
      'p_invited_name': invitedName,
    });
    return res as String;
  }

  @override
  Future<void> revokeInvite(String inviteId) async {
    await _client.rpc('revoke_invite', params: {'p_invite_id': inviteId});
  }

  @override
  Future<void> removeMember({
    required String businessId,
    required String userId,
  }) async {
    await _client.rpc('remove_member', params: {
      'p_business_id': businessId,
      'p_user_id': userId,
    });
  }

  @override
  Future<void> leaveBusiness(String businessId) async {
    await _client.rpc('leave_business', params: {'p_business_id': businessId});
  }

  @override
  Future<String> acceptInvite(String token) async {
    // p_ip_hash is left at the server default: brute-force limiting keys on
    // the server-side view of the caller's IP, not a client-supplied value.
    final res = await _client.rpc('accept_invite', params: {'p_token': token});
    return res as String;
  }

  @override
  Future<bool> myOnDuty(String businessId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return false;
    final rows = await _client
        .from('business_members')
        .select('on_duty')
        .eq('business_id', businessId)
        .eq('user_id', userId)
        .limit(1);
    if (rows.isEmpty) return false;
    return ((rows.first as Map)['on_duty'] ?? false) as bool;
  }

  @override
  Future<void> setOnDuty(String businessId, bool onDuty) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('setOnDuty while signed out');
    // The column grant (migration 52) covers on_duty/off_duty_alerts only —
    // never touch role or status here.
    await _client
        .from('business_members')
        .update({'on_duty': onDuty})
        .eq('business_id', businessId)
        .eq('user_id', userId);
  }
}

final teamRepositoryProvider = Provider<TeamRepository>((ref) {
  return SupabaseTeamRepository(Supabase.instance.client);
});

/// https origin invite links live on (same app-link origin as magic links;
/// the /invite path is added to the manifest intent filter).
final inviteLinkOriginProvider = Provider<String>((ref) {
  return ref.watch(configProvider).valueOrNull?.endpoints.appLinkOrigin ??
      kDefaultAppLinkOrigin;
});

/// The URL encoded by the QR and handed to the share sheet. The staff side
/// extracts the token from ?token= (services/invite_link_source.dart).
String buildInviteUrl(String origin, String token) =>
    '$origin/invite?token=$token';

/// Active roster merged with light activity + notification health.
final teamMembersProvider = FutureProvider.autoDispose
    .family<List<TeamMember>, String>((ref, businessId) async {
  final repo = ref.watch(teamRepositoryProvider);
  final members = await repo.members(businessId);
  if (members.isEmpty) return const [];
  final activity = await repo.activity(businessId);
  final health = await repo.notificationHealth(
    businessId,
    members.map((m) => m.userId).toList(),
  );
  return [
    for (final m in members)
      m.merge(
        activity: activity[m.userId],
        notificationHealth: health[m.userId],
      ),
  ];
});

final pendingInvitesProvider = FutureProvider.autoDispose
    .family<List<PendingInvite>, String>((ref, businessId) {
  return ref.watch(teamRepositoryProvider).pendingInvites(businessId);
});

/// userId -> display_name for the shared-inbox surfaces (TASK-MOB-012):
/// claim hint, handled badge, sender labels. Deliberately lighter than
/// [teamMembersProvider] — no activity or health reads.
final memberNamesProvider = FutureProvider.autoDispose
    .family<Map<String, String>, String>((ref, businessId) async {
  final members = await ref.watch(teamRepositoryProvider).members(businessId);
  return {for (final m in members) m.userId: m.displayName};
});

/// The signed-in member's own on-duty flag (TASK-MOB-012 AC3).
final myOnDutyProvider = FutureProvider.autoDispose
    .family<bool, String>((ref, businessId) {
  return ref.watch(teamRepositoryProvider).myOnDuty(businessId);
});
