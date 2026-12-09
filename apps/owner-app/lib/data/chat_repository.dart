// Owner-side chat repository (TASK-MOB-007). Reads/writes go through
// PostgREST under RLS (design/01 §5); realtime is transport only — the team
// channel `business:{id}` carries postgres_changes for all conversations of
// the business (one subscription in the inbox, contract §1/§4), typing is
// presence on the public visitor channel `site:{id}` (§4, BACK-007 AC4).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'chat_models.dart';

/// Domain deltas driving inbox/thread refetches. Payload shapes stay the
/// frozen contract (§4); with postgres_changes the client derives them from
/// row changes (ADR-006) — [chatEventFromRow] is that derivation, kept pure
/// so tests cover it without a socket.
sealed class ChatEvent {
  const ChatEvent();
}

class MessageEvent extends ChatEvent {
  const MessageEvent({
    required this.conversationId,
    required this.messageId,
    required this.sender,
  });

  final String conversationId;
  final String messageId;
  final String sender;

  @override
  bool operator ==(Object other) =>
      other is MessageEvent &&
      other.conversationId == conversationId &&
      other.messageId == messageId &&
      other.sender == sender;

  @override
  int get hashCode => Object.hash(conversationId, messageId, sender);
}

class ConversationEvent extends ChatEvent {
  const ConversationEvent({required this.conversationId});

  final String conversationId;

  @override
  bool operator ==(Object other) =>
      other is ConversationEvent && other.conversationId == conversationId;

  @override
  int get hashCode => conversationId.hashCode;
}

ChatEvent? chatEventFromRow({
  required String table,
  required Map<String, dynamic> newRecord,
}) {
  switch (table) {
    case 'messages':
      final conversationId = newRecord['conversation_id'];
      final id = newRecord['id'];
      if (conversationId is! String || id is! String) return null;
      return MessageEvent(
        conversationId: conversationId,
        messageId: id,
        sender: (newRecord['sender'] as String?) ?? '',
      );
    case 'conversations':
      final id = newRecord['id'];
      return id is String ? ConversationEvent(conversationId: id) : null;
    default:
      return null;
  }
}

/// Visitor ids currently typing, derived from presence on `site:{id}`
/// (visitors track {visitor_id, typing}; the team client never tracks).
abstract class ChatRepository {
  Future<List<Conversation>> conversations(String businessId);

  Future<List<ChatMessage>> messages(String conversationId);

  Future<List<QuickReply>> quickReplies(String businessId);

  /// Inserts a team message (RLS pins sender_user_id = auth.uid()).
  Future<ChatMessage> sendTeamMessage({
    required String conversationId,
    required String businessId,
    required String senderUserId,
    required String body,
  });

  /// §6 receipts: the app marks delivered on receiving message.new and read
  /// when the thread is viewed. Scoped to the visitor's rows (column grants
  /// allow delivered_at/read_at only).
  Future<void> markDelivered(String conversationId);

  Future<void> markRead(String conversationId);

  Future<void> resolveConversation(String conversationId);

  Future<void> blockVisitor(String visitorId);

  Future<void> reportSpam({required String businessId, required String note});

  /// postgres_changes deltas for the whole business. [disposeChanges] must
  /// run when the last listener goes away (removes the channel).
  Stream<ChatEvent> changes(String businessId);

  Future<void> disposeChanges(String businessId);

  Stream<Set<String>> typing(String businessId);

  Future<void> disposeTyping(String businessId);

  /// Soft-claim presence (TASK-MOB-012 AC1, design/01 §4: "Soft claim
  /// reuses the same presence mechanism with claiming_member_id"). Team
  /// clients in a conversation view track {member_id, conversation_id};
  /// the stream carries conversation_id -> member ids currently viewing.
  Stream<Map<String, Set<String>>> conversationViewers(String businessId);

  /// Marks this client as actively viewing [conversationId] (the soft
  /// claim). Advisory only — it never gates sends.
  Future<void> trackConversationView({
    required String businessId,
    required String conversationId,
    required String userId,
  });

