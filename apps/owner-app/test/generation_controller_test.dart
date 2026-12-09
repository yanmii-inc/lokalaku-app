// TASK-MOB-005: review-gate logic unit tests (DoD).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/data/site_content_models.dart';
import 'package:lokalaku/data/site_content_repository.dart';
import 'package:lokalaku/features/generation/generation_controller.dart';

class FakeRepo implements SiteContentRepository {
  FakeRepo({this.genError});

  final String? genError;
  int generateCalls = 0;
  bool forced = false;
  int? savedJobId;
  SiteContent? savedContent;

  static const content = SiteContent(
    headline: 'H',
    about: 'A',
    services: [SiteServiceItem(name: 'S', description: 'D')],
    seoTitle: 'T',
    metaDescription: 'M',
    quickAnswers: ['Q'],
  );

  @override
  Future<SiteContent> generate(String businessId, {bool force = false}) async {
    generateCalls++;
    forced = force;
    if (genError != null) throw SiteGenException(genError!, 429);
    return content;
  }

  @override
  Future<SiteContent?> load(String businessId) async => null;

  @override
  Future<int> saveAndEnqueueBuild(String businessId, SiteContent c) async {
    savedContent = c;
    savedJobId = 42;
    return 42;
  }
}

SiteContent edited(SiteContent c) => c.copyWith(headline: 'H edited');

void main() {
  late ProviderContainer container;
  late FakeRepo repo;

  setUp(() {
    repo = FakeRepo();
    container = ProviderContainer(overrides: [
      siteContentRepositoryProvider.overrideWithValue(repo),
    ]);
    addTearDown(container.dispose);
  });

  test('fresh generation clears review; gate locked until reviewed + saved', () async {
    final c = container.read(generationProvider.notifier);
    await c.generate('biz');
    expect(container.read(generationProvider).canPublish, false);

    c.setReviewed(true);
    expect(container.read(generationProvider).canPublish, false); // not saved

    final job = await c.confirmAndSave('biz');
    expect(job, 42);
    expect(container.read(generationProvider).canPublish, true);
    expect(repo.savedContent, isNotNull);
  });

  test('regenerating after a fresh generation skips the confirm dialog', () async {
    final c = container.read(generationProvider.notifier);
    await c.generate('biz');
    expect(c.needsConfirm('headline'), false);
    await c.regenerateSection('biz', 'headline', confirmed: false);
    expect(repo.forced, true); // per-section uses force
    expect(container.read(generationProvider).draft!.headline, 'H');
  });

  test('regenerate on owner-edited section refuses without confirmation (AC3)', () async {
    final c = container.read(generationProvider.notifier);
    await c.generate('biz');
    c.editField('headline', edited);
    expect(c.needsConfirm('headline'), true);

    await c.regenerateSection('biz', 'headline', confirmed: false);
    expect(container.read(generationProvider).draft!.headline, 'H edited');

    await c.regenerateSection('biz', 'headline', confirmed: true);
    expect(container.read(generationProvider).draft!.headline, 'H');
    expect(c.needsConfirm('headline'), false);
  });

  test('editing resets saved; only the touched section is dirty', () async {
    final c = container.read(generationProvider.notifier);
    await c.generate('biz');
    await c.confirmAndSave('biz');
    expect(container.read(generationProvider).canPublish, true);

    c.editField('about', (d) => d.copyWith(about: 'A2'));
    final s = container.read(generationProvider);
    expect(s.canPublish, false); // unsaved edit re-locks the gate
    expect(s.editedFields, {'about'});
  });

  test('cap error surfaces as localized-code state, draft untouched', () async {
    final failing = ProviderContainer(overrides: [
      siteContentRepositoryProvider
          .overrideWithValue(FakeRepo(genError: 'daily_cap_reached')),
    ]);
    addTearDown(failing.dispose);
    final c = failing.read(generationProvider.notifier);
    await c.generate('biz');
    expect(failing.read(generationProvider).errorCode, 'daily_cap_reached');
    expect(failing.read(generationProvider).draft, isNull);
  });

  test('per-section merge only replaces that section', () async {
    final c = container.read(generationProvider.notifier);
    await c.generate('biz');
    c.editField('about', (d) => d.copyWith(about: 'KEEP'));
    await c.regenerateSection('biz', 'quick_answers', confirmed: true);
    expect(container.read(generationProvider).draft!.about, 'KEEP');
  });
}
