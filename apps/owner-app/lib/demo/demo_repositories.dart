// In-memory demo repositories and Riverpod overrides (TASK-MOB-015).
// Guarantees zero production network calls while in demo mode.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_controller.dart';
import '../auth/auth_gateway.dart';
import '../auth/auth_providers.dart';
import '../auth/membership_loader.dart';
import '../config.dart';
import '../data/account_repository.dart';
import '../data/call_log_models.dart';
import '../data/call_log_repository.dart';
import '../data/callback_repository.dart';
import '../data/chat_models.dart';
import '../data/chat_repository.dart';
import '../data/feed_models.dart';
import '../data/feed_repository.dart';
import '../data/insights_repository.dart';
import '../data/notification_models.dart';
import '../data/notification_repository.dart';
import '../data/photo_models.dart';
import '../data/photo_repository.dart';
import '../data/profile_models.dart';
import '../data/profile_repository.dart';
import '../data/publish_repository.dart';
import '../data/settings_repository.dart';
import '../data/site_content_models.dart';
import '../data/site_content_repository.dart';
import '../data/team_models.dart';
import '../data/team_repository.dart';
import '../providers/config_provider.dart';
import '../services/callback_launcher.dart';
import '../services/invite_sharer.dart';
import '../services/on_duty_service_monitor.dart';
import 'demo_fixtures.dart';
import 'demo_mode.dart';

List<Override> buildDemoOverrides({required DemoSession session, required VoidCallback onExit}) {
  final store = session.store;
  final uid = session.userId;
  final gateway = DemoAuthGateway(userId: uid, onSignOut: onExit);

  return [
    configProvider.overrideWith((ref) => AppConfig.fromJson(const {})),
    authUidProvider.overrideWithValue(uid),
    authGatewayProvider.overrideWithValue(gateway),
    authControllerProvider.overrideWith(
      (ref) =>
          DemoAuthController(gateway: gateway, redirectOrigin: kDefaultAppLinkOrigin, userId: uid),
    ),
    membershipLoaderProvider.overrideWithValue(
      (String userId) async => [
        BusinessMembership(businessId: kDemoBusinessId, role: session.role.name),
      ],
    ),
    profileRepositoryProvider.overrideWithValue(DemoProfileRepository(store)),
    accountRepositoryProvider.overrideWithValue(
      DemoAccountRepository(store, userId: uid, role: session.role.name),
    ),
    teamRepositoryProvider.overrideWithValue(DemoTeamRepository(store, currentUserId: uid)),
    chatRepositoryProvider.overrideWithValue(DemoChatRepository(store)),
    callbackRepositoryProvider.overrideWithValue(DemoCallbackRepository(store)),
    photoRepositoryProvider.overrideWithValue(DemoPhotoRepository(store)),
    feedRepositoryProvider.overrideWithValue(DemoFeedRepository(store)),
    siteContentRepositoryProvider.overrideWithValue(DemoSiteContentRepository(store)),
    publishRepositoryProvider.overrideWithValue(DemoPublishRepository(store)),
    insightsRepositoryProvider.overrideWithValue(DemoInsightsRepository(store)),
    settingsRepositoryProvider.overrideWithValue(DemoSettingsRepository(store)),
    notificationRepositoryProvider.overrideWithValue(DemoNotificationRepository()),
    notificationProbeProvider.overrideWithValue(DemoNotificationProbe()),
    callbackLauncherProvider.overrideWithValue(DemoCallbackLauncher()),
    inviteSharerProvider.overrideWithValue(DemoInviteSharer()),
    onDutyServiceMonitorProvider.overrideWithValue(DemoOnDutyServiceMonitor()),
  ];
}

class NoopAuthGateway implements AuthGateway {
  const NoopAuthGateway();

  @override
  bool get hasSession => false;

  @override
  Future<void> restoreSession() async {}

  @override
  Future<void> sendMagicLink(String email, {required String redirectTo}) async {}

  @override
  Future<void> signOut() async {}

  @override
  Stream<AuthEvent> get authStateChanges => const Stream.empty();
}

class DemoAuthController extends AuthController {
  DemoAuthController({
    required super.gateway,
    required super.redirectOrigin,
    required String userId,
  }) {
    state = Authenticated(userId);
  }
}

class DemoAuthGateway implements AuthGateway {
  DemoAuthGateway({required this.userId, required this.onSignOut});

  final String userId;
  final VoidCallback onSignOut;
  final _controller = StreamController<AuthEvent>.broadcast();