  /// Leaves the presence when the thread closes.
  Future<void> untrackConversationView(String businessId);

  Future<void> disposeViewers(String businessId);
}

class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository(this._client);

  final SupabaseClient _client;
  final _changeSubs = <String, StreamController<ChatEvent>>{};
  final _changeChannels = <String, RealtimeChannel>{};
  final _typingSubs = <String, StreamController<Set<String>>>{};
  final _typingChannels = <String, RealtimeChannel>{};

  @override
  Future<List<Conversation>> conversations(String businessId) async {
    final rows = await _client
        .from('conversations')
        .select('*, visitor:visitors(id, name, contact, blocked)')
        .eq('business_id', businessId)
        .order('last_message_at', ascending: false, nullsFirst: false)
        .order('created_at', ascending: false);
    return [
      for (final r in rows)
        Conversation.fromDbRow(Map<String, dynamic>.from(r as Map)),
    ];
  }

  @override
  Future<List<ChatMessage>> messages(String conversationId) async {
    final rows = await _client
        .from('messages')
        .select()
        .eq('conversation_id', conversationId)
        .order('created_at')
        .order('id')
        .limit(500);
    final messages = [
      for (final r in rows)
        ChatMessage.fromDbRow(Map<String, dynamic>.from(r as Map)),
    ];
    // Created_at then id — never arrival order (contract §7 rule 2).
    messages.sort(ChatMessage.byTime);
    return messages;
  }

  @override
  Future<List<QuickReply>> quickReplies(String businessId) async {
    final rows = await _client
        .from('quick_replies')
        .select()
        .eq('business_id', businessId)
        .order('sort');
    return [
      for (final r in rows)
        QuickReply.fromDbRow(Map<String, dynamic>.from(r as Map)),
    ];
  }

  @override
  Future<ChatMessage> sendTeamMessage({
    required String conversationId,
    required String businessId,
    required String senderUserId,
    required String body,
  }) async {
    final text = body.trim();
    if (text.isEmpty) {
      throw ArgumentError('Message body must not be empty');
    }
    // 2000-char cap from the frozen contract (§5), mirrored client-side.
    if (text.length > 2000) {
      throw ArgumentError('Message body exceeds 2000 characters');
    }
    final row = await _client
        .from('messages')
        .insert({
          'conversation_id': conversationId,
          'business_id': businessId,
          'sender': 'team',
          'sender_user_id': senderUserId,
          // §6.6: staff personal names never reach visitors — labeling is
          // server-side, so no sender_name_snapshot on team sends.
          'client_msg_id': _newClientMsgId(),
          'body': text,
        })
        .select()
        .single();
    return ChatMessage.fromDbRow(Map<String, dynamic>.from(row as Map));
  }

  /// ULID-ish dedup key: monotonic time + random suffix (contract §5).
  static String _newClientMsgId() {
    final now = DateTime.now().toUtc().microsecondsSinceEpoch;
    return '$now-${DateTime.now().microsecondsSinceEpoch.remainder(1 << 32)}'
        '${Object().hashCode.abs()}';
  }

  @override
  Future<void> markDelivered(String conversationId) async {
    await _client
        .from('messages')
        .update({'delivered_at': DateTime.now().toUtc().toIso8601String()})
        .eq('conversation_id', conversationId)
        .eq('sender', 'visitor')
        .isFilter('delivered_at', null);
  }

  @override
  Future<void> markRead(String conversationId) async {
    await _client
        .from('messages')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('conversation_id', conversationId)
        .eq('sender', 'visitor')
        .isFilter('read_at', null);
    await _client
        .from('conversations')
        .update({'unread_owner': false})
        .eq('id', conversationId);
  }

  @override
  Future<void> resolveConversation(String conversationId) async {
    await _client
        .from('conversations')
        .update({'status': 'closed'})
        .eq('id', conversationId);
  }

  @override
  Future<void> blockVisitor(String visitorId) async {
    // RLS grants exactly the blocked column to members (BACK-002).
    await _client
        .from('visitors')
        .update({'blocked': true})
        .eq('id', visitorId);
  }

  @override
  Future<void> reportSpam({
    required String businessId,
    required String note,
  }) async {
    await _client.from('reports').insert({
      'business_id': businessId,
      'reporter_note': note,
    });
  }

  @override
  Stream<ChatEvent> changes(String businessId) {
    final existing = _changeSubs[businessId];
    if (existing != null) return existing.stream;

    final controller = StreamController<ChatEvent>.broadcast();
    final channel = _client.channel('business:$businessId');
    final businessFilter = PostgresChangeFilter(
      type: PostgresChangeFilterType.eq,
      column: 'business_id',
      value: businessId,
    );
    void forward(PostgresChangePayload payload) {
      final event = chatEventFromRow(
        table: payload.table,
        newRecord: payload.newRecord,
      );
      if (event != null) controller.add(event);
    }

    channel
      ..onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'messages',
        filter: businessFilter,
        callback: forward,
      )
      ..onPostgresChanges(
        event: PostgresChangeEvent.update,
        schema: 'public',
        table: 'conversations',
        filter: businessFilter,
        callback: forward,
      )
      ..subscribe();
    _changeSubs[businessId] = controller;
    _changeChannels[businessId] = channel;
    return controller.stream;
  }

  @override
  Future<void> disposeChanges(String businessId) async {
    final controller = _changeSubs.remove(businessId);
    final channel = _changeChannels.remove(businessId);
    await controller?.close();
    if (channel != null) await _client.removeChannel(channel);
  }

  @override
  Stream<Set<String>> typing(String businessId) {
    final existing = _typingSubs[businessId];
    if (existing != null) return existing.stream;

    final controller = StreamController<Set<String>>.broadcast();
    final channel = _client.channel('site:$businessId');
    void emit() {
      final typing = <String>{
        for (final state in channel.presenceState())
          for (final presence in state.presences)
            if (presence.payload['typing'] == true &&
                presence.payload['visitor_id'] is String)
              presence.payload['visitor_id'] as String,
      };
      controller.add(typing);
    }

    channel
      ..onPresenceSync((_) => emit())
      ..onPresenceJoin((_) => emit())
      ..onPresenceLeave((_) => emit());
    channel.subscribe();
    _typingSubs[businessId] = controller;
    _typingChannels[businessId] = channel;
    return controller.stream;
  }

  @override
  Future<void> disposeTyping(String businessId) async {
    final controller = _typingSubs.remove(businessId);
    final channel = _typingChannels.remove(businessId);
    await controller?.close();
    if (channel != null) await _client.removeChannel(channel);
  }

  // ===== Soft-claim presence (TASK-MOB-012 AC1) =====
  //
  // Team presence lives on its own channel instance,
  // `business-presence:{business_id}`, so the soft-claim hint has an
  // independent dispose lifecycle from the inbox's postgres_changes
  // channel (which the doc'd `business:{id}` topic owns). Payloads follow
  // design/01 §4: {member_id, conversation_id} — the same presence
  // mechanism as visitor typing, different keys.
  final _viewersSubs = <String, StreamController<Map<String, Set<String>>>>{};
  final _viewersChannels = <String, RealtimeChannel>{};
  final _trackedViews =
      <String, ({String conversationId, String userId})>{};

  void _emitViewers(String businessId) {
    final channel = _viewersChannels[businessId];
    final controller = _viewersSubs[businessId];
    if (channel == null || controller == null) return;
    final map = <String, Set<String>>{};
    for (final state in channel.presenceState()) {
      for (final presence in state.presences) {
        final conversationId = presence.payload['conversation_id'];
        final memberId = presence.payload['member_id'];
        if (conversationId is String && memberId is String) {
          map.putIfAbsent(conversationId, () => <String>{}).add(memberId);
        }
      }
    }
    controller.add(map);
  }

  @override
  Stream<Map<String, Set<String>>> conversationViewers(String businessId) {
    final existing = _viewersSubs[businessId];
    if (existing != null) return existing.stream;

    final controller =
        StreamController<Map<String, Set<String>>>.broadcast();
    final channel = _client.channel('business-presence:$businessId');
    void onPresence(_) => _emitViewers(businessId);
    channel
      ..onPresenceSync(onPresence)
      ..onPresenceJoin(onPresence)
      ..onPresenceLeave(onPresence)
      ..subscribe((status, error) {
        if (status != RealtimeSubscribeStatus.subscribed) return;
        // Re-apply the tracked view if track came before subscribe.
        final tracked = _trackedViews[businessId];
        if (tracked != null) {
          unawaited(channel.track({
            'member_id': tracked.userId,
            'conversation_id': tracked.conversationId,
          }));
        }
        _emitViewers(businessId);
      });
    _viewersSubs[businessId] = controller;
    _viewersChannels[businessId] = channel;
    return controller.stream;
  }

  @override
  Future<void> trackConversationView({
    required String businessId,
    required String conversationId,
    required String userId,
  }) async {
    _trackedViews[businessId] =
        (conversationId: conversationId, userId: userId);
    final channel = _viewersChannels[businessId];
    if (channel != null) {
      unawaited(channel.track({
        'member_id': userId,
        'conversation_id': conversationId,
      }));
    }
  }

  @override
  Future<void> untrackConversationView(String businessId) async {
    _trackedViews.remove(businessId);
    final channel = _viewersChannels[businessId];
    if (channel != null) unawaited(channel.untrack());
  }

  @override
  Future<void> disposeViewers(String businessId) async {
    final controller = _viewersSubs.remove(businessId);
    final channel = _viewersChannels.remove(businessId);
    await controller?.close();
    if (channel != null) await _client.removeChannel(channel);
  }
}

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return SupabaseChatRepository(Supabase.instance.client);
});

