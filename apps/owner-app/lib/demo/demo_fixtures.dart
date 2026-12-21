// Synthetic in-memory fixtures for local owner/staff demo mode (TASK-MOB-015).
// Never contains real credentials or production data.
import '../data/call_log_models.dart';
import '../data/callback_repository.dart';
import '../data/chat_models.dart';
import '../data/feed_models.dart';
import '../data/insights_repository.dart';
import '../data/photo_models.dart';
import '../data/profile_models.dart';
import '../data/publish_repository.dart';
import '../data/settings_repository.dart';
import '../data/site_content_models.dart';
import '../data/team_models.dart';

const String kDemoBusinessId = 'demo-biz-1';
const String kDemoOwnerUserId = 'demo-owner-1';
const String kDemoStaffUserId = 'demo-staff-1';

class DemoFixtureStore {
  DemoFixtureStore() : this._internal(DateTime.now().toUtc());

  DemoFixtureStore.at(DateTime now) : this._internal(now);

  DemoFixtureStore._internal(DateTime now)
    : profile = const BusinessProfile(
        name: 'Cedar St. Optical',
        category: 'Optical Studio',
        description: 'Neighborhood optical studio for frame fittings, repairs, and eye exams.',
        address: '412 Cedar St, Downtown',
        lat: -6.2,
        lng: 106.816666,
        timezone: 'Asia/Jakarta',
        hours: [
          OpeningHour(day: 1, open: '08:00', close: '21:00'),
          OpeningHour(day: 2, open: '08:00', close: '21:00'),
          OpeningHour(day: 3, open: '08:00', close: '21:00'),
          OpeningHour(day: 4, open: '08:00', close: '21:00'),
          OpeningHour(day: 5, open: '08:00', close: '21:00'),
          OpeningHour(day: 6, open: '09:00', close: '21:00'),
        ],
        holidayNote: 'Open daily for walk-in frame adjustments.',
        services: [
          ServiceItem(name: 'Frame Hinge Repair', price: 'Rp 75.000', sort: 0),
          ServiceItem(name: 'Progressive Lens Fitting', price: 'Rp 450.000', sort: 1),
        ],
        contact: ContactOptions(
          webChat: true,
          voiceCall: true,
          requestCallback: true,
          whatsappNumber: '6280000000000',
          telNumber: '+62 800-0000-0000',
        ),
        autoreplyText: 'Thanks for reaching out! A counter specialist will reply shortly.',
        expectedReplyMinutes: 5,
        whatsapp: '6280000000000',
        contactPhone: '+62 800-0000-0000',
        whatsappEnabled: true,
        telEnabled: true,
        email: 'hello@cedaroptical.com',
        instagram: 'instagram.com/cedaroptical',
        xThreads: '@cedaroptical',
        websiteUrl: 'https://cedaroptical.com',
      ),
      members = [
        TeamMember(
          userId: kDemoOwnerUserId,
          displayName: 'Budi (Demo Owner)',
          role: 'owner',
          onDuty: true,
          joinedAt: now.subtract(const Duration(days: 60)),
          activity: MemberActivity(
            repliesSent: 12,
            medianFirstReplySeconds: 45,
            lastActiveAt: now.subtract(const Duration(minutes: 2)),
          ),
          notificationHealth: MemberNotificationHealth.ok,
        ),
        TeamMember(
          userId: kDemoStaffUserId,
          displayName: 'Sari (Demo Staff)',
          role: 'staff',
          onDuty: false,
          joinedAt: now.subtract(const Duration(days: 45)),
          activity: MemberActivity(
            repliesSent: 7,
            medianFirstReplySeconds: 60,
            lastActiveAt: now.subtract(const Duration(minutes: 28)),
          ),
          notificationHealth: MemberNotificationHealth.ok,
        ),
      ],
      pendingInvites = [
        PendingInvite(
          id: 'demo-inv-1',
          invitedName: 'Andi (Calon Staff)',
          createdAt: now.subtract(const Duration(days: 2)),
          expiresAt: now.add(const Duration(days: 5)),
        ),
      ],
      conversations = [
        Conversation(
          id: 'demo-conv-1',
          businessId: kDemoBusinessId,
          visitorId: 'demo-vis-1',
          status: 'open',
          visitorName: 'Daniel Park',
          visitorContact: '+62 800-5555-0001',
          unreadOwner: true,
          unanswered: true,
          lastMessageAt: now.subtract(const Duration(minutes: 2)),
          createdAt: now.subtract(const Duration(minutes: 4)),
        ),
        Conversation(
          id: 'demo-conv-2',
          businessId: kDemoBusinessId,
          visitorId: 'demo-vis-2',
          status: 'open',
          visitorName: 'Jordan Kim',
          unreadOwner: false,
          unanswered: false,
          handledByUserId: kDemoOwnerUserId,
          lastMessageAt: now.subtract(const Duration(minutes: 1)),
          createdAt: now.subtract(const Duration(minutes: 12)),
        ),
        Conversation(
          id: 'demo-conv-3',
          businessId: kDemoBusinessId,
          visitorId: 'demo-vis-3',
          status: 'open',
          visitorName: 'Marcus Vance',
          visitorContact: '+62 800-5555-0003',
          unreadOwner: true,
          unanswered: true,
          lastMessageAt: now.subtract(const Duration(minutes: 4)),
          createdAt: now.subtract(const Duration(minutes: 6)),
        ),
        Conversation(
          id: 'demo-conv-4',
          businessId: kDemoBusinessId,
          visitorId: 'demo-vis-4',
          status: 'open',
          visitorName: 'Elena Rostova',
          unreadOwner: true,
          unanswered: true,
          lastMessageAt: now.subtract(const Duration(minutes: 5)),
          createdAt: now.subtract(const Duration(minutes: 7)),
        ),
        Conversation(
          id: 'demo-conv-5',
          businessId: kDemoBusinessId,
          visitorId: 'demo-vis-5',
          status: 'open',
          visitorName: 'Devon Brooks',
          unreadOwner: true,
          unanswered: true,
          lastMessageAt: now.subtract(const Duration(minutes: 8)),
          createdAt: now.subtract(const Duration(minutes: 10)),
        ),
      ],
      messagesByConversation = {
        'demo-conv-1': [
          ChatMessage(
            id: 'demo-m-1',
            conversationId: 'demo-conv-1',
            sender: 'visitor',
            body: 'Progressive lens pickup status',
            createdAt: now.subtract(const Duration(minutes: 2)),
          ),
        ],
        'demo-conv-2': [
          ChatMessage(
            id: 'demo-m-2',
            conversationId: 'demo-conv-2',
            sender: 'visitor',
            body:
                'Hi! My left hinge came loose this morning. Can you tighten or replace the screw today?',
            createdAt: now.subtract(const Duration(minutes: 5)),
          ),
          ChatMessage(
            id: 'demo-m-3',
            conversationId: 'demo-conv-2',
            sender: 'team',
            body: 'Yes, takes 5 minutes at the counter!',
            senderUserId: kDemoOwnerUserId,
            senderNameSnapshot: 'Budi (Demo Owner)',
            createdAt: now.subtract(const Duration(minutes: 3)),
          ),
        ],
        'demo-conv-3': [
          ChatMessage(
            id: 'demo-m-4',
            conversationId: 'demo-conv-3',
            sender: 'visitor',
            body: 'Needs silicone nose pad swap',
            createdAt: now.subtract(const Duration(minutes: 4)),
          ),
        ],
        'demo-conv-4': [
          ChatMessage(
            id: 'demo-m-5',
            conversationId: 'demo-conv-4',
            sender: 'visitor',
            body: 'Sent photo of broken temple arm',
            createdAt: now.subtract(const Duration(minutes: 5)),
          ),
        ],
        'demo-conv-5': [
          ChatMessage(
            id: 'demo-m-6',
            conversationId: 'demo-conv-5',
            sender: 'visitor',
            body: 'Asking about anti-reflective coating',
            createdAt: now.subtract(const Duration(minutes: 8)),
          ),
        ],
      },
      quickReplies = const [
        QuickReply(
          id: 'demo-qr-1',
          label: 'Opening Hours',
          body: 'We are open Mon–Fri 08:00–21:00 and Sat 09:00–21:00.',
          sort: 0,
        ),
        QuickReply(
          id: 'demo-qr-2',
          label: 'Location',
          body: 'Find us at 412 Cedar St, Downtown.',
          sort: 1,
        ),
      ],
      callbacks = [
        Callback(
          id: 'demo-cb-1',
          businessId: kDemoBusinessId,
          visitorId: 'demo-vis-1',
          name: 'Daniel Park',
          phone: '+62 800-1111-2222',
          note: 'Progressive lens pickup',
          status: 'new',
          createdAt: now.subtract(const Duration(minutes: 2)),
        ),
        Callback(
          id: 'demo-cb-2',
          businessId: kDemoBusinessId,
          visitorId: 'demo-vis-6',
          name: 'Clara Chen',
          phone: '+62 800-3333-4444',
          note: 'Annual eye exam confirmed',
          status: 'handled',
          createdAt: now.subtract(const Duration(minutes: 45)),
          handledAt: now.subtract(const Duration(minutes: 30)),
          handledByUserId: kDemoOwnerUserId,
        ),
      ],
      contactSettings = const ContactSettings(
        whatsapp: '6280000000000',
        contactPhone: '+62 800-0000-0000',
        whatsappEnabled: true,
        telEnabled: true,
        whatsappPrefill: 'Halo, saya dari halaman demo.',
      ),
      siteContent = const SiteContent(
        headline: 'Kedai Kopi Contoh (Demo)',
        about: 'Kedai kopi fiktif untuk demonstrasi lokal Lokalaku.',
        services: [
          SiteServiceItem(name: 'Kopi Susu Contoh', description: 'Rp 18.000'),
          SiteServiceItem(name: 'Roti Bakar Simulasi', description: 'Rp 15.000'),
        ],
        seoTitle: 'Kedai Kopi Contoh (Demo)',
        metaDescription: 'Situs demo lokal Lokalaku.',
        quickAnswers: ['Buka setiap hari kerja 08.00–21.00.'],
      ),
      siteState = SiteState(
        version: 1,
        buildStatus: 'done',
        publishedAt: DateTime.utc(2026, 12, 1, 8),
        url: 'https://demo.lokalaku.example',
      ),
      insights = const WeeklyInsights(
        pageViews: 142,
        chatsOpened: 18,
        visitorMessages: 24,
        leadsCaptured: 5,
        unanswered: 1,
        avgFirstReplySeconds: 52,
      ),
      autoReply = const AutoReplySettings(
        autoreplyText: '[Demo] Terima kasih! Pesan Anda sudah kami terima.',
        expectedReplyMinutes: 5,
      ),
      blockedVisitors = const [],
      photos = [],
      callLog = _buildDemoCallLog(now.toLocal()),
      feedPosts = _buildDemoFeed(now.toLocal());