  @override
  bool get hasSession => true;

  @override
  Future<void> restoreSession() async {
    _controller.add(AuthSignedIn(userId));
  }

  @override
  Future<void> sendMagicLink(String email, {required String redirectTo}) async {
    _controller.add(AuthSignedIn(userId));
  }

  @override
  Future<void> signOut() async {
    _controller.add(AuthSignedOut());
    onSignOut();
  }

  @override
  Stream<AuthEvent> get authStateChanges => _controller.stream;
}

class DemoProfileRepository implements ProfileRepository {
  DemoProfileRepository(this._store);

  final DemoFixtureStore _store;

  @override
  Future<BusinessProfile> load(String businessId) async => _store.profile;

  @override
  Future<void> save(String businessId, BusinessProfile profile) async {
    _store.profile = profile;
  }

  @override
  Future<String> createBusiness(String name) async => kDemoBusinessId;
}

class DemoAccountRepository implements AccountRepository {
  DemoAccountRepository(this._store, {required this.userId, required this.role});

  final DemoFixtureStore _store;
  final String userId;
  final String role;
  String? _displayName;
  String _phone = '+1 (503) 555-0192';

  TeamMember? get _member {
    for (final m in _store.members) {
      if (m.userId == userId) return m;
    }
    return null;
  }

  String get _email {
    final member = _member;
    final raw = (member?.displayName ?? role).split('(').first.trim();
    final handle = raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '');
    return '${handle.isEmpty ? role : handle}@cedaroptical.com';
  }

  @override
  Future<AccountProfile> load() async {
    return AccountProfile(
      displayName: _displayName ?? _member?.displayName ?? '',
      email: _email,
      phone: _phone,
    );
  }

  @override
  Future<void> save({required String displayName, required String phone}) async {
    _displayName = displayName.trim();
    _phone = phone.trim();
    if (_displayName!.isNotEmpty) {
      _store.members = [
        for (final m in _store.members)
          if (m.userId == userId)
            TeamMember(
              userId: m.userId,
              displayName: _displayName!,
              role: m.role,
              onDuty: m.onDuty,
              joinedAt: m.joinedAt,
              activity: m.activity,
              notificationHealth: m.notificationHealth,
            )
          else
            m,
      ];
    }
  }

  @override
  Future<void> deleteAccount() async {
    final owners = _store.members.where((m) => m.role == 'owner').length;
    if (role == 'owner' && owners <= 1) {
      throw const LastOwnerMustDeleteBusinessException();
    }
    _store.members = _store.members.where((m) => m.userId != userId).toList(growable: false);
  }
}

class DemoTeamRepository implements TeamRepository {
  DemoTeamRepository(this._store, {required this.currentUserId});

  final DemoFixtureStore _store;
  final String currentUserId;
  int _inviteSeq = 0;

  @override
  Future<List<TeamMember>> members(String businessId) async => List.unmodifiable(_store.members);

  @override
  Future<Map<String, MemberActivity>> activity(
    String businessId, {
    Duration window = kTeamActivityWindow,
  }) async => {for (final m in _store.members) m.userId: m.activity};

  @override
  Future<Map<String, MemberNotificationHealth>> notificationHealth(
    String businessId,
    List<String> userIds,
  ) async => {for (final m in _store.members) m.userId: m.notificationHealth};

  @override
  Future<List<PendingInvite>> pendingInvites(String businessId) async =>
      List.unmodifiable(_store.pendingInvites);

  @override
  Future<String> createInvite({required String businessId, required String invitedName}) async {
    _inviteSeq++;
    _store.pendingInvites.add(
      PendingInvite(
        id: 'demo-inv-new-$_inviteSeq',
        invitedName: invitedName,
        createdAt: DateTime.now().toUtc(),
        expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
      ),
    );
    return 'demo-invite-token-$_inviteSeq';
  }

  @override
  Future<void> revokeInvite(String inviteId) async {
    _store.pendingInvites.removeWhere((i) => i.id == inviteId);
  }

  @override
  Future<void> removeMember({required String businessId, required String userId}) async {
    _store.members.removeWhere((m) => m.userId == userId);
  }

  @override
  Future<void> leaveBusiness(String businessId) async {
    _store.members.removeWhere((m) => m.userId == currentUserId);
  }

  @override
  Future<String> acceptInvite(String token) async => kDemoBusinessId;

  @override
  Future<bool> myOnDuty(String businessId) async => _store.members
      .firstWhere((m) => m.userId == currentUserId, orElse: () => _store.members.first)
      .onDuty;