/// Realtime deltas for the inbox (single subscription per business,
/// contract §1). AutoDispose removes the channel when nobody listens.
final chatChangesProvider = StreamProvider.autoDispose
    .family<ChatEvent, String>((ref, businessId) {
  final repo = ref.watch(chatRepositoryProvider);
  ref.onDispose(() => repo.disposeChanges(businessId));
  return repo.changes(businessId);
});

final typingVisitorsProvider = StreamProvider.autoDispose
    .family<Set<String>, String>((ref, businessId) {
  final repo = ref.watch(chatRepositoryProvider);
  ref.onDispose(() => repo.disposeTyping(businessId));
  return repo.typing(businessId);
});

final conversationsProvider = FutureProvider.autoDispose
    .family<List<Conversation>, String>((ref, businessId) async {
  // Any delta (new message, flags changed) refetches the list.
  ref.watch(chatChangesProvider(businessId));
  return ref.watch(chatRepositoryProvider).conversations(businessId);
});

typedef ThreadKey = ({String businessId, String conversationId});

final threadProvider = FutureProvider.autoDispose
    .family<List<ChatMessage>, ThreadKey>((ref, key) async {
  ref.watch(chatChangesProvider(key.businessId));
  return ref.watch(chatRepositoryProvider).messages(key.conversationId);
});

final quickRepliesProvider = FutureProvider.autoDispose
    .family<List<QuickReply>, String>((ref, businessId) {
  return ref.watch(chatRepositoryProvider).quickReplies(businessId);
});

/// Soft-claim presence (TASK-MOB-012 AC1): conversation_id -> member ids
/// currently viewing that thread. AutoDispose tears the presence channel
/// down when the last thread view closes.
final conversationViewersProvider = StreamProvider.autoDispose
    .family<Map<String, Set<String>>, String>((ref, businessId) {
  final repo = ref.watch(chatRepositoryProvider);
  ref.onDispose(() => repo.disposeViewers(businessId));
  return repo.conversationViewers(businessId);
});