  BusinessProfile profile;
  List<TeamMember> members;
  List<PendingInvite> pendingInvites;
  List<Conversation> conversations;
  Map<String, List<ChatMessage>> messagesByConversation;
  List<QuickReply> quickReplies;
  List<Callback> callbacks;
  ContactSettings contactSettings;
  SiteContent siteContent;
  SiteState siteState;
  WeeklyInsights insights;
  AutoReplySettings autoReply;
  List<BlockedVisitor> blockedVisitors;
  List<Photo> photos;
  List<CallLogEntry> callLog;
  List<FeedPost> feedPosts;
}

/// Deterministic Feed fixtures matching Figma node 13-1049 (Cedar St.
/// Optical timeline: two text updates, one photo, one video clip, plus a
/// flat verified customer post).
List<FeedPost> _buildDemoFeed(DateTime now) {
  return [
    FeedPost(
      id: 'demo-post-1',
      authorName: 'Cedar St. Optical',
      authorHandle: 'cedaroptical',
      verified: true,
      createdAt: now.subtract(const Duration(minutes: 12)),
      body:
          'Walk-in hinge & nose-pad adjustments are open until 6:00 PM today '
          '— no appointment needed, just drop by the counter.',
      commentCount: 4,
      repostCount: 2,
      likeCount: 18,
    ),
    FeedPost(
      id: 'demo-post-2',
      authorName: 'Cedar St. Optical',
      authorHandle: 'cedaroptical',
      verified: true,
      createdAt: now.subtract(const Duration(hours: 1)),
      body:
          'Fresh batch of tortoiseshell & titanium frames just landed on the '
          'front tray. Stop by to try them on in person.',
      mediaKind: FeedMediaKind.photo,
      mediaAsset: 'assets/feed/feed_photo.png',
      commentCount: 7,
      repostCount: 5,
      likeCount: 34,
    ),
    FeedPost(
      id: 'demo-post-3',
      authorName: 'Cedar St. Optical',
      authorHandle: 'cedaroptical',
      verified: true,
      createdAt: now.subtract(const Duration(hours: 3)),
      body:
          'A quick look at how we gently adjust temple arms so they sit '
          'comfortably behind your ear.',
      mediaKind: FeedMediaKind.video,
      mediaAsset: 'assets/feed/feed_video.png',
      videoDuration: const Duration(seconds: 14),
      commentCount: 3,
      repostCount: 4,
      likeCount: 29,
    ),
    FeedPost(
      id: 'demo-post-4',
      authorName: 'Daniel Park',
      authorHandle: 'danielp',
      verified: true,
      flatAvatar: true,
      createdAt: now.subtract(const Duration(days: 1)),
      body:
          'Picked up my new progressives this morning — zero adjustment '
          'needed. Thanks Sam!',
      commentCount: 1,
      repostCount: 0,
      likeCount: 11,
    ),
  ];
}

