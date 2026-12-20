// Account repository contracts: profile updates in demo mode, sole-owner
// deletion protection and the backend-unavailable fallback.
import 'package:flutter_test/flutter_test.dart';

import 'package:lokalaku/data/account_repository.dart';
import 'package:lokalaku/demo/demo_fixtures.dart';
import 'package:lokalaku/demo/demo_repositories.dart';

void main() {
  test('AccountProfile copyWith updates only provided fields', () {
    const base = AccountProfile(displayName: 'Sam', email: 'sam@example.com', phone: '+1 555');
    final next = base.copyWith(displayName: 'Morgan', phone: '');
    expect(next.displayName, 'Morgan');
    expect(next.email, 'sam@example.com');
    expect(next.phone, '');
  });

  test('UnavailableAccountRepository returns empty profile and blocks delete', () async {
    const repo = UnavailableAccountRepository();
    expect((await repo.load()).displayName, '');
    await repo.save(displayName: 'Sam', phone: '1');
    await expectLater(repo.deleteAccount(), throwsA(isA<StateError>()));
  });

  test('DemoAccountRepository loads, saves and reflects profile in roster', () async {
    final store = DemoFixtureStore();
    final repo = DemoAccountRepository(store, userId: kDemoOwnerUserId, role: 'owner');

    final loaded = await repo.load();
    expect(loaded.displayName, contains('Budi'));
    expect(loaded.email, isNotEmpty);
    expect(loaded.phone, isNotEmpty);

    await repo.save(displayName: 'Budi Santoso', phone: '+62 811-0000');
    final updated = await repo.load();
    expect(updated.displayName, 'Budi Santoso');
    expect(updated.phone, '+62 811-0000');
    expect(
      store.members.firstWhere((m) => m.userId == kDemoOwnerUserId).displayName,
      'Budi Santoso',
    );
  });

  test('DemoAccountRepository refuses sole-owner delete and removes staff', () async {
    final store = DemoFixtureStore();
    final ownerRepo = DemoAccountRepository(store, userId: kDemoOwnerUserId, role: 'owner');
    await expectLater(
      ownerRepo.deleteAccount(),
      throwsA(isA<LastOwnerMustDeleteBusinessException>()),
    );
    expect(store.members.any((m) => m.userId == kDemoOwnerUserId), isTrue);

    final staffRepo = DemoAccountRepository(store, userId: kDemoStaffUserId, role: 'staff');
    await staffRepo.deleteAccount();
    expect(store.members.any((m) => m.userId == kDemoStaffUserId), isFalse);
  });
}