  @override
  Future<void> setOnDuty(String businessId, bool value) async {
    _store.members = [
      for (final m in _store.members)
        if (m.userId == currentUserId)
          TeamMember(
            userId: m.userId,
            displayName: m.displayName,
            role: m.role,
            onDuty: value,
            joinedAt: m.joinedAt,
            activity: m.activity,
            notificationHealth: m.notificationHealth,
          )
        else
          m,
    ];
  }
}

class DemoChatRepository implements ChatRepository {
  DemoChatRepository(this._store);

  final DemoFixtureStore _store;
  final _changes = StreamController<ChatEvent>.broadcast();
  final _typing = StreamController<Set<String>>.broadcast();
  final _viewers = StreamController<Map<String, Set<String>>>.broadcast();
  int _msgSeq = 0;

  @override
  Stream<ChatEvent> changes(String businessId) => _changes.stream;

  @override
  Future<void> disposeChanges(String businessId) async {}

  @override
  Stream<Set<String>> typing(String businessId) => _typing.stream;

  @override
  Future<void> disposeTyping(String businessId) async {}

  @override
  Stream<Map<String, Set<String>>> conversationViewers(String businessId) => _viewers.stream;

  @override
  Future<void> trackConversationView({
    required String businessId,
    required String conversationId,
    required String userId,
  }) async {}

  @override
  Future<void> untrackConversationView(String businessId) async {}

  @override
  Future<void> disposeViewers(String businessId) async {}

  @override
  Future<List<Conversation>> conversations(String businessId) async {
    final list = [..._store.conversations];
    list.sort((a, b) {
      final ta = a.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final tb = b.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return tb.compareTo(ta);
    });
    return list;
  }

  @override
  Future<List<ChatMessage>> messages(String conversationId) async =>
      List.unmodifiable(_store.messagesByConversation[conversationId] ?? const []);

  @override
  Future<List<QuickReply>> quickReplies(String businessId) async =>
      List.unmodifiable(_store.quickReplies);

  @override
  Future<ChatMessage> sendTeamMessage({
    required String conversationId,
    required String businessId,
    required String senderUserId,
    required String body,
  }) async {
    _msgSeq++;
    final now = DateTime.now().toUtc();
    final msg = ChatMessage(
      id: 'demo-msg-new-$_msgSeq',
      conversationId: conversationId,
      sender: 'team',
      body: body,
      senderUserId: senderUserId,
      createdAt: now,
    );
    _store.messagesByConversation.putIfAbsent(conversationId, () => []).add(msg);
    _store.conversations = [
      for (final c in _store.conversations)
        if (c.id == conversationId)
          Conversation(
            id: c.id,
            businessId: c.businessId,
            visitorId: c.visitorId,
            status: c.status,
            visitorName: c.visitorName,
            visitorContact: c.visitorContact,
            visitorBlocked: c.visitorBlocked,
            unreadOwner: false,
            unanswered: false,
            handledByUserId: senderUserId,
            lastMessageAt: now,
            createdAt: c.createdAt,
          )
        else
          c,
    ];
    _changes.add(
      MessageEvent(conversationId: conversationId, messageId: msg.id, sender: msg.sender),
    );
    return msg;
  }

  @override
  Future<void> markDelivered(String conversationId) async {}

  @override
  Future<void> markRead(String conversationId) async {
    _store.conversations = [
      for (final c in _store.conversations)
        if (c.id == conversationId)
          Conversation(
            id: c.id,
            businessId: c.businessId,
            visitorId: c.visitorId,
            status: c.status,
            visitorName: c.visitorName,
            visitorContact: c.visitorContact,
            visitorBlocked: c.visitorBlocked,
            unreadOwner: false,
            unanswered: c.unanswered,
            handledByUserId: c.handledByUserId,
            lastMessageAt: c.lastMessageAt,
            createdAt: c.createdAt,
          )
        else
          c,
    ];
  }

  @override
  Future<void> resolveConversation(String conversationId) async {
    _store.conversations = [
      for (final c in _store.conversations)
        if (c.id == conversationId)
          Conversation(
            id: c.id,
            businessId: c.businessId,
            visitorId: c.visitorId,
            status: 'closed',
            visitorName: c.visitorName,
            visitorContact: c.visitorContact,
            visitorBlocked: c.visitorBlocked,
            unreadOwner: false,
            unanswered: false,
            handledByUserId: c.handledByUserId,
            lastMessageAt: c.lastMessageAt,
            createdAt: c.createdAt,
          )
        else
          c,
    ];
  }