/// Deterministic Calls-screen fixture anchored to [now] (wall-clock local).
List<CallLogEntry> _buildDemoCallLog(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));
  final monday = today.subtract(Duration(days: today.weekday - DateTime.monday));
  DateTime at(DateTime day, int hour, int minute) =>
      DateTime(day.year, day.month, day.day, hour, minute);

  return [
    CallLogEntry(
      id: 'demo-call-1',
      visitorId: 'demo-vis-1',
      name: 'Daniel Park',
      direction: CallDirection.incoming,
      missed: false,
      verified: true,
      startedAt: at(today, 10, 42),
      duration: const Duration(minutes: 4, seconds: 18),
      avatarTone: CallAvatarTone.flat,
      topic: 'Progressive lens pickup',
      distanceLabel: '0.4 mi',
      counterNoteTag: 'Counter',
      counterNote: 'Prescription on file · Ready for pickup at counter.',
    ),
    CallLogEntry(
      id: 'demo-call-2',
      visitorId: 'demo-vis-2',
      name: 'Jordan Kim',
      direction: CallDirection.incoming,
      missed: true,
      verified: false,
      startedAt: at(today, 10, 31),
      avatarTone: CallAvatarTone.orange,
      topic: 'Walk-in hinge repair',
      distanceLabel: '0.3 mi',
      counterNoteTag: 'Walk-in',
      counterNote:
          'Loose left temple hinge screw on tortoiseshell frames. '
          'Already walking over from 412 Cedar St (5 min walk).',
      history: [
        CallHistoryEvent(
          id: 'demo-call-2-h1',
          kind: CallHistoryKind.missedIncoming,
          at: at(today, 10, 31),
        ),
        CallHistoryEvent(
          id: 'demo-call-2-h2',
          kind: CallHistoryKind.chat,
          at: at(today, 10, 39),
          subtitle: 'Sent hinge photo &\nFrame_Warranty.pdf',
        ),
      ],
    ),
    CallLogEntry(
      id: 'demo-call-3',
      visitorId: 'demo-vis-3',
      name: 'Marcus Vance',
      direction: CallDirection.outgoing,
      missed: false,
      verified: true,
      startedAt: at(today, 9, 54),
      duration: const Duration(minutes: 2, seconds: 45),
      avatarTone: CallAvatarTone.flat,
      topic: 'Nose pad swap',
      distanceLabel: '0.6 mi',
    ),
    CallLogEntry(
      id: 'demo-call-4',
      visitorId: 'demo-vis-4',
      name: 'Elena Rostova',
      direction: CallDirection.incoming,
      missed: true,
      verified: false,
      startedAt: at(yesterday, 16, 18),
      avatarTone: CallAvatarTone.pink,
      topic: 'Broken temple arm',
      distanceLabel: '1.2 mi',
    ),
    CallLogEntry(
      id: 'demo-call-5',
      visitorId: 'demo-vis-6',
      name: 'Clara Chen',
      direction: CallDirection.incoming,
      missed: false,
      verified: true,
      startedAt: at(yesterday, 14, 5),
      duration: const Duration(minutes: 6, seconds: 12),
      avatarTone: CallAvatarTone.pine,
      topic: 'Annual eye exam',
      distanceLabel: '0.8 mi',
    ),
    CallLogEntry(
      id: 'demo-call-6',
      visitorId: 'demo-vis-5',
      name: 'Devon Brooks',
      direction: CallDirection.outgoing,
      missed: false,
      verified: false,
      startedAt: at(yesterday, 11, 20),
      duration: const Duration(minutes: 1, seconds: 36),
      avatarTone: CallAvatarTone.orange,
      topic: 'Anti-reflective coating',
      distanceLabel: '2.1 mi',
    ),
    CallLogEntry(
      id: 'demo-call-7',
      visitorId: 'demo-vis-1',
      name: 'Daniel Park',
      direction: CallDirection.outgoing,
      missed: false,
      verified: true,
      startedAt: at(monday, 15, 40),
      duration: const Duration(minutes: 3, seconds: 4),
      avatarTone: CallAvatarTone.flat,
      topic: 'Frame fitting',
      distanceLabel: '0.4 mi',
    ),
  ];
}
