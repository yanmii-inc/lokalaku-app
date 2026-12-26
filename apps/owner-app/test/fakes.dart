// Shared fakes for auth tests (TASK-MOB-002 AC5).
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lokalaku/auth/auth_gateway.dart';
import 'package:lokalaku/data/call_log_models.dart';
import 'package:lokalaku/data/call_log_repository.dart';
import 'package:lokalaku/data/callback_repository.dart';
import 'package:lokalaku/auth/auth_providers.dart';
import 'package:lokalaku/auth/membership_loader.dart';
import 'package:lokalaku/config.dart';
import 'package:lokalaku/data/account_repository.dart';
import 'package:lokalaku/data/chat_models.dart';
import 'package:lokalaku/data/chat_repository.dart';
import 'package:lokalaku/data/feed_models.dart';
import 'package:lokalaku/data/feed_repository.dart';
import 'package:lokalaku/data/notification_models.dart';
import 'package:lokalaku/data/notification_repository.dart';
import 'package:lokalaku/data/photo_models.dart';
import 'package:lokalaku/data/photo_repository.dart';
import 'package:lokalaku/data/profile_models.dart';
import 'package:lokalaku/data/profile_repository.dart';
import 'package:lokalaku/data/team_models.dart';
import 'package:lokalaku/data/team_repository.dart';
import 'package:lokalaku/services/callback_launcher.dart';
import 'package:lokalaku/services/invite_sharer.dart';
import 'package:lokalaku/services/on_duty_service_monitor.dart';
import 'package:lokalaku/providers/config_provider.dart';

/// In-memory Storage fake (locale persistence test).
class FakeStorage implements Storage {
  final Map<String, String> data = {};

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async => data[key] = value;
}

/// Overrides every test container needs: config is built from an empty map
/// (no SharedPreferences / HTTP plugin channels), gateway + membership
/// loader are fakes.
List<Override> baseOverrides({required AuthGateway gateway, required MembershipLoader loader}) => [
  configProvider.overrideWith((ref) => AppConfig.fromJson(const {})),
  authGatewayProvider.overrideWithValue(gateway),
  membershipLoaderProvider.overrideWithValue(loader),
];

class FakeGateway implements AuthGateway {
  FakeGateway();
  final controller = StreamController<AuthEvent>.broadcast();

  /// When set, sendMagicLink waits until this completes (lets tests observe
  /// the transient AuthSending state).
  Completer<void>? gate;

  int signOuts = 0;

  @override
  Future<void> restoreSession() async {}

  @override
  bool get hasSession => false;

  @override
  Future<void> sendMagicLink(String email, {required String redirectTo}) async {
    if (email.isEmpty) throw Exception('invalid email');
    await (gate?.future ?? Future<void>.value());
  }

  @override
  Future<void> signOut() async {
    signOuts++;
  }

  void emitSignedIn(String userId) => controller.add(AuthSignedIn(userId));

  void emitSignedOut() => controller.add(AuthSignedOut());

  @override
  Stream<AuthEvent> get authStateChanges => controller.stream;
}

/// Profile repo fake (TASK-MOB-003): serves [existing] to load() and records
/// saves / creations for assertions. [createError] simulates RPC failure.
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({this.existing, this.createError, this.saveError});

  BusinessProfile? existing;
  Object? createError;
  Object? saveError;
  final saved = <BusinessProfile>[];
  final createdNames = <String>[];

  @override
  Future<BusinessProfile> load(String businessId) async {
    final p = existing;
    if (p == null) throw Exception('business not found');
    return p;
  }

  @override
  Future<void> save(String businessId, BusinessProfile profile) async {
    if (saveError != null) throw saveError!;
    saved.add(profile);
  }

  @override
  Future<String> createBusiness(String name) async {
    if (createError != null) throw createError!;
    createdNames.add(name);
    return 'biz-new';
  }
}

/// Account settings fake: serves [profile] to load(), records saves and
/// delete calls, and can throw configured errors.
class FakeAccountRepository implements AccountRepository {
  FakeAccountRepository({
    this.profile = const AccountProfile(
      displayName: 'Sam Rivera',
      email: 'sam@cedaroptical.com',
      phone: '+1 (503) 555-0192',
    ),
    this.loadError,
    this.saveError,
    this.deleteError,
  });

  AccountProfile profile;
  Object? loadError;
  Object? saveError;
  Object? deleteError;
  final saves = <({String displayName, String phone})>[];
  int deleteCalls = 0;

