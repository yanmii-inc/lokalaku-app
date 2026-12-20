// TASK-MOB-048 Customers directory tests: mobile grid, search/filter state,
// desktop split selection/detail, Open Chat navigation, empty/no-match state,
// error state, and the deterministic record builder.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/auth/auth_providers.dart';
import 'package:lokalaku/data/callback_repository.dart';
import 'package:lokalaku/data/chat_models.dart';
import 'package:lokalaku/data/chat_repository.dart';
import 'package:lokalaku/data/team_repository.dart';
import 'package:lokalaku/design_system/design_system.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/screens/customers_screen.dart';

import 'fakes.dart';

Conversation _conv({
  required String id,
  required String visitorId,
  String? name,
  String? contact,
  String status = 'open',
  required DateTime lastMessageAt,
  DateTime? createdAt,
}) => Conversation(
  id: id,
  businessId: 'biz-1',
  visitorId: visitorId,
  status: status,
  visitorName: name,
  visitorContact: contact,
  lastMessageAt: lastMessageAt,
  createdAt: createdAt ?? lastMessageAt,
);

Callback _cb({
  required String id,
  String? visitorId,
  required String name,
  String phone = '',
  String? note,
  String status = 'new',
  required DateTime createdAt,
}) => Callback(
  id: id,
  businessId: 'biz-1',
  visitorId: visitorId,
  name: name,
  phone: phone,
  note: note,
  status: status,
  createdAt: createdAt,
);

List<Conversation> _conversations(DateTime now) => [
  // v1: verified (has contact), open; latest message 4 minutes ago.
  _conv(
    id: 'conv-1',
    visitorId: 'v1',
    name: 'Siti Aminah',
    contact: '+62 811 1111',
    lastMessageAt: now.subtract(const Duration(minutes: 4)),
    createdAt: now.subtract(const Duration(days: 1)),
  ),
  // v2: unverified (no contact), open; merged with an unverified callback.
  _conv(
    id: 'conv-2',
    visitorId: 'v2',
    name: 'Budi Santoso',
    contact: null,
    lastMessageAt: now.subtract(const Duration(minutes: 9)),
    createdAt: now.subtract(const Duration(days: 2)),
  ),
  // v3: verified, resolved; older activity.
  _conv(
    id: 'conv-3',
    visitorId: 'v3',
    name: 'Citra Dewi',
    contact: '+62 813 3333',
    status: 'closed',
    lastMessageAt: now.subtract(const Duration(hours: 1)),
    createdAt: now.subtract(const Duration(days: 3)),
  ),
];

List<Callback> _callbacks(DateTime now) => [
  // Merges into v2 by visitor id and supplies the topic.
  _cb(
    id: 'cb-1',
    visitorId: 'v2',
    name: 'Budi Santoso',
    phone: '',
    note: 'Refill prescription',
    createdAt: now.subtract(const Duration(minutes: 2)),
  ),
  // Callback-only customer (verified via phone), its own record.
  _cb(
    id: 'cb-2',
    visitorId: 'v4',
    name: 'Dedi Kurnia',
    phone: '+62 800 4444',
    note: 'Hinge repair',
    createdAt: now.subtract(const Duration(minutes: 30)),
  ),
];