  @override
  Future<void> blockVisitor(String visitorId) async {}

  @override
  Future<void> reportSpam({required String businessId, required String note}) async {}
}

class DemoCallLogRepository implements CallLogRepository {
  DemoCallLogRepository(this._store);

  final DemoFixtureStore _store;

  @override
  Future<List<CallLogEntry>> calls(String businessId) async => List.unmodifiable(_store.callLog);
}

class DemoFeedRepository implements FeedRepository {
  DemoFeedRepository(this._store);

  final DemoFixtureStore _store;

  @override
  Future<List<FeedPost>> posts(String businessId) async => List.unmodifiable(_store.feedPosts);

  @override
  Future<FeedPost> publish(String businessId, FeedPostDraft draft) async {
    final post = FeedPost(
      id: 'demo-post-${_store.feedPosts.length + 1}',
      authorName: draft.authorName,
      authorHandle: draft.authorHandle,
      verified: true,
      createdAt: draft.createdAt,
      body: draft.body,
      mediaKind: draft.mediaKind,
      mediaAsset: draft.mediaAsset ?? _defaultAssetFor(draft.mediaKind),
      videoDuration: draft.mediaKind == FeedMediaKind.video
          ? (draft.videoDuration == Duration.zero
                ? const Duration(seconds: 14)
                : draft.videoDuration)
          : Duration.zero,
    );
    _store.feedPosts = [post, ..._store.feedPosts];
    return post;
  }

  @override
  Future<FeedPost> updatePost(String businessId, String postId, String body) async {
    final index = _store.feedPosts.indexWhere((p) => p.id == postId);
    if (index < 0) throw StateError('Feed post not found');
    final updated = _store.feedPosts[index].copyWith(body: body);
    _store.feedPosts = [..._store.feedPosts]..[index] = updated;
    return updated;
  }

  @override
  Future<void> deletePost(String businessId, String postId) async {
    _store.feedPosts = _store.feedPosts.where((p) => p.id != postId).toList();
  }

  String? _defaultAssetFor(FeedMediaKind kind) => switch (kind) {
    FeedMediaKind.photo => 'assets/feed/feed_photo.png',
    FeedMediaKind.video => 'assets/feed/feed_video.png',
    FeedMediaKind.none => null,
  };
}

class DemoCallbackRepository implements CallbackRepository {
  DemoCallbackRepository(this._store);

  final DemoFixtureStore _store;

  @override
  Future<List<Callback>> callbacks(String businessId) async {
    final sorted = [..._store.callbacks]
      ..sort((a, b) {
        final ta = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final tb = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return tb.compareTo(ta);
      });
    return sorted;
  }

  @override
  Future<void> markDone({required String callbackId, required String userId}) async {
    final now = DateTime.now().toUtc();
    _store.callbacks = [
      for (final cb in _store.callbacks)
        if (cb.id == callbackId) cb.withHandled(userId: userId, at: now) else cb,
    ];
  }

  @override
  Future<ContactSettings> loadContactSettings(String businessId) async => _store.contactSettings;

  @override
  Future<void> saveContactSettings(String businessId, ContactSettings value) async {
    _store.contactSettings = value;
  }
}

class DemoPhotoRepository implements PhotoRepository {
  DemoPhotoRepository(this._store);

  final DemoFixtureStore _store;

  @override
  Future<List<Photo>> list(String businessId) async => List.unmodifiable(_store.photos);

  @override
  Future<PhotoUploadTicket> beginUpload({
    required String businessId,
    String? altText,
    bool isLogo = false,
  }) async => PhotoUploadTicket(
    photoId: 'demo-photo-${_store.photos.length + 1}',
    storageKey: '$businessId/demo/original',
    token: 'demo-token',
    isLogo: isLogo,
  );

  @override
  Future<void> putOriginal(PhotoUploadTicket ticket, Uint8List bytes) async {}

  @override
  Future<void> cancelUpload(PhotoUploadTicket ticket) async {}

  @override
  Future<void> setHero(String businessId, String photoId) async {}

  @override
  Future<void> updateAlt(String businessId, String photoId, String? altText) async {}

  @override
  Future<void> reorder(String businessId, List<String> photoIdsInOrder) async {}

  @override
  Future<void> delete(String businessId, String photoId) async {
    _store.photos.removeWhere((p) => p.id == photoId);
  }
}

