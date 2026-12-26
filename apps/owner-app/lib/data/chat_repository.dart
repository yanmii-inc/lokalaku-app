// Owner-side chat repository (TASK-MOB-007). Reads and writes use the owned
// Rust API. Until its websocket feed is available, the repository uses a
// small polling seam for inbox deltas and presence snapshots.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import '../providers/config_provider.dart';
import '../services/rust_api_client.dart';
import 'chat_models.dart';

sealed class ChatEvent {
  const ChatEvent();
}

class MessageEvent extends ChatEvent {
  const MessageEvent({required this.conversationId, required this.messageId, required this.sender});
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

ChatEvent? chatEventFromRow({required String table, required Map<String, dynamic> newRecord}) {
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

abstract class ChatRepository {
  Future<List<Conversation>> conversations(String businessId);
  Future<List<ChatMessage>> messages(String conversationId);
  Future<List<QuickReply>> quickReplies(String businessId);
  Future<ChatMessage> sendTeamMessage({
    required String conversationId,
    required String businessId,
    required String senderUserId,
    required String body,
  });
  Future<void> markDelivered(String conversationId);
  Future<void> markRead(String conversationId);
  Future<void> resolveConversation(String conversationId);
  Future<void> blockVisitor(String visitorId);
  Future<void> reportSpam({required String businessId, required String note});
  Stream<ChatEvent> changes(String businessId);
  Future<void> disposeChanges(String businessId);
  Stream<Set<String>> typing(String businessId);
  Future<void> disposeTyping(String businessId);
  Stream<Map<String, Set<String>>> conversationViewers(String businessId);
  Future<void> trackConversationView({
    required String businessId,
    required String conversationId,
    required String userId,
  });
  Future<void> untrackConversationView(String businessId);
  Future<void> disposeViewers(String businessId);
}

class RustChatRepository implements ChatRepository {
  RustChatRepository(this._api);
  final RustApiClient _api;
  final _changeSubs = <String, StreamController<ChatEvent>>{};
  final _changeTimers = <String, Timer>{};
  final _changeSnapshots = <String, Map<String, String>>{};
  final _typingSubs = <String, StreamController<Set<String>>>{};
  final _typingTimers = <String, Timer>{};
  final _viewerSubs = <String, StreamController<Map<String, Set<String>>>>{};
  final _viewerTimers = <String, Timer>{};
  final _trackedViews = <String, ({String conversationId, String userId})>{};

  @override
  Future<List<Conversation>> conversations(String businessId) async {
    final response = await _api.get('/businesses/$businessId/conversations');
    return [
      for (final raw in (response['conversations'] as List<dynamic>? ?? const []))
        Conversation.fromDbRow(Map<String, dynamic>.from(raw as Map)),
    ];
  }

  @override
  Future<List<ChatMessage>> messages(String conversationId) async {
    final response = await _api.get('/conversations/$conversationId/messages');
    final result = [
      for (final raw in (response['messages'] as List<dynamic>? ?? const []))
        ChatMessage.fromDbRow(Map<String, dynamic>.from(raw as Map)),
    ];
    result.sort(ChatMessage.byTime);
    return result;
  }

  @override
  Future<List<QuickReply>> quickReplies(String businessId) async {
    final response = await _api.get('/businesses/$businessId/quick-replies');
    return [
      for (final raw in (response['quick_replies'] as List<dynamic>? ?? const []))
        QuickReply.fromDbRow(Map<String, dynamic>.from(raw as Map)),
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
    if (text.isEmpty) throw ArgumentError('Message body must not be empty');
    if (text.length > 2000) throw ArgumentError('Message body exceeds 2000 characters');
    final response = await _api.post(
      '/businesses/$businessId/conversations/$conversationId/messages',
      body: {
        'body': text,
        'client_msg_id': '${DateTime.now().microsecondsSinceEpoch}-${Object().hashCode.abs()}',
      },
    );
    return ChatMessage.fromDbRow(Map<String, dynamic>.from(response['message'] as Map));
  }

  @override
  Future<void> markDelivered(String conversationId) async {
    await _api.post('/conversations/$conversationId/messages/delivered');
  }

  @override
  Future<void> markRead(String conversationId) async {
    await _api.post('/conversations/$conversationId/read');
  }

  @override
  Future<void> resolveConversation(String conversationId) async {
    await _api.post('/conversations/$conversationId/resolve');
  }

  @override
  Future<void> blockVisitor(String visitorId) async {
    await _api.patch('/visitors/$visitorId', body: {'blocked': true});
  }

  @override
  Future<void> reportSpam({required String businessId, required String note}) async {
    await _api.post('/businesses/$businessId/spam-reports', body: {'note': note});
  }

  @override
  Stream<ChatEvent> changes(String businessId) {
    final existing = _changeSubs[businessId];
    if (existing != null) return existing.stream;
    final controller = StreamController<ChatEvent>.broadcast();
    _changeSubs[businessId] = controller;
    Future<void> poll() async {
      try {
        final current = <String, String>{};
        for (final conversation in await conversations(businessId)) {
          current[conversation.id] =
              '${conversation.lastMessageAt?.toIso8601String()}|${conversation.unreadOwner}';
          final previous = _changeSnapshots[businessId]?[conversation.id];
          if (_changeSnapshots[businessId] != null && previous != current[conversation.id]) {
            controller.add(ConversationEvent(conversationId: conversation.id));
          }
        }
        _changeSnapshots[businessId] = current;
      } catch (_) {}
    }

    unawaited(poll());
    _changeTimers[businessId] = Timer.periodic(
      const Duration(seconds: 3),
      (_) => unawaited(poll()),
    );
    return controller.stream;
  }

  @override
  Future<void> disposeChanges(String businessId) async {
    _changeTimers.remove(businessId)?.cancel();
    _changeSnapshots.remove(businessId);
    await _changeSubs.remove(businessId)?.close();
  }

  @override
  Stream<Set<String>> typing(String businessId) {
    final existing = _typingSubs[businessId];
    if (existing != null) return existing.stream;
    final controller = StreamController<Set<String>>.broadcast();
    _typingSubs[businessId] = controller;
    Future<void> poll() async {
      try {
        final response = await _api.get('/businesses/$businessId/typing');
        controller.add({
          for (final id in (response['visitor_ids'] as List<dynamic>? ?? const [])) id as String,
        });
      } catch (_) {}
    }

    unawaited(poll());
    _typingTimers[businessId] = Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(poll()),
    );
    return controller.stream;
  }

  @override
  Future<void> disposeTyping(String businessId) async {
    _typingTimers.remove(businessId)?.cancel();
    await _typingSubs.remove(businessId)?.close();
  }

  @override
  Stream<Map<String, Set<String>>> conversationViewers(String businessId) {
    final existing = _viewerSubs[businessId];
    if (existing != null) return existing.stream;
    final controller = StreamController<Map<String, Set<String>>>.broadcast();
    _viewerSubs[businessId] = controller;
    Future<void> poll() async {
      try {
        final response = await _api.get('/businesses/$businessId/viewers');
        final raw = response['viewers'];
        final result = <String, Set<String>>{};
        if (raw is Map) {
          for (final entry in raw.entries) {
            final viewers = entry.value as List<dynamic>? ?? const [];
            result[entry.key.toString()] = {for (final id in viewers) id.toString()};
          }
        }
        controller.add(result);
      } catch (_) {}
    }

    unawaited(poll());
    _viewerTimers[businessId] = Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(poll()),
    );
    return controller.stream;
  }

  @override
  Future<void> trackConversationView({
    required String businessId,
    required String conversationId,
    required String userId,
  }) async {
    _trackedViews[businessId] = (conversationId: conversationId, userId: userId);
    await _api.post(
      '/businesses/$businessId/viewers',
      body: {'conversation_id': conversationId, 'user_id': userId},
    );
  }

  @override
  Future<void> untrackConversationView(String businessId) async {
    _trackedViews.remove(businessId);
    await _api.delete('/businesses/$businessId/viewers');
  }

  @override
  Future<void> disposeViewers(String businessId) async {
    _viewerTimers.remove(businessId)?.cancel();
    _trackedViews.remove(businessId);
    await _viewerSubs.remove(businessId)?.close();
  }
}

class UnavailableChatRepository implements ChatRepository {
  const UnavailableChatRepository();
  StateError get _error => StateError('Chat API is unavailable');
  @override
  Future<List<Conversation>> conversations(String businessId) => Future.error(_error);
  @override
  Future<List<ChatMessage>> messages(String conversationId) => Future.error(_error);
  @override
  Future<List<QuickReply>> quickReplies(String businessId) => Future.error(_error);
  @override
  Future<ChatMessage> sendTeamMessage({
    required String conversationId,
    required String businessId,
    required String senderUserId,
    required String body,
  }) => Future.error(_error);
  @override
  Future<void> markDelivered(String conversationId) => Future.error(_error);
  @override
  Future<void> markRead(String conversationId) => Future.error(_error);
  @override
  Future<void> resolveConversation(String conversationId) => Future.error(_error);
  @override
  Future<void> blockVisitor(String visitorId) => Future.error(_error);
  @override
  Future<void> reportSpam({required String businessId, required String note}) =>
      Future.error(_error);
  @override
  Stream<ChatEvent> changes(String businessId) => const Stream.empty();
  @override
  Future<void> disposeChanges(String businessId) async {}
  @override
  Stream<Set<String>> typing(String businessId) => const Stream.empty();
  @override
  Future<void> disposeTyping(String businessId) async {}
  @override
  Stream<Map<String, Set<String>>> conversationViewers(String businessId) => const Stream.empty();
  @override
  Future<void> trackConversationView({
    required String businessId,
    required String conversationId,
    required String userId,
  }) => Future.error(_error);
  @override
  Future<void> untrackConversationView(String businessId) => Future.error(_error);
  @override
  Future<void> disposeViewers(String businessId) async {}
}

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoChatRepository(demo.store);
  final api = ref.watch(rustApiClientProvider);
  return api == null ? const UnavailableChatRepository() : RustChatRepository(api);
});

