// TASK-MOB-009: insights digest + settings v1 unit tests (DoD).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/data/chat_models.dart';
import 'package:lokalaku/data/insights_repository.dart';
import 'package:lokalaku/data/settings_repository.dart';

class FakeInsightsRepository implements InsightsRepository {
  FakeInsightsRepository({this.result, this.error});
  WeeklyInsights? result;
  Object? error;
  int calls = 0;

  @override
  Future<WeeklyInsights> load(String businessId) async {
    calls++;
    if (error != null) throw error!;
    return result!;
  }
}

class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository({AutoReplySettings? autoReply})
      : autoReplySettings = autoReply ?? const AutoReplySettings();

  AutoReplySettings autoReplySettings;
  final savedAutoReply = <AutoReplySettings>[];
  final existingReplies = <QuickReply>[
    const QuickReply(id: 'qr-1', label: 'Halo', body: 'Siap kak', sort: 0),
  ];
  final addedReplies = <QuickReply>[];
  final deletedReplyIds = <String>[];
  final unblockedVisitorIds = <String>[];
  int deleteBusinessCalls = 0;

  @override
  Future<AutoReplySettings> loadAutoReply(String businessId) async =>
      autoReplySettings;

  @override
  Future<void> saveAutoReply(
      String businessId, AutoReplySettings settings) async {
    savedAutoReply.add(settings);
    autoReplySettings = settings;
  }

  @override
  Future<List<QuickReply>> quickReplies(String businessId) async =>
      List.of(existingReplies);

  @override
  Future<void> addQuickReply(String businessId, QuickReply reply) async {
    addedReplies.add(reply);
    existingReplies.add(reply);
  }

  @override
  Future<void> deleteQuickReply(String replyId) async {
    deletedReplyIds.add(replyId);
    existingReplies.removeWhere((r) => r.id == replyId);
  }

  @override
  Future<List<BlockedVisitor>> blockedVisitors(String businessId) async => [
        const BlockedVisitor(id: 'v1', displayName: 'Budi', blocked: true),
      ];

  @override
  Future<void> setVisitorBlocked(String visitorId, bool blocked) async {
    if (!blocked) unblockedVisitorIds.add(visitorId);
  }

  @override
  Future<void> deleteBusiness(String businessId) async =>
      deleteBusinessCalls++;
}

WeeklyInsights insights({
  int pageViews = 0,
  int chatsOpened = 0,
  int visitorMessages = 0,
  int leadsCaptured = 0,
  int unanswered = 0,
  int avgFirstReplySeconds = 0,
}) =>
    WeeklyInsights(
      pageViews: pageViews,
      chatsOpened: chatsOpened,
      visitorMessages: visitorMessages,
      leadsCaptured: leadsCaptured,
      unanswered: unanswered,
      avgFirstReplySeconds: avgFirstReplySeconds,
    );

void main() {
  test('digest key prioritizes unanswered > messages > visitors > quiet',
      () {
    expect(digestKey(insights(unanswered: 2, visitorMessages: 5)),
        'digest_unanswered');
    expect(digestKey(insights(visitorMessages: 5, pageViews: 9)),
        'digest_messages');
    expect(digestKey(insights(pageViews: 9)), 'digest_visitors');
    expect(digestKey(insights()), 'digest_quiet');
  });

  test('WeeklyInsights parses the insights_week RPC shape', () {
    final w = WeeklyInsights.fromJson({
      'page_views': 7,
      'chats_opened': 3,
      'visitor_messages': 4,
      'leads_captured': 1,
      'unanswered': 2,
      'first_reply': {'conversations': 2, 'avg_seconds': 90, 'median_seconds': 90},
    });
    expect(w.pageViews, 7);
    expect(w.unanswered, 2);
    expect(w.avgFirstReplySeconds, 90);
    expect(w.isEmpty, false);
  });

  test('insights provider surfaces repository results', () async {
    final repo = FakeInsightsRepository(
      result: insights(pageViews: 4, unanswered: 1),
    );
    final container = ProviderContainer(overrides: [
      insightsRepositoryProvider.overrideWithValue(repo),
    ]);
    addTearDown(container.dispose);
    final w = await container.read(weeklyInsightsProvider('biz').future);
    expect(w.pageViews, 4);
    expect(w.unanswered, 1);
  });

  test('auto-reply settings round-trip through the repository', () async {
    final repo = FakeSettingsRepository(
      autoReply: const AutoReplySettings(
        autoreplyText: 'Halo!',
        expectedReplyMinutes: 30,
      ),
    );
    final loaded = await repo.loadAutoReply('biz');
    expect(loaded.autoreplyText, 'Halo!');
    expect(loaded.expectedReplyMinutes, 30);

    await repo.saveAutoReply(
        'biz', const AutoReplySettings(autoreplyText: 'Siap', expectedReplyMinutes: 15));
    expect(repo.savedAutoReply.single.expectedReplyMinutes, 15);
    expect((await repo.loadAutoReply('biz')).autoreplyText, 'Siap');
  });

  test('quick replies add + delete mutate the list', () async {
    final repo = FakeSettingsRepository();
    const reply = QuickReply(id: 'new', label: 'Terima kasih', body: 'Sama-sama', sort: 0);
    await repo.addQuickReply('biz', reply);
    expect(repo.addedReplies.single.label, 'Terima kasih');

    await repo.deleteQuickReply('qr-1');
    expect(repo.deletedReplyIds, ['qr-1']);
    expect(await repo.quickReplies('biz'), hasLength(1));
  });

  test('unblock visitor + business deletion reach the repository', () async {
    final repo = FakeSettingsRepository();
    final blocked = await repo.blockedVisitors('biz');
    expect(blocked.single.displayName, 'Budi');

    await repo.setVisitorBlocked('v1', false);
    expect(repo.unblockedVisitorIds, ['v1']);

    await repo.deleteBusiness('biz');
    expect(repo.deleteBusinessCalls, 1);
  });
}