class DemoSiteContentRepository implements SiteContentRepository {
  DemoSiteContentRepository(this._store);

  final DemoFixtureStore _store;

  @override
  Future<SiteContent> generate(String businessId, {bool force = false}) async => _store.siteContent;

  @override
  Future<SiteContent?> load(String businessId) async => _store.siteContent;

  @override
  Future<int> saveAndEnqueueBuild(String businessId, SiteContent content) async {
    _store.siteContent = content;
    return 1;
  }
}

class DemoPublishRepository implements PublishRepository {
  DemoPublishRepository(this._store);

  final DemoFixtureStore _store;

  @override
  Future<SiteState?> load(String businessId) async => _store.siteState;

  @override
  Future<void> publish(String businessId) async {
    _store.siteState = SiteState(
      version: _store.siteState.version + 1,
      buildStatus: 'done',
      publishedAt: DateTime.now().toUtc(),
      url: 'https://demo.lokalaku.example',
    );
  }

  @override
  Future<void> unpublish(String businessId) async {
    _store.siteState = SiteState(
      version: _store.siteState.version,
      buildStatus: 'done',
      publishedAt: null,
      url: _store.siteState.url,
    );
  }
}

class DemoInsightsRepository implements InsightsRepository {
  DemoInsightsRepository(this._store);

  final DemoFixtureStore _store;

  @override
  Future<WeeklyInsights> load(String businessId) async => _store.insights;
}

class DemoSettingsRepository implements SettingsRepository {
  DemoSettingsRepository(this._store);

  final DemoFixtureStore _store;
  int _qrSeq = 0;

  @override
  Future<AutoReplySettings> loadAutoReply(String businessId) async => _store.autoReply;

  @override
  Future<void> saveAutoReply(String businessId, AutoReplySettings settings) async {
    _store.autoReply = settings;
  }

  @override
  Future<List<QuickReply>> quickReplies(String businessId) async =>
      List.unmodifiable(_store.quickReplies);

  @override
  Future<void> addQuickReply(String businessId, QuickReply reply) async {
    _qrSeq++;
    _store.quickReplies = [
      ..._store.quickReplies,
      QuickReply(id: 'demo-qr-new-$_qrSeq', label: reply.label, body: reply.body, sort: reply.sort),
    ];
  }

  @override
  Future<void> deleteQuickReply(String replyId) async {
    _store.quickReplies = _store.quickReplies.where((q) => q.id != replyId).toList();
  }

  @override
  Future<List<BlockedVisitor>> blockedVisitors(String businessId) async =>
      List.unmodifiable(_store.blockedVisitors);

  @override
  Future<void> setVisitorBlocked(String visitorId, bool blocked) async {}

  @override
  Future<void> deleteBusiness(String businessId) async {}
}

class DemoNotificationRepository implements NotificationRepository {
  @override
  Future<DateTime?> lastPushOkAt(String userId) async => DateTime.now().toUtc();

  @override
  Future<bool> hasRegisteredToken(String userId) async => true;

  @override
  Future<bool> knowsToken(String userId, String token) async => true;

  @override
  Future<void> upsertDevice({
    required String userId,
    required String token,
    required String platform,
    required String model,
    required String osVersion,
  }) async {}

  @override
  Future<bool> sendTestPush(String userId) async => true;

  @override
  Future<void> logAppEvent(
    String businessId,
    String type, [
    Map<String, Object?> props = const {},
  ]) async {}
}

class DemoNotificationProbe implements NotificationProbe {
  @override
  Future<DeviceProbe> probe() async => const DeviceProbe(
    supported: true,
    brand: 'Demo',
    model: 'Simulator',
    osVersion: '14',
    platform: 'android',
    permissionGranted: true,
    batteryExempt: true,
    exactAlarmAllowed: true,
    fullScreenAllowed: true,
  );

  @override
  Future<bool> requestNotificationPermission() async => true;

  @override
  Future<void> openOem(OemAction action) async {}
}

class DemoCallbackLauncher implements CallbackLauncher {
  @override
  Future<bool> dial(String phone) async => true;

  @override
  Future<bool> whatsapp({required String phone, required String message}) async => true;
}

class DemoInviteSharer implements InviteSharer {
  @override
  Future<void> share(String text, {String? subject}) async {}
}

class DemoOnDutyServiceMonitor implements OnDutyServiceMonitor {
  @override
  Future<void> start({required String title}) async {}

  @override
  Future<void> stop() async {}
}