final chatChangesProvider = StreamProvider.autoDispose.family<ChatEvent, String>((ref, businessId) {
  final repo = ref.watch(chatRepositoryProvider);
  ref.onDispose(() => repo.disposeChanges(businessId));
  return repo.changes(businessId);
});
final typingVisitorsProvider = StreamProvider.autoDispose.family<Set<String>, String>((
  ref,
  businessId,
) {
  final repo = ref.watch(chatRepositoryProvider);
  ref.onDispose(() => repo.disposeTyping(businessId));
  return repo.typing(businessId);
});
final conversationsProvider = FutureProvider.autoDispose.family<List<Conversation>, String>((
  ref,
  businessId,
) async {
  ref.watch(chatChangesProvider(businessId));
  return ref.watch(chatRepositoryProvider).conversations(businessId);
});
typedef ThreadKey = ({String businessId, String conversationId});
final threadProvider = FutureProvider.autoDispose.family<List<ChatMessage>, ThreadKey>((
  ref,
  key,
) async {
  ref.watch(chatChangesProvider(key.businessId));
  return ref.watch(chatRepositoryProvider).messages(key.conversationId);
});
final quickRepliesProvider = FutureProvider.autoDispose.family<List<QuickReply>, String>(
  (ref, businessId) => ref.watch(chatRepositoryProvider).quickReplies(businessId),
);
final conversationViewersProvider = StreamProvider.autoDispose
    .family<Map<String, Set<String>>, String>((ref, businessId) {
      final repo = ref.watch(chatRepositoryProvider);
      ref.onDispose(() => repo.disposeViewers(businessId));
      return repo.conversationViewers(businessId);
    });