  @override
  Future<AccountProfile> load() async {
    if (loadError != null) throw loadError!;
    return profile;
  }

  @override
  Future<void> save({required String displayName, required String phone}) async {
    if (saveError != null) throw saveError!;
    saves.add((displayName: displayName, phone: phone));
    profile = profile.copyWith(displayName: displayName, phone: phone);
  }

  @override
  Future<void> deleteAccount() async {
    deleteCalls++;
    if (deleteError != null) throw deleteError!;
  }
}

/// In-memory chat repository for inbox/thread tests. Deltas flow through
/// the same broadcast streams the production implementation exposes, so the
/// realtime-driven UI paths are exercised without a socket.
class FakeChatRepository implements ChatRepository {
  FakeChatRepository({
    this.existing = const [],
    this.replies = const [],
    this.loadError,
    this.sendError,
  });

  final List<Conversation> existing;
  final List<QuickReply> replies;
  final Object? loadError;

  /// When set, sendTeamMessage throws before recording — lets tests drive
  /// the inline send-failure + retry path.
  Object? sendError;

  final sent = <({String conversationId, String businessId, String senderUserId, String body})>[];
  final delivered = <String>[];
  final readMarked = <String>[];
  final resolved = <String>[];
  final blocked = <String>[];
  final reported = <({String businessId, String note})>[];

  final _changes = StreamController<ChatEvent>.broadcast();
  final _typing = StreamController<Set<String>>.broadcast();
  int changesDisposed = 0;

  /// Test entry points mirroring server-side events.
  void emitChange(ChatEvent event) => _changes.add(event);
  void emitTyping(Set<String> visitorIds) => _typing.add(visitorIds);

  @override
  Stream<ChatEvent> changes(String businessId) => _changes.stream;

  @override
  Future<void> disposeChanges(String businessId) async => changesDisposed++;

  @override
  Stream<Set<String>> typing(String businessId) => _typing.stream;

  @override
  Future<void> disposeTyping(String businessId) async {}

  @override
  Future<List<Conversation>> conversations(String businessId) async {
    if (loadError != null) throw loadError!;
    final list = [...existing];
    // Same contract the SQL index provides: last activity first.
    list.sort((a, b) {
      final ta = a.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final tb = b.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return tb.compareTo(ta);
    });
    return list;
  }

  @override
  Future<List<ChatMessage>> messages(String conversationId) async {
    if (loadError != null) throw loadError!;
    return messagesByConversation[conversationId] ?? const [];
  }

  final messagesByConversation = <String, List<ChatMessage>>{};

  @override
  Future<List<QuickReply>> quickReplies(String businessId) async => replies;

  @override
  Future<ChatMessage> sendTeamMessage({
    required String conversationId,
    required String businessId,
    required String senderUserId,
    required String body,
  }) async {
    if (sendError != null) throw sendError!;
    sent.add((
      conversationId: conversationId,
      businessId: businessId,
      senderUserId: senderUserId,
      body: body,
    ));
    return ChatMessage(
      id: 'msg-new-${sent.length}',
      conversationId: conversationId,
      sender: 'team',
      body: body,
      senderUserId: senderUserId,
    );
  }

  @override
  Future<void> markDelivered(String conversationId) async => delivered.add(conversationId);

  @override
  Future<void> markRead(String conversationId) async => readMarked.add(conversationId);

  @override
  Future<void> resolveConversation(String conversationId) async => resolved.add(conversationId);

  @override
  Future<void> blockVisitor(String visitorId) async => blocked.add(visitorId);

  @override
  Future<void> reportSpam({required String businessId, required String note}) async =>
      reported.add((businessId: businessId, note: note));

  // ===== Soft-claim presence (TASK-MOB-012) =====

  final _viewers = StreamController<Map<String, Set<String>>>.broadcast();

  /// Test entry point mirroring team presence on the claim channel.
  void emitViewers(Map<String, Set<String>> map) => _viewers.add(map);

  final trackedViews = <({String conversationId, String userId})>[];
  int untrackCalls = 0;
  int viewersDisposed = 0;

  @override
  Stream<Map<String, Set<String>>> conversationViewers(String businessId) => _viewers.stream;

  @override
  Future<void> trackConversationView({
    required String businessId,
    required String conversationId,
    required String userId,
  }) async {
    trackedViews.add((conversationId: conversationId, userId: userId));
  }

