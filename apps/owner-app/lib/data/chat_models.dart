// Chat domain models for the owner inbox (TASK-MOB-007). Rows map
// defensively like profile_models: API embeddings arrive as
// Map<dynamic, dynamic> and tests pass literal maps.
import 'package:flutter/foundation.dart';

Map<String, dynamic> _strMap(Object? v) =>
    v == null ? const {} : Map<String, dynamic>.from(v as Map);

DateTime? _ts(Object? v) => v == null ? null : DateTime.parse(v as String).toUtc();

/// Structured attachment carried on a [ChatMessage] (uploaded image/video/
/// voice note/file with a signed URL, or an inline location pin).
@immutable
class ChatAttachment {
  const ChatAttachment({
    required this.kind,
    this.id,
    this.name,
    this.mimeType,
    this.sizeBytes,
    this.durationSec,
    this.url,
    this.lat,
    this.lng,
    this.label,
    this.address,
  });

  factory ChatAttachment.fromJson(Map<String, dynamic> row) => ChatAttachment(
    kind: (row['kind'] as String?) ?? 'file',
    id: row['id'] as String?,
    name: row['name'] as String?,
    mimeType: row['mime_type'] as String?,
    sizeBytes: (row['size_bytes'] as num?)?.toInt(),
    durationSec: (row['duration_sec'] as num?)?.toDouble(),
    url: row['url'] as String?,
    lat: (row['lat'] as num?)?.toDouble(),
    lng: (row['lng'] as num?)?.toDouble(),
    label: row['label'] as String?,
    address: row['address'] as String?,
  );

  final String kind;
  final String? id;
  final String? name;
  final String? mimeType;
  final int? sizeBytes;
  final double? durationSec;
  final String? url;
  final double? lat;
  final double? lng;
  final String? label;
  final String? address;

  bool get isLocation => kind == 'location' && lat != null && lng != null;

  @override
  bool operator ==(Object other) =>
      other is ChatAttachment &&
      other.kind == kind &&
      other.id == id &&
      other.name == name &&
      other.mimeType == mimeType &&
      other.sizeBytes == sizeBytes &&
      other.durationSec == durationSec &&
      other.url == url &&
      other.lat == lat &&
      other.lng == lng &&
      other.label == label &&
      other.address == address;

  @override
  int get hashCode => Object.hash(
    kind,
    id,
    name,
    mimeType,
    sizeBytes,
    durationSec,
    url,
    lat,
    lng,
    label,
    address,
  );
}

List<ChatAttachment> _parseAttachments(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final entry in raw)
      if (entry is Map) ChatAttachment.fromJson(Map<String, dynamic>.from(entry)),
  ];
}

/// senders match the `message_sender` enum: visitor | team | system.
/// System rows are the auto-replies — the thread renders them distinct.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.sender,
    required this.body,
    this.attachments = const [],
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
    body: (row['body'] as String?) ?? '',
    attachments: _parseAttachments(row['attachments']),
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
  final List<ChatAttachment> attachments;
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
      listEquals(other.attachments, attachments) &&
      other.senderUserId == senderUserId &&
      other.senderNameSnapshot == senderNameSnapshot &&
      other.clientMsgId == clientMsgId &&
      other.createdAt == createdAt &&
      other.deliveredAt == deliveredAt &&
      other.readAt == readAt;

  @override
  int get hashCode => Object.hash(
    id,
    conversationId,
    sender,
    body,
    Object.hashAll(attachments),
    senderUserId,
    senderNameSnapshot,
    clientMsgId,
    createdAt,
    deliveredAt,
    readAt,
  );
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
  int get hashCode => Object.hash(
    id,
    businessId,
    visitorId,
    status,
    visitorName,
    visitorContact,
    visitorBlocked,
    unreadOwner,
    unanswered,
    handledByUserId,
    lastMessageAt,
    createdAt,
  );
}

/// Owner-defined quick-reply template (§6.6 quick_replies table).
@immutable
class QuickReply {
  const QuickReply({required this.id, required this.label, required this.body, required this.sort});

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
