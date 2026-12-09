// Chat domain models for the owner inbox (TASK-MOB-007). Rows map
// defensively like profile_models: PostgREST embeddings arrive as
// Map<dynamic, dynamic> and tests pass literal maps.
import 'package:flutter/foundation.dart';

Map<String, dynamic> _strMap(Object? v) =>
    v == null ? const {} : Map<String, dynamic>.from(v as Map);

DateTime? _ts(Object? v) =>
    v == null ? null : DateTime.parse(v as String).toUtc();

/// senders match the `message_sender` enum: visitor | team | system.
/// System rows are the auto-replies — the thread renders them distinct.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.sender,
    required this.body,
    this.senderUserId,
    this.senderNameSnapshot,
    this.clientMsgId,
    this.createdAt,
    this.deliveredAt,
    this.readAt,
  });

  factory ChatMessage.fromDbRow(Map<String, dynamic> row) => ChatMessage(
        id: row['id'] as String,
        conversationId: row['conversation_id'] as String,
        sender: row['sender'] as String,
        body: row['body'] as String,
        senderUserId: row['sender_user_id'] as String?,
        senderNameSnapshot: row['sender_name_snapshot'] as String?,
        clientMsgId: row['client_msg_id'] as String?,
        createdAt: _ts(row['created_at']),
        deliveredAt: _ts(row['delivered_at']),
        readAt: _ts(row['read_at']),
      );

  final String id;
  final String conversationId;
  final String sender;
  final String body;
  final String? senderUserId;
  final String? senderNameSnapshot;
  final String? clientMsgId;
  final DateTime? createdAt;
  final DateTime? deliveredAt;
  final DateTime? readAt;

  /// Thread order is created_at then id — never arrival order (contract §7).
  static int byTime(ChatMessage a, ChatMessage b) {
    final ta = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final tb = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    if (ta != tb) return ta.compareTo(tb);
    return a.id.compareTo(b.id);
  }

  @override
  bool operator ==(Object other) =>
      other is ChatMessage &&
      other.id == id &&
      other.conversationId == conversationId &&
      other.sender == sender &&
      other.body == body &&
      other.senderUserId == senderUserId &&
      other.senderNameSnapshot == senderNameSnapshot &&
      other.clientMsgId == clientMsgId &&
      other.createdAt == createdAt &&
      other.deliveredAt == deliveredAt &&
      other.readAt == readAt;

  @override
  int get hashCode => Object.hash(id, conversationId, sender, body,
      senderUserId, senderNameSnapshot, clientMsgId, createdAt, deliveredAt,
      readAt);
}

/// One conversation tile + its embedded visitor (name/contact/block state).
/// status matches the `conversation_status` enum: open | closed.
class Conversation {
  const Conversation({
    required this.id,
    required this.businessId,
    required this.visitorId,
    required this.status,
    this.visitorName,
    this.visitorContact,
    this.visitorBlocked = false,
    this.unreadOwner = false,
    this.unanswered = false,
    this.handledByUserId,
    this.lastMessageAt,
    this.createdAt,
  });

  factory Conversation.fromDbRow(Map<String, dynamic> row) {
    final visitor = _strMap(row['visitor']);
    return Conversation(
      id: row['id'] as String,
      businessId: row['business_id'] as String,
      visitorId: row['visitor_id'] as String,
      status: row['status'] as String,
      visitorName: visitor['name'] as String?,
      visitorContact: visitor['contact'] as String?,
      visitorBlocked: (visitor['blocked'] as bool?) ?? false,
      unreadOwner: (row['unread_owner'] as bool?) ?? false,
      unanswered: (row['unanswered_flag'] as bool?) ?? false,
      handledByUserId: row['handled_by_user_id'] as String?,
      lastMessageAt: _ts(row['last_message_at']),
      createdAt: _ts(row['created_at']),
    );
  }

  final String id;
  final String businessId;
  final String visitorId;
  final String status;
  final String? visitorName;
  final String? visitorContact;
  final bool visitorBlocked;
  final bool unreadOwner;
  final bool unanswered;
  final String? handledByUserId;
  final DateTime? lastMessageAt;
  final DateTime? createdAt;

  bool get isOpen => status == 'open';

  @override
  bool operator ==(Object other) =>
      other is Conversation &&
      other.id == id &&
      other.businessId == businessId &&
      other.visitorId == visitorId &&
      other.status == status &&
      other.visitorName == visitorName &&
      other.visitorContact == visitorContact &&
      other.visitorBlocked == visitorBlocked &&
      other.unreadOwner == unreadOwner &&
      other.unanswered == unanswered &&
      other.handledByUserId == handledByUserId &&
      other.lastMessageAt == lastMessageAt &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, businessId, visitorId, status,
      visitorName, visitorContact, visitorBlocked, unreadOwner, unanswered,
      handledByUserId, lastMessageAt, createdAt);
}

/// Owner-defined quick-reply template (§6.6 quick_replies table).
@immutable
class QuickReply {
  const QuickReply({
    required this.id,
    required this.label,
    required this.body,
    required this.sort,
  });

  factory QuickReply.fromDbRow(Map<String, dynamic> row) => QuickReply(
        id: row['id'] as String,
        label: row['label'] as String,
        body: row['body'] as String,
        sort: (row['sort'] as int?) ?? 0,
      );

  final String id;
  final String label;
  final String body;
  final int sort;

  @override
  bool operator ==(Object other) =>
      other is QuickReply &&
      other.id == id &&
      other.label == label &&
      other.body == body &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(id, label, body, sort);
}