  @override
  Future<void> untrackConversationView(String businessId) async {
    untrackCalls++;
  }

  @override
  Future<void> disposeViewers(String businessId) async {
    viewersDisposed++;
  }
}

/// Fake platform probe: fixed flags, records permission requests and deep
/// links so the health screen and its buttons are fully testable.
class FakeNotificationProbe implements NotificationProbe {
  FakeNotificationProbe({
    this.supported = true,
    this.permission = true,
    this.battery = true,
    this.alarm = true,
    this.fullScreen = false,
    this.brand = 'Xiaomi',
    this.failFirstDeepLink = false,
  });

  final bool supported;
  final bool permission;
  final bool battery;
  final bool alarm;
  final bool fullScreen;
  final String brand;

  /// Simulates OEM settings pages that are not exported on some builds.
  bool failFirstDeepLink;
  int permissionRequests = 0;
  final openedLinks = <OemAction>[];

  DeviceProbe snapshot() => DeviceProbe(
    supported: supported,
    brand: brand,
    model: '22127PN0CG',
    osVersion: '14',
    platform: 'android',
    permissionGranted: permission,
    batteryExempt: battery,
    exactAlarmAllowed: alarm,
    fullScreenAllowed: fullScreen,
  );

  @override
  Future<DeviceProbe> probe() async => snapshot();

  @override
  Future<bool> requestNotificationPermission() async {
    permissionRequests++;
    return permission;
  }

  @override
  Future<void> openOem(OemAction action) async {
    if (failFirstDeepLink && openedLinks.isEmpty) {
      openedLinks.add(action);
      throw StateError('ActivityNotFoundException');
    }
    openedLinks.add(action);
  }
}

class FixedTokenSource implements TokenSource {
  FixedTokenSource(this.token);

  final String? token;

  @override
  Future<String?> currentToken() async => token;
}

/// Fake notification repository: devices are an in-memory map keyed by
/// token; the test-push result is scriptable. Mirrors the receipt read the
/// health provider makes (most recent accepted delivery).
class FakeNotificationRepository implements NotificationRepository {
  FakeNotificationRepository({this.testPushOk = true});

  final bool testPushOk;
  final devices = <String, Map<String, dynamic>>{}; // by fcm_token
  final appEvents = <({String businessId, String type, Map<String, Object?> props})>[];
  int testPushes = 0;
  DateTime? lastOkAt = DateTime.utc(2026, 9, 27, 8);

  @override
  Future<DateTime?> lastPushOkAt(String userId) async => lastOkAt;

  @override
  Future<bool> hasRegisteredToken(String userId) async => devices.isNotEmpty;

  @override
  Future<bool> knowsToken(String userId, String token) async => devices.containsKey(token);

  @override
  Future<void> upsertDevice({
    required String userId,
    required String token,
    required String platform,
    required String model,
    required String osVersion,
  }) async => devices[token] = {
    'user_id': userId,
    'platform': platform,
    'model': model,
    'os_version': osVersion,
  };

  @override
  Future<bool> sendTestPush(String userId) async {
    testPushes++;
    if (testPushOk) lastOkAt = DateTime.now().toUtc();
    return testPushOk;
  }

  @override
  Future<void> logAppEvent(
    String businessId,
    String type, [
    Map<String, Object?> props = const {},
  ]) async {
    appEvents.add((businessId: businessId, type: type, props: props));
  }
}

// ===== Photo fakes (TASK-MOB-004) =====

class FakePhotoPicker implements PhotoPicker {
  FakePhotoPicker({this.cameraPath, this.galleryPath});

  /// Null simulates the user cancelling the system picker.
  String? cameraPath;
  String? galleryPath;
  final calls = <String>[];

  @override
  Future<String?> pickFromCamera() async {
    calls.add('camera');
    return cameraPath;
  }

  @override
  Future<String?> pickFromGallery() async {
    calls.add('gallery');
    return galleryPath;
  }
}

class FakePhotoCompressor implements PhotoCompressor {
  FakePhotoCompressor({Uint8List? result, this.failFirst = false})
    : result = result ?? Uint8List.fromList(const [1, 2, 3]),
      _firstCall = true;

  Uint8List result;
  bool failFirst;
  bool _firstCall;
  final calls = <String>[];

