// Team + invite repository (TASK-MOB-011, PRD §6.12). All production data
// goes through owner-scoped Rust HTTP endpoints; demo mode remains local.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import '../providers/config_provider.dart';
import '../services/rust_api_client.dart';
import 'team_models.dart';

const Duration kTeamActivityWindow = Duration(days: 30);

abstract class TeamRepository {
  Future<List<TeamMember>> members(String businessId);
  Future<Map<String, MemberActivity>> activity(
    String businessId, {
    Duration window = kTeamActivityWindow,
  });
  Future<Map<String, MemberNotificationHealth>> notificationHealth(
    String businessId,
    List<String> userIds,
  );
  Future<List<PendingInvite>> pendingInvites(String businessId);
  Future<String> createInvite({required String businessId, required String invitedName});
  Future<void> revokeInvite(String inviteId);
  Future<void> removeMember({required String businessId, required String userId});
  Future<void> leaveBusiness(String businessId);
  Future<String> acceptInvite(String token);
  Future<bool> myOnDuty(String businessId);
  Future<void> setOnDuty(String businessId, bool onDuty);
}

class RustTeamRepository implements TeamRepository {
  RustTeamRepository(this._api);
  final RustApiClient _api;

  @override
  Future<List<TeamMember>> members(String businessId) async {
    final response = await _api.get('/businesses/$businessId/team');
    return [
      for (final raw in (response['members'] as List<dynamic>? ?? const []))
        _member(Map<String, dynamic>.from(raw as Map)),
    ];
  }

  TeamMember _member(Map<String, dynamic> row) {
    final profile = row['profile'] is Map
        ? Map<String, dynamic>.from(row['profile'] as Map)
        : const <String, dynamic>{};
    return TeamMember(
      userId: (row['user_id'] ?? row['id']) as String,
      displayName: (row['display_name'] ?? profile['display_name'] ?? '').toString(),
      role: row['role'] as String,
      onDuty: row['on_duty'] == true,
      joinedAt: DateTime.parse(row['joined_at'] as String).toUtc(),
    );
  }

  @override
  Future<Map<String, MemberActivity>> activity(
    String businessId, {
    Duration window = kTeamActivityWindow,
  }) async {
    final response = await _api.get(
      '/businesses/$businessId/team/activity',
      query: {'window_days': window.inDays.toString()},
    );
    final raw = response['activity'];
    if (raw is! Map) return const {};
    return {
      for (final entry in raw.entries)
        entry.key.toString(): _activity(Map<String, dynamic>.from(entry.value as Map)),
    };
  }

  MemberActivity _activity(Map<String, dynamic> row) => MemberActivity(
    repliesSent: (row['replies_sent'] as num?)?.toInt() ?? 0,
    medianFirstReplySeconds: (row['median_first_reply_seconds'] as num?)?.toInt(),
    lastActiveAt: row['last_active_at'] == null
        ? null
        : DateTime.parse(row['last_active_at'] as String).toUtc(),
  );

  @override
  Future<Map<String, MemberNotificationHealth>> notificationHealth(
    String businessId,
    List<String> userIds,
  ) async {
    if (userIds.isEmpty) return const {};
    final response = await _api.get('/businesses/$businessId/team/notification-health');
    final raw = response['health'];
    if (raw is! Map) return const {};
    return {
      for (final entry in raw.entries)
        entry.key.toString(): switch (entry.value.toString()) {
          'ok' => MemberNotificationHealth.ok,
          'problem' => MemberNotificationHealth.problem,
          _ => MemberNotificationHealth.unknown,
        },
    };
  }

  @override
  Future<List<PendingInvite>> pendingInvites(String businessId) async {
    final response = await _api.get('/businesses/$businessId/team/invites');
    return [
      for (final raw in (response['invites'] as List<dynamic>? ?? const []))
        _invite(Map<String, dynamic>.from(raw as Map)),
    ];
  }

  PendingInvite _invite(Map<String, dynamic> row) => PendingInvite(
    id: row['id'] as String,
    invitedName: (row['invited_name'] ?? '').toString(),
    createdAt: DateTime.parse(row['created_at'] as String).toUtc(),
    expiresAt: DateTime.parse(row['expires_at'] as String).toUtc(),
  );