Future<void> _pumpDirectory(
  WidgetTester tester, {
  required FakeChatRepository chat,
  required FakeCallbackRepository callbacks,
  required Size size,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        chatRepositoryProvider.overrideWithValue(chat),
        callbackRepositoryProvider.overrideWithValue(callbacks),
        teamRepositoryProvider.overrideWithValue(FakeTeamRepository()),
        authUidProvider.overrideWithValue('user-1'),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: CustomersDirectory(businessId: 'biz-1')),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('record builder', () {
    test('merges conversations and callbacks by visitor id deterministically', () {
      final now = DateTime.utc(2026, 12, 17, 10);
      final records = buildCustomerRecords(
        conversations: _conversations(now),
        callbacks: _callbacks(now),
      );

      expect(records.map((r) => r.visitorId).toList(), ['v2', 'v1', 'v4', 'v3']);
      expect(records.map((r) => r.verified).toList(), [false, true, true, true]);

      final budi = records.firstWhere((r) => r.visitorId == 'v2');
      expect(budi.name, 'Budi Santoso');
      expect(budi.visits, 1);
      expect(budi.callbacks, hasLength(1));
      expect(budi.topic, 'Refill prescription');

      final siti = records.firstWhere((r) => r.visitorId == 'v1');
      expect(siti.topic, isEmpty);
      expect(siti.contact, '+62 811 1111');

      final dedi = records.firstWhere((r) => r.visitorId == 'v4');
      expect(dedi.visits, 0);
      expect(dedi.conversations, isEmpty);
      expect(dedi.callbacks, hasLength(1));
    });

    test('search matches name, contact and callback topic', () {
      final now = DateTime.utc(2026, 12, 17, 10);
      final records = buildCustomerRecords(
        conversations: _conversations(now),
        callbacks: _callbacks(now),
      );
      final budi = records.firstWhere((r) => r.visitorId == 'v2');
      final siti = records.firstWhere((r) => r.visitorId == 'v1');

      expect(customerMatchesQuery(budi, 'refill'), isTrue);
      expect(customerMatchesQuery(budi, 'budi'), isTrue);
      expect(customerMatchesQuery(siti, '811'), isTrue);
      expect(customerMatchesQuery(siti, 'hinge'), isFalse);
      expect(customerMatchesQuery(siti, ''), isTrue);
    });
  });

  testWidgets('mobile (< split) renders grid, counts, search and filter chips', (tester) async {
    final now = DateTime.now().toUtc();
    await _pumpDirectory(
      tester,
      chat: FakeChatRepository(existing: _conversations(now)),
      callbacks: FakeCallbackRepository(existing: _callbacks(now)),
      size: const Size(390, 844),
    );

    expect(find.byKey(const Key('customers-grid')), findsOneWidget);
    expect(find.byKey(const Key('customers-search')), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('All (4)'), findsOneWidget);
    expect(find.text('Verified (3)'), findsOneWidget);
    expect(find.text('Unverified (1)'), findsOneWidget);
    for (final id in ['v1', 'v2', 'v3', 'v4']) {
      expect(find.byKey(Key('customer-tile-$id')), findsOneWidget);
    }
    expect(find.text('Siti Aminah'), findsOneWidget);
    // Grid subtitle prefers topic/contact and falls back to visit count.
    expect(find.text('+62 811 1111'), findsOneWidget);
    expect(find.text('Refill prescription'), findsOneWidget);

    // Search by name narrows the grid.
    await tester.enterText(find.byKey(const Key('customers-search')), 'budi');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('customer-tile-v2')), findsOneWidget);
    expect(find.byKey(const Key('customer-tile-v1')), findsNothing);

    // Search by callback topic matches the merged customer.
    await tester.enterText(find.byKey(const Key('customers-search')), 'hinge');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('customer-tile-v4')), findsOneWidget);
    expect(find.byKey(const Key('customer-tile-v1')), findsNothing);

    // Clear search, then filter by verification.
    await tester.enterText(find.byKey(const Key('customers-search')), '');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('customers-filter-unverified')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('customer-tile-v2')), findsOneWidget);
    expect(find.byKey(const Key('customer-tile-v1')), findsNothing);
    expect(find.byKey(const Key('customer-tile-v4')), findsNothing);

    await tester.tap(find.byKey(const Key('customers-filter-verified')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('customer-tile-v1')), findsOneWidget);
    expect(find.byKey(const Key('customer-tile-v3')), findsOneWidget);
    expect(find.byKey(const Key('customer-tile-v4')), findsOneWidget);
    expect(find.byKey(const Key('customer-tile-v2')), findsNothing);
  });

  testWidgets('mobile shows a no-match empty state', (tester) async {
    final now = DateTime.now().toUtc();
    await _pumpDirectory(
      tester,
      chat: FakeChatRepository(existing: _conversations(now)),
      callbacks: FakeCallbackRepository(existing: _callbacks(now)),
      size: const Size(390, 844),
    );

    await tester.enterText(find.byKey(const Key('customers-search')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('customers-empty')), findsOneWidget);
    expect(find.text('No customers found'), findsOneWidget);
    expect(find.text('Try another name or filter.'), findsOneWidget);
  });

  testWidgets('desktop split shows list + detail, selects rows, opens chat', (tester) async {
    final now = DateTime.now().toUtc();
    await _pumpDirectory(
      tester,
      chat: FakeChatRepository(existing: _conversations(now)),
      callbacks: FakeCallbackRepository(existing: _callbacks(now)),
      size: const Size(1280, 900),
    );

    expect(find.byKey(const Key('customers-list')), findsOneWidget);
    expect(find.byKey(const Key('customer-detail')), findsOneWidget);
    expect(find.byKey(const Key('customer-detail-badge')), findsOneWidget);
    expect(find.text('Recent Interactions'), findsOneWidget);
    expect(find.text('Shared Media & Notes'), findsOneWidget);
    expect(find.text('Open Chat'), findsOneWidget);
    expect(find.text('Counter Note'), findsOneWidget);

    // Default selection: the most recent customer (Budi, merged callback).
    expect(find.text('Unverified Visitor'), findsOneWidget);
    expect(find.byKey(const Key('customer-detail')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('customer-recent-interactions')),
        matching: find.text('Refill prescription'),
      ),
      findsWidgets,
    );

    // Selecting another row updates the detail pane and badge.
    await tester.tap(find.byKey(const Key('customer-row-v1')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('customer-profile-card')),
        matching: find.text('Siti Aminah'),
      ),
      findsOneWidget,
    );
    expect(find.text('Verified Customer'), findsOneWidget);

    // Open Chat navigates into the active chat thread.
    await tester.tap(find.byKey(const Key('customer-open-chat')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('conversation-screen')), findsOneWidget);
  });

  testWidgets('desktop empty directory shows the empty list and detail prompt', (tester) async {
    await _pumpDirectory(
      tester,
      chat: FakeChatRepository(),
      callbacks: FakeCallbackRepository(),
      size: const Size(1280, 900),
    );

    expect(find.byKey(const Key('customers-empty')), findsOneWidget);
    expect(find.byKey(const Key('customer-detail-empty')), findsOneWidget);
    expect(find.text('No customers yet'), findsOneWidget);
    expect(find.text('Select a customer to see details.'), findsOneWidget);
  });

  testWidgets('load failure shows a retryable error state', (tester) async {
    await _pumpDirectory(
      tester,
      chat: FakeChatRepository(loadError: Exception('offline')),
      callbacks: FakeCallbackRepository(),
      size: const Size(390, 844),
    );

    expect(find.byKey(const Key('customers-error')), findsOneWidget);
    expect(find.byKey(const Key('customers-retry')), findsOneWidget);
    expect(find.text('Something went wrong'), findsOneWidget);
  });

  testWidgets('wide desktop constrains customer detail card to maxWidth 880', (tester) async {
    await _pumpDirectory(
      tester,
      chat: FakeChatRepository(existing: _conversations(DateTime.utc(2026, 12, 17, 10))),
      callbacks: FakeCallbackRepository(existing: _callbacks(DateTime.utc(2026, 12, 17, 10))),
      size: const Size(1600, 900),
    );

    final profileBox = tester.getSize(find.byKey(const Key('customer-profile-card')));
    expect(profileBox.width, lessThanOrEqualTo(880));
  });
}