  @override
  Future<Uint8List> compress(String path) async {
    calls.add(path);
    if (failFirst && _firstCall) {
      _firstCall = false;
      throw StateError('compressor exploded');
    }
    return result;
  }
}

class FakePhotoRepository implements PhotoRepository {
  FakePhotoRepository({List<Photo>? existing, this.capReached = false}) : existing = existing ?? [];

  /// Rows returned by [list], in storage order (auto-sorted by sort).
  List<Photo> existing;
  bool capReached;
  int listCalls = 0;

  final begun = <({String businessId, String? altText, bool isLogo})>[];
  final puts = <({String storageKey, Uint8List bytes})>[];
  final cancels = <String>[];
  final heroCalls = <String>[];
  final altCalls = <({String photoId, String? altText})>[];
  final reorderCalls = <List<String>>[];
  final deletes = <String>[];

  int _tickets = 0;
  int putFailures = 0;

  @override
  Future<List<Photo>> list(String businessId) async {
    listCalls++;
    final sorted = [...existing]..sort((a, b) => a.sort.compareTo(b.sort));
    return sorted;
  }

  @override
  Future<PhotoUploadTicket> beginUpload({
    required String businessId,
    String? altText,
    bool isLogo = false,
  }) async {
    if (capReached && !isLogo) throw const PhotoCapReached();
    begun.add((businessId: businessId, altText: altText, isLogo: isLogo));
    _tickets++;
    return PhotoUploadTicket(
      photoId: 'photo-new-$_tickets',
      storageKey: '$businessId/photo-new-$_tickets/original',
      token: 'token-$_tickets',
      isLogo: isLogo,
    );
  }

  @override
  Future<void> putOriginal(PhotoUploadTicket ticket, Uint8List bytes) async {
    if (putFailures > 0) {
      putFailures--;
      throw StateError('upload failed');
    }
    puts.add((storageKey: ticket.storageKey, bytes: bytes));
    // The row was created by beginUpload; bytes landing makes it listable
    // (in production the row exists from begin, variants arrive later).
    if (ticket.isLogo) {
      existing.removeWhere((p) => p.isLogo);
      existing.add(
        Photo(
          id: ticket.photoId,
          storageKey: ticket.storageKey,
          sort: 0,
          isHero: false,
          isLogo: true,
        ),
      );
    } else {
      existing.add(
        Photo(
          id: ticket.photoId,
          storageKey: ticket.storageKey,
          sort: existing.where((p) => !p.isLogo).length,
          isHero: false,
        ),
      );
    }
  }

  @override
  Future<void> cancelUpload(PhotoUploadTicket ticket) async {
    cancels.add(ticket.photoId);
  }

  @override
  Future<void> setHero(String businessId, String photoId) async {
    heroCalls.add(photoId);
    if (!existing.any((p) => p.id == photoId)) return;
    existing = [
      for (final p in existing)
        if (p.isLogo)
          p
        else
          Photo(
            id: p.id,
            storageKey: p.storageKey,
            altText: p.altText,
            sort: p.sort,
            isHero: p.id == photoId,
            variants: p.variants,
          ),
    ];
  }

  @override
  Future<void> updateAlt(String businessId, String photoId, String? altText) async {
    altCalls.add((photoId: photoId, altText: altText));
    existing = [
      for (final p in existing)
        if (p.id == photoId)
          Photo(
            id: p.id,
            storageKey: p.storageKey,
            altText: altText,
            sort: p.sort,
            isHero: p.isHero,
            isLogo: p.isLogo,
            variants: p.variants,
          )
        else
          p,
    ];
  }

  @override
  Future<void> reorder(String businessId, List<String> photoIdsInOrder) async {
    reorderCalls.add(List.of(photoIdsInOrder));
    final byId = {for (final id in photoIdsInOrder) id: photoIdsInOrder.indexOf(id)};
    existing = [
      for (final p in existing)
        if (byId.containsKey(p.id))
          Photo(
            id: p.id,
            storageKey: p.storageKey,
            altText: p.altText,
            sort: byId[p.id]!,
            isHero: p.isHero,
            isLogo: p.isLogo,
            variants: p.variants,
          )
        else
          p,
    ];
  }

  @override
  Future<void> delete(String businessId, String photoId) async {
    deletes.add(photoId);
    existing.removeWhere((p) => p.id == photoId);
  }
}

// ===== Team + invite fakes (TASK-MOB-011) =====

