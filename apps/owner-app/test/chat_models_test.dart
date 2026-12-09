// Unit tests for chat domain mapping (TASK-MOB-007): DB row -> models
// (defensive embedding handling, UTC timestamps), thread ordering, and the
// postgres_changes row -> event derivation that replaces the frozen
// broadcast payloads (ADR-006).
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/data/chat_models.dart';
import 'package:lokalaku/data/chat_repository.dart';

Map<String, dynamic> messageRow({
  String id = 'm-1',
  String sender = 'visitor',
  String body = 'Buka sampai jam berapa?',
  String? deliveredAt,
  String? readAt,
}) =>
    {
      'id': id,
      'conversation_id': 'conv-1',
      'business_id': 'biz-1',
      'sender': sender,
      'sender_user_id': sender == 'team' ? 'user-1' : null,
      'sender_name_snapshot': sender == 'system' ? 'Warung Budi' : null,
      'body': body,
      'client_msg_id': 'c-123',
      'created_at': '2026-09-27T09:14:00+00:00',
      'delivered_at': deliveredAt,
      'read_at': readAt,
    };

void main() {
  group('ChatMessage.fromDbRow', () {
    test('maps a visitor row with null receipts', () {
      final m = ChatMessage.fromDbRow(messageRow());
      expect(m.id, 'm-1');
      expect(m.conversationId, 'conv-1');
      expect(m.sender, 'visitor');
      expect(m.body, 'Buka sampai jam berapa?');
      expect(m.createdAt, DateTime.utc(2026, 9, 27, 9, 14));
      expect(m.deliveredAt, isNull);
      expect(m.readAt, isNull);
      expect(m.clientMsgId, 'c-123');
    });

    test('maps receipts when present', () {
      final m = ChatMessage.fromDbRow(
          messageRow(deliveredAt: '2026-09-27T09:15:00+00:00'));
      expect(m.deliveredAt, DateTime.utc(2026, 9, 27, 9, 15));
    });

    test('ordering is created_at then id, never arrival', () {
      final a = ChatMessage.fromDbRow(messageRow(id: 'b-2'));
      final b = ChatMessage.fromDbRow(
          messageRow(id: 'a-1', body: 'earlier')
            ..['created_at'] = '2026-09-27T09:00:00+00:00');
      final sameTs = ChatMessage.fromDbRow(messageRow(id: 'a-1'));
      final list = [a, b, sameTs]..sort(ChatMessage.byTime);
      expect(list.map((m) => m.body),
          ['earlier', 'Buka sampai jam berapa?', 'Buka sampai jam berapa?']);
      // Tie on created_at breaks by id.
      expect(list[1].id, 'a-1');
      expect(list[2].id, 'b-2');
    });
  });

  group('Conversation.fromDbRow', () {
    test('maps the embedded visitor and flags', () {
      final c = Conversation.fromDbRow({
        'id': 'conv-1',
        'business_id': 'biz-1',
        'visitor_id': 'v-1',
        'status': 'open',
        'handled_by_user_id': null,
        'visitor': {
          'id': 'v-1',
          'name': 'Siti',
          'contact': '+62 811',
          'blocked': false,
        },
        'unread_owner': true,
        'unanswered_flag': true,
        'last_message_at': '2026-09-27T09:14:00+00:00',
        'created_at': '2026-09-27T09:10:00+00:00',
      });
      expect(c.visitorName, 'Siti');
      expect(c.visitorContact, '+62 811');
      expect(c.visitorBlocked, isFalse);
      expect(c.unreadOwner, isTrue);
      expect(c.unanswered, isTrue);
      expect(c.isOpen, isTrue);
      expect(c.lastMessageAt, DateTime.utc(2026, 9, 27, 9, 14));
    });

    test('missing embed and flags fall back to safe defaults', () {
      final c = Conversation.fromDbRow({
        'id': 'conv-2',
        'business_id': 'biz-1',
        'visitor_id': 'v-2',
        'status': 'closed',
      });
      expect(c.visitorName, isNull);
      expect(c.visitorBlocked, isFalse);
      expect(c.unreadOwner, isFalse);
      expect(c.unanswered, isFalse);
      expect(c.isOpen, isFalse);
    });
  });

  group('chatEventFromRow (postgres_changes -> contract events)', () {
    test('message insert derives MessageEvent', () {
      final e = chatEventFromRow(table: 'messages', newRecord: {
        'id': 'm-9',
        'conversation_id': 'conv-1',
        'sender': 'visitor',
      });
      expect(
        e,
        const MessageEvent(
            conversationId: 'conv-1', messageId: 'm-9', sender: 'visitor'),
      );
    });

    test('conversation update derives ConversationEvent', () {
      final e = chatEventFromRow(
          table: 'conversations', newRecord: {'id': 'conv-1'});
      expect(e, const ConversationEvent(conversationId: 'conv-1'));
    });

    test('malformed rows and foreign tables yield null', () {
      expect(
        chatEventFromRow(table: 'messages', newRecord: {'id': 'm-1'}),
        isNull,
      );
      expect(
        chatEventFromRow(table: 'profiles', newRecord: {'id': 'u-1'}),
        isNull,
      );
    });
  });
}
