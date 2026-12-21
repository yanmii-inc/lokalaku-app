// Unit tests for the photo domain (TASK-MOB-004, PRD §6.3).
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/data/photo_models.dart';
import 'package:lokalaku/data/photo_repository.dart';

void main() {
  group('Photo.fromMap', () {
    test('parses variants preferring webp and builds the public URL', () {
      final p = Photo.fromMap({
        'id': 'photo-1',
        'storage_key': 'biz-1/photo-1/original',
        'alt_text': 'Depan toko',
        'sort': 3,
        'is_hero': false,
        'is_logo': true,
        'variants': {
          '480': {'jpg': 'biz-1/photo-1/480.jpg', 'webp': 'biz-1/photo-1/480.webp'},
          '800': {'jpg': 'biz-1/photo-1/800.jpg', 'webp': 'biz-1/photo-1/800.webp'},
          '1200': {'jpg': 'biz-1/photo-1/1200.jpg'},
        },
      });
      expect(p.id, 'photo-1');
      expect(p.sort, 3);
      expect(p.isHero, isFalse);
      expect(p.isLogo, isTrue);
      expect(p.isProcessed, isTrue);
      expect(p.displayPath, 'biz-1/photo-1/800.webp');
      expect(
        p.publicUrl('https://assets.test/'),
        'https://assets.test/assets/biz-1/photo-1/800.webp',
      );
    });

    test('falls back to jpg, then to the only width present', () {
      final jpgOnly = Photo.fromMap({
        'id': 'p',
        'storage_key': 'k',
        'variants': {
          '480': {'jpg': 'b/p/480.jpg'},
          '1200': {'jpg': 'b/p/1200.jpg'},
        },
      });
      expect(jpgOnly.displayPath, 'b/p/1200.jpg'); // 800 missing -> 1200
    });

    test('empty variants means not yet processed (AC5)', () {
      final p = Photo.fromMap({'id': 'p', 'storage_key': 'k', 'variants': <String, dynamic>{}});
      expect(p.isProcessed, isFalse);
      expect(p.publicUrl('https://assets.test'), isNull);
    });

    test('value equality covers all fields', () {
      const a = Photo(
        id: 'p',
        storageKey: 'k',
        sort: 1,
        isHero: false,
        variants: {'800': 'x.webp'},
      );
      expect(
        a,
        const Photo(id: 'p', storageKey: 'k', sort: 1, isHero: false, variants: {'800': 'x.webp'}),
      );
      expect(
        a,
        isNot(
          const Photo(
            id: 'p',
            storageKey: 'k',
            sort: 1,
            isHero: false,
            variants: {'800': 'other.webp'},
          ),
        ),
      );
      expect(
        a,
        isNot(
          const Photo(
            id: 'p',
            storageKey: 'k',
            sort: 1,
            isHero: false,
            isLogo: true,
            variants: {'800': 'x.webp'},
          ),
        ),
      );
    });
  });

  group('computeTargetDimensions (AC2: long edge 1600, no upscale)', () {
    test('landscape scales the long edge and keeps aspect', () {
      final (w, h) = computeTargetDimensions(3200, 2000);
      expect(w, 1600);
      expect(h, 1000);
    });

    test('portrait scales the long edge and keeps aspect', () {
      final (w, h) = computeTargetDimensions(2000, 3200);
      expect(w, 1000);
      expect(h, 1600);
    });

    test('smaller originals are never upscaled', () {
      expect(computeTargetDimensions(800, 600), (800, 600));
    });

    test('exact edge stays exact', () {
      expect(computeTargetDimensions(1600, 900), (1600, 900));
    });
  });
}
