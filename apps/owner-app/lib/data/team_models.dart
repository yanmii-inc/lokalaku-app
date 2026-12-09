// Team screen models (TASK-MOB-011, PRD §6.12): members with role / on-duty
// / last-active / notification health / light activity, and the owner's
// pending invites.
import 'package:flutter/foundation.dart';

/// Per-member notification signal for the owner's team screen. Derived from
/// what the backend exposes today (devices is self-scoped by RLS), so other
/// members read [unknown] until a member-health read lands server-side.
enum MemberNotificationHealth { ok, problem, unknown }

/// Light per-member activity (§6.12): replies sent, median first-reply time,
/// last team message — computed client-side from messages + conversations
/// (no per-member aggregate RPC exists yet; see TASK-MOB-011 notes).
@immutable
class MemberActivity {
  const MemberActivity({
    this.repliesSent = 0,
    this.medianFirstReplySeconds,
    this.lastActiveAt,
  });

  /// Team messages sent by this member inside the window.
  final int repliesSent;

  /// Median seconds from a conversation's first visitor message to this
  /// member's first team reply; null when they never replied first.
  final int? medianFirstReplySeconds;

  /// Timestamp of the member's most recent team message.
  final DateTime? lastActiveAt;
}

@immutable
class TeamMember {
  const TeamMember({
    required this.userId,
    required this.displayName,
    required this.role,
    required this.onDuty,
    required this.joinedAt,
    this.activity = const MemberActivity(),
    this.notificationHealth = MemberNotificationHealth.unknown,
  });

  final String userId;
  final String displayName;

  /// 'owner' | 'staff' — the DB member_role enum; 'manager' may join later.
  final String role;
  final bool onDuty;
  final DateTime joinedAt;
  final MemberActivity activity;
  final MemberNotificationHealth notificationHealth;

  bool get isOwner => role == 'owner';

  /// The members/ query returns the roster; activity and health arrive from
  /// separate reads (and health only for self — devices RLS), merged here.
  TeamMember merge({
    MemberActivity? activity,
    MemberNotificationHealth? notificationHealth,
  }) =>
      TeamMember(
        userId: userId,
        displayName: displayName,
        role: role,
        onDuty: onDuty,
        joinedAt: joinedAt,
        activity: activity ?? this.activity,
        notificationHealth: notificationHealth ?? this.notificationHealth,
      );
}

@immutable
class PendingInvite {
  const PendingInvite({
    required this.id,
    required this.invitedName,
    required this.createdAt,
    required this.expiresAt,
  });

  final String id;

  /// The name the owner typed; may be empty for legacy rows.
  final String invitedName;
  final DateTime createdAt;
  final DateTime expiresAt;
}