/// In-memory team repository: serves the configured roster / pending
/// invites, mirrors the invalidate-then-reread contract (create appends a
/// pending invite, revoke removes it) and records every mutation.
class FakeTeamRepository implements TeamRepository {
  FakeTeamRepository({
    this.existingMembers = const [],
    this.pending = const [],
    this.activityByUser = const {},
    this.healthByUser = const {},
    this.acceptError = false,
    this.onDuty = false,
  });

  List<TeamMember> existingMembers;
  List<PendingInvite> pending;
  Map<String, MemberActivity> activityByUser;
  Map<String, MemberNotificationHealth> healthByUser;

  /// When true, acceptInvite throws (invalid / expired invite path).
  bool acceptError;

  /// When set, members() throws (team roster load failure path).
  Object? membersError;

  final createdInvites = <({String businessId, String invitedName})>[];
  final revoked = <String>[];
  final removed = <({String businessId, String userId})>[];
  final left = <String>[];
  final accepted = <String>[];

  int _tickets = 0;

  @override
  Future<List<TeamMember>> members(String businessId) async {
    if (membersError != null) throw membersError!;
    return existingMembers;
  }

  @override
  Future<Map<String, MemberActivity>> activity(
    String businessId, {
    Duration window = kTeamActivityWindow,
  }) => Future.value(activityByUser);

  @override
  Future<Map<String, MemberNotificationHealth>> notificationHealth(
    String businessId,
    List<String> userIds,
  ) => Future.value(healthByUser);

  @override
  Future<List<PendingInvite>> pendingInvites(String businessId) async => pending;

  @override
  Future<String> createInvite({required String businessId, required String invitedName}) async {
    createdInvites.add((businessId: businessId, invitedName: invitedName));
    _tickets++;
    pending = [
      ...pending,
      PendingInvite(
        id: 'new-$_tickets',
        invitedName: invitedName,
        createdAt: DateTime.utc(2026, 10, 1, 8),
        expiresAt: DateTime.utc(2026, 10, 3, 8),
      ),
    ];
    return 'raw-token-$_tickets';
  }

  @override
  Future<void> revokeInvite(String inviteId) async {
    revoked.add(inviteId);
    pending = pending.where((i) => i.id != inviteId).toList(growable: false);
  }

  @override
  Future<void> removeMember({required String businessId, required String userId}) async {
    removed.add((businessId: businessId, userId: userId));
    existingMembers = existingMembers.where((m) => m.userId != userId).toList(growable: false);
  }

  @override
  Future<void> leaveBusiness(String businessId) async {
    left.add(businessId);
    existingMembers = const [];
  }

  @override
  Future<String> acceptInvite(String token) async {
    if (acceptError) throw Exception('invite invalid or expired');
    accepted.add(token);
    return 'biz-invited';
  }

  // ===== On-duty toggle (TASK-MOB-012 AC3) =====

  bool onDuty = false;

  /// When true, setOnDuty throws (server write failure path).
  bool onDutyError = false;

  /// When set, setOnDuty parks here — tests hold the write in flight to
  /// observe the optimistic state mid-flight.
  Completer<void>? onDutyGate;
  final onDutyWrites = <bool>[];

  @override
  Future<bool> myOnDuty(String businessId) async => onDuty;

  @override
  Future<void> setOnDuty(String businessId, bool value) async {
    if (onDutyGate != null) await onDutyGate!.future;
    if (onDutyError) throw Exception('set on duty failed');
    onDutyWrites.add(value);
    onDuty = value;
  }
}

/// Records share-sheet calls so tests assert the exact invite text without
/// touching the share_plus method channel.
class FakeInviteSharer implements InviteSharer {
  final shared = <({String text, String? subject})>[];

  @override
  Future<void> share(String text, {String? subject}) async =>
      shared.add((text: text, subject: subject));
}

// ===== Call log fakes (TASK-MOB-051) =====

class FakeCallLogRepository implements CallLogRepository {
  FakeCallLogRepository({this.entries = const [], this.loadError});

  List<CallLogEntry> entries;
  Object? loadError;
  int listCalls = 0;

  @override
  Future<List<CallLogEntry>> calls(String businessId) async {
    listCalls++;
    if (loadError != null) throw loadError!;
    return List.unmodifiable(entries);
  }
}

// ===== Callback fakes (TASK-MOB-013) =====

