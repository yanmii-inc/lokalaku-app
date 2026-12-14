// Synthetic in-memory fixtures for local owner/staff demo mode (TASK-MOB-015).
// Never contains real credentials or production data.
import '../data/callback_repository.dart';
import '../data/chat_models.dart';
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
  DemoFixtureStore()
    : profile = const BusinessProfile(
        name: 'Toko Kopi Contoh (Demo)',
        category: 'Kopi & Camilan',
        description: 'Profil bisnis sintetis untuk demo lokal owner-app.',
        address: 'Jl. Contoh Raya No. 123, Kota Simulasi',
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
        holidayNote: 'Mode demo lokal — data tidak dikirim ke server.',
        services: [
          ServiceItem(name: 'Kopi Susu Contoh', price: 'Rp 18.000', sort: 0),
          ServiceItem(name: 'Roti Bakar Simulasi', price: 'Rp 15.000', sort: 1),
        ],
        contact: ContactOptions(
          webChat: true,
          voiceCall: true,
          requestCallback: true,
          whatsappNumber: '6280000000000',
          telNumber: '+62 800-0000-0000',
        ),
        autoreplyText: '[Demo] Terima kasih! Pesan Anda sudah kami terima.',
        expectedReplyMinutes: 5,
        whatsapp: '6280000000000',
        contactPhone: '+62 800-0000-0000',
        whatsappEnabled: true,
        telEnabled: true,
      ),
      members = [
        TeamMember(
          userId: kDemoOwnerUserId,
          displayName: 'Budi (Demo Owner)',
          role: 'owner',
          onDuty: true,
          joinedAt: DateTime.utc(2026, 10, 1, 8),
          activity: MemberActivity(
            repliesSent: 12,
            medianFirstReplySeconds: 45,
            lastActiveAt: DateTime.utc(2026, 12, 12, 9, 45),
          ),
          notificationHealth: MemberNotificationHealth.ok,
        ),
        TeamMember(
          userId: kDemoStaffUserId,
          displayName: 'Sari (Demo Staff)',
          role: 'staff',
          onDuty: false,
          joinedAt: DateTime.utc(2026, 10, 15, 9),
          activity: MemberActivity(
            repliesSent: 7,
            medianFirstReplySeconds: 60,
            lastActiveAt: DateTime.utc(2026, 12, 12, 8, 30),
          ),
          notificationHealth: MemberNotificationHealth.ok,
        ),
      ],
      pendingInvites = [
        PendingInvite(
          id: 'demo-inv-1',
          invitedName: 'Andi (Calon Staff)',
          createdAt: DateTime.utc(2026, 12, 10, 8),
          expiresAt: DateTime.utc(2026, 12, 17, 8),
        ),
      ],
      conversations = [
        Conversation(
          id: 'demo-conv-1',
          businessId: kDemoBusinessId,
          visitorId: 'demo-vis-1',
          status: 'open',
          visitorName: 'Pengunjung Contoh 1',
          visitorContact: '+62 800-5555-0001',
          unreadOwner: true,
          unanswered: true,
          lastMessageAt: DateTime.utc(2026, 12, 12, 10, 0),
          createdAt: DateTime.utc(2026, 12, 12, 9, 55),
        ),
        Conversation(
          id: 'demo-conv-2',
          businessId: kDemoBusinessId,
          visitorId: 'demo-vis-2',
          status: 'open',
          visitorName: 'Pengunjung Contoh 2',
          unreadOwner: false,
          unanswered: false,
          handledByUserId: kDemoOwnerUserId,
          lastMessageAt: DateTime.utc(2026, 12, 12, 9, 30),
          createdAt: DateTime.utc(2026, 12, 12, 9, 20),
        ),
      ],
      messagesByConversation = {
        'demo-conv-1': [
          ChatMessage(
            id: 'demo-m-1',
            conversationId: 'demo-conv-1',
            sender: 'visitor',
            body: 'Halo, apakah Kopi Susu Contoh tersedia hari ini?',
            createdAt: DateTime.utc(2026, 12, 12, 10, 0),
          ),
        ],
        'demo-conv-2': [
          ChatMessage(
            id: 'demo-m-2',
            conversationId: 'demo-conv-2',
            sender: 'visitor',
            body: 'Buka sampai jam berapa ya?',
            createdAt: DateTime.utc(2026, 12, 12, 9, 20),
          ),
          ChatMessage(
            id: 'demo-m-3',
            conversationId: 'demo-conv-2',
            sender: 'team',
            body: 'Halo! Kami buka sampai jam 21.00.',
            senderUserId: kDemoOwnerUserId,
            senderNameSnapshot: 'Budi (Demo Owner)',
            createdAt: DateTime.utc(2026, 12, 12, 9, 30),
          ),
        ],
      },
      quickReplies = const [
        QuickReply(
          id: 'demo-qr-1',
          label: 'Jam Buka',
          body: 'Kami buka Senin–Jumat 08.00–21.00 dan Sabtu 09.00–21.00.',
          sort: 0,
        ),
        QuickReply(
          id: 'demo-qr-2',
          label: 'Lokasi',
          body: 'Alamat kami di Jl. Contoh Raya No. 123, Kota Simulasi.',
          sort: 1,
        ),
      ],
      callbacks = [
        Callback(
          id: 'demo-cb-1',
          businessId: kDemoBusinessId,
          visitorId: 'demo-vis-3',
          name: 'Rina (Demo)',
          phone: '+62 800-1111-2222',
          note: 'Minta info paket kopi kantor',
          status: 'new',
          createdAt: DateTime.utc(2026, 12, 12, 10, 5),
        ),
        Callback(
          id: 'demo-cb-2',
          businessId: kDemoBusinessId,
          visitorId: 'demo-vis-4',
          name: 'Dedi (Demo)',
          phone: '+62 800-3333-4444',
          note: 'Sudah dihubungi',
          status: 'handled',
          createdAt: DateTime.utc(2026, 12, 12, 8, 45),
          handledAt: DateTime.utc(2026, 12, 12, 9, 0),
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
        headline: 'Toko Kopi Contoh (Demo)',
        about: 'Kedai kopi fiktif untuk demonstrasi lokal Lokalaku.',
        services: [
          SiteServiceItem(name: 'Kopi Susu Contoh', description: 'Rp 18.000'),
          SiteServiceItem(name: 'Roti Bakar Simulasi', description: 'Rp 15.000'),
        ],
        seoTitle: 'Toko Kopi Contoh (Demo)',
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
      photos = [];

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
}
