// TASK-MOB-006: publish controller unit tests (DoD). The repository fake
// simulates the worker flipping build_status between polls.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/config.dart';
import 'package:lokalaku/data/publish_repository.dart';
import 'package:lokalaku/features/publish/publish_controller.dart';

class FakePublishRepository implements PublishRepository {
  FakePublishRepository({this.initial, this.publishError});

  SiteState? initial;
  Object? publishError;

  int loadCalls = 0;
  int publishCalls = 0;
  int unpublishCalls = 0;

  @override
  Future<SiteState?> load(String businessId) async {
    loadCalls++;
    return initial;
  }

  @override
  Future<void> publish(String businessId) async {
    publishCalls++;
    if (publishError != null) throw publishError!;
    initial = const SiteState(version: 2, buildStatus: 'queued');
  }

  @override
  Future<void> unpublish(String businessId) async {
    unpublishCalls++;
    initial = SiteState(
      version: initial?.version ?? 1,
      buildStatus: initial?.buildStatus ?? 'done',
    );
  }
}

SiteState doneSite({bool published = true}) => SiteState(
      version: 1,
      buildStatus: 'done',
      publishedAt: published ? DateTime.utc(2026, 9, 29) : null,
      url: 'https://sites.example.test/toko',
    );

void main() {
  late ProviderContainer container;
  late FakePublishRepository repo;

  setUp(() {
    repo = FakePublishRepository();
    container = ProviderContainer(overrides: [
      publishRepositoryProvider.overrideWithValue(repo),
    ]);
    addTearDown(container.dispose);
  });

  test('load shows the site row; missing site surfaces empty state', () async {
    final c = container.read(publishProvider.notifier);
    await c.load('biz');
    expect(container.read(publishProvider).site, isNull);

    repo.initial = doneSite();
    await c.load('biz');
    final s = container.read(publishProvider);
    expect(s.isPublished, true);
    expect(s.isBuilding, false);
  });

  test('publish flips the state to queued; unpublish returns to draft',
      () async {
    final c = container.read(publishProvider.notifier);
    await c.publish('biz');
    expect(repo.publishCalls, 1);
    expect(container.read(publishProvider).isBuilding, true);

    await c.unpublish('biz');
    expect(repo.unpublishCalls, 1);
    final s = container.read(publishProvider);
    expect(s.isPublished, false);
    expect(s.isFailed, false);
  });

  test('liveUrl prefers the worker-stamped url, falls back to site_base',
      () async {
    const endpoints = AppEndpoints(siteBase: 'https://lokalaku.id/sites');
    repo.initial = doneSite();
    final c = container.read(publishProvider.notifier);
    await c.load('biz');

    final s = container.read(publishProvider);
    expect(s.liveUrl('toko', endpoints), 'https://sites.example.test/toko');

    repo.initial = const SiteState(version: 1, buildStatus: 'done');
    await c.load('biz');
    expect(container.read(publishProvider).liveUrl('toko', endpoints),
        'https://lokalaku.id/sites/toko');
    expect(container.read(publishProvider).liveUrl(null, endpoints), isNull);
  });

  test('publish failure surfaces an error code and keeps the old site',
      () async {
    repo.initial = doneSite();
    repo.publishError = StateError('insufficient_privilege');
    final c = container.read(publishProvider.notifier);
    await c.load('biz');
    await c.publish('biz');
    final s = container.read(publishProvider);
    expect(s.errorCode, 'rpc_failed');
    expect(s.site, isNotNull); // old state retained
  });

  test('polling stops once the build reaches a terminal status', () async {
    // Keep the autoDispose provider alive across the timer waits.
    container.listen(publishProvider, (_, __) {});
    repo.initial = const SiteState(version: 1, buildStatus: 'queued');
    final c = container.read(publishProvider.notifier);
    await c.load('biz');
    c.startPolling('biz');
    await Future<void>.delayed(const Duration(milliseconds: 3300));
    expect(container.read(publishProvider).isBuilding, true);

    // Worker finishes: next poll flips the row to done.
    repo.initial = doneSite();
    await Future<void>.delayed(const Duration(milliseconds: 3300));
    final s = container.read(publishProvider);
    expect(s.isBuilding, false);
    expect(s.site?.buildStatus, 'done');
  });
}