/// In-memory callback repository: serves [existing] and mirrors the
/// mark-done contract (status flips to handled with actor + time), so the
/// invalidate-then-reread path the screen uses is exercised for real.
class FakeCallbackRepository implements CallbackRepository {
  FakeCallbackRepository({
    List<Callback>? existing,
    ContactSettings? settings,
    this.markDoneError = false,
  }) : existing = existing ?? [],
       settings = settings ?? const ContactSettings();

  List<Callback> existing;
  ContactSettings settings;
  bool markDoneError;
  int listCalls = 0;

  final markedDone = <({String callbackId, String userId, DateTime? at})>[];
  final savedSettings = <ContactSettings>[];

  @override
  Future<List<Callback>> callbacks(String businessId) async {
    listCalls++;
    // Same contract as the SQL index: newest first.
    final sorted = [...existing]
      ..sort((a, b) {
        final ta = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final tb = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return tb.compareTo(ta);
      });
    return sorted;
  }

  @override
  Future<void> markDone({required String callbackId, required String userId}) async {
    if (markDoneError) throw Exception('mark done failed');
    markedDone.add((callbackId: callbackId, userId: userId, at: DateTime.now().toUtc()));
    existing = [
      for (final cb in existing)
        if (cb.id == callbackId) cb.withHandled(userId: userId, at: DateTime.now().toUtc()) else cb,
    ];
  }

  @override
  Future<ContactSettings> loadContactSettings(String businessId) async => settings;

  @override
  Future<void> saveContactSettings(String businessId, ContactSettings value) async {
    savedSettings.add(value);
    settings = value;
  }
}

/// Records dialer / wa.me calls so tests assert the exact tel: number and
/// wa.me link without touching url_launcher's method channel.
class FakeCallbackLauncher implements CallbackLauncher {
  bool succeed = true;
  final dialed = <String>[];
  final waOpened = <({String phone, String message})>[];

  @override
  Future<bool> dial(String phone) async {
    dialed.add(phone);
    return succeed;
  }

  @override
  Future<bool> whatsapp({required String phone, required String message}) async {
    waOpened.add((phone: phone, message: message));
    return succeed;
  }
}

// ===== On-duty service fakes (TASK-MOB-012) =====

/// Records foreground-service start/stop calls so the toggle's monitor
/// wiring is asserted without a real method channel.
class FakeOnDutyServiceMonitor implements OnDutyServiceMonitor {
  final starts = <String>[];
  int stops = 0;

  @override
  Future<void> start({required String title}) async {
    starts.add(title);
  }

  @override
  Future<void> stop() async {
    stops++;
  }
}

class FakeFeedRepository implements FeedRepository {
  FakeFeedRepository({List<FeedPost> existing = const [], this.loadError, this.publishError})
    : _posts = List.of(existing);

  final List<FeedPost> _posts;
  final Object? loadError;
  final Object? publishError;
  final published = <FeedPostDraft>[];
  final updatedBodies = <String, String>{};
  final deletedIds = <String>[];

  @override
  Future<List<FeedPost>> posts(String businessId) async {
    if (loadError != null) throw loadError!;
    return List.unmodifiable(_posts);
  }

  @override
  Future<FeedPost> publish(String businessId, FeedPostDraft draft) async {
    if (publishError != null) throw publishError!;
    published.add(draft);
    final post = FeedPost(
      id: 'fake-post-${_posts.length + 1}',
      authorName: draft.authorName,
      authorHandle: draft.authorHandle,
      verified: true,
      createdAt: draft.createdAt,
      body: draft.body,
      mediaKind: draft.mediaKind,
      mediaAsset:
          draft.mediaAsset ??
          switch (draft.mediaKind) {
            FeedMediaKind.photo => 'assets/feed/feed_photo.png',
            FeedMediaKind.video => 'assets/feed/feed_video.png',
            FeedMediaKind.none => null,
          },
      videoDuration: draft.videoDuration,
    );
    _posts.insert(0, post);
    return post;
  }

  @override
  Future<FeedPost> updatePost(String businessId, String postId, String body) async {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index < 0) throw StateError('Feed post not found');
    final updated = _posts[index].copyWith(body: body);
    _posts[index] = updated;
    updatedBodies[postId] = body;
    return updated;
  }

  @override
  Future<void> deletePost(String businessId, String postId) async {
    _posts.removeWhere((p) => p.id == postId);
    deletedIds.add(postId);
  }
}