  @override
  Future<String> createInvite({required String businessId, required String invitedName}) async {
    final response = await _api.post(
      '/businesses/$businessId/team/invites',
      body: {'invited_name': invitedName, 'role': 'staff'},
    );
    return response['token'] as String;
  }

  @override
  Future<void> revokeInvite(String inviteId) async => _api.delete('/team/invites/$inviteId');
  @override
  Future<void> removeMember({required String businessId, required String userId}) async =>
      _api.delete('/businesses/$businessId/team/members/$userId');
  @override
  Future<void> leaveBusiness(String businessId) async =>
      _api.post('/businesses/$businessId/team/leave');

  @override
  Future<String> acceptInvite(String token) async {
    final response = await _api.post('/team/invites/accept', body: {'token': token});
    return response['business_id'] as String;
  }

  @override
  Future<bool> myOnDuty(String businessId) async {
    final response = await _api.get('/businesses/$businessId/team/me');
    return response['on_duty'] == true;
  }

  @override
  Future<void> setOnDuty(String businessId, bool onDuty) async =>
      _api.patch('/businesses/$businessId/team/me', body: {'on_duty': onDuty});
}

class UnavailableTeamRepository implements TeamRepository {
  const UnavailableTeamRepository();
  StateError get _error => StateError('Team API is unavailable');
  @override
  Future<List<TeamMember>> members(String businessId) => Future.error(_error);
  @override
  Future<Map<String, MemberActivity>> activity(
    String businessId, {
    Duration window = kTeamActivityWindow,
  }) => Future.error(_error);
  @override
  Future<Map<String, MemberNotificationHealth>> notificationHealth(
    String businessId,
    List<String> userIds,
  ) => Future.error(_error);
  @override
  Future<List<PendingInvite>> pendingInvites(String businessId) => Future.error(_error);
  @override
  Future<String> createInvite({required String businessId, required String invitedName}) =>
      Future.error(_error);
  @override
  Future<void> revokeInvite(String inviteId) => Future.error(_error);
  @override
  Future<void> removeMember({required String businessId, required String userId}) =>
      Future.error(_error);
  @override
  Future<void> leaveBusiness(String businessId) => Future.error(_error);
  @override
  Future<String> acceptInvite(String token) => Future.error(_error);
  @override
  Future<bool> myOnDuty(String businessId) => Future.error(_error);
  @override
  Future<void> setOnDuty(String businessId, bool onDuty) => Future.error(_error);
}

final teamRepositoryProvider = Provider<TeamRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoTeamRepository(demo.store, currentUserId: demo.userId);
  final api = ref.watch(rustApiClientProvider);
  return api == null ? const UnavailableTeamRepository() : RustTeamRepository(api);
});

final inviteLinkOriginProvider = Provider<String>(
  (ref) => ref.watch(configProvider).valueOrNull?.endpoints.appLinkOrigin ?? kDefaultAppLinkOrigin,
);
String buildInviteUrl(String origin, String token) => '$origin/invite?token=$token';

final teamMembersProvider = FutureProvider.autoDispose.family<List<TeamMember>, String>((
  ref,
  businessId,
) async {
  final repo = ref.watch(teamRepositoryProvider);
  final members = await repo.members(businessId);
  if (members.isEmpty) return const [];
  final activity = await repo.activity(businessId);
  final health = await repo.notificationHealth(businessId, members.map((m) => m.userId).toList());
  return [
    for (final m in members)
      m.merge(activity: activity[m.userId], notificationHealth: health[m.userId]),
  ];
});

final pendingInvitesProvider = FutureProvider.autoDispose.family<List<PendingInvite>, String>(
  (ref, businessId) => ref.watch(teamRepositoryProvider).pendingInvites(businessId),
);
final memberNamesProvider = FutureProvider.autoDispose.family<Map<String, String>, String>((
  ref,
  businessId,
) async {
  final members = await ref.watch(teamRepositoryProvider).members(businessId);
  return {for (final m in members) m.userId: m.displayName};
});
final myOnDutyProvider = FutureProvider.autoDispose.family<bool, String>(
  (ref, businessId) => ref.watch(teamRepositoryProvider).myOnDuty(businessId),
);
