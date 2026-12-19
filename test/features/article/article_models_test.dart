import 'package:flutter_test/flutter_test.dart';
import 'package:freedium/core/models/article_meta.dart';

void main() {
  group('ArticleMeta', () {
    test('fromJson parses all fields', () {
      final meta = ArticleMeta.fromJson(const {
        'title': 'The Future of Flutter',
        'author': 'John Doe',
        'publication': 'Medium',
        'publishedAt': '2026-09-18T10:00:00.000Z',
        'wordCount': 1600,
        'imageUrl': 'https://miro.medium.com/v2/cover.jpg',
      });
      expect(meta.title, 'The Future of Flutter');
      expect(meta.author, 'John Doe');
      expect(meta.publication, 'Medium');
      expect(meta.publishedAt, isNotNull);
      expect(meta.wordCount, 1600);
      expect(meta.readingTimeMinutes, 8);
      expect(meta.imageUrl, 'https://miro.medium.com/v2/cover.jpg');
    });

    test('cleanImageUrl accepts only http(s) URLs with a host', () {
      expect(
        ArticleMeta.cleanImageUrl('  https://miro.medium.com/a.jpg  '),
        'https://miro.medium.com/a.jpg',
      );
      expect(ArticleMeta.cleanImageUrl(''), isNull);
      expect(ArticleMeta.cleanImageUrl('data:image/png;base64,abc'), isNull);
      expect(ArticleMeta.cleanImageUrl('javascript:alert(1)'), isNull);
      expect(ArticleMeta.cleanImageUrl('/relative/path.jpg'), isNull);
    });

    test('drops the mirror suffix from an extracted title', () {
      const suffixes = [
        'Story - Freedium',
        'Story | Freedium',
        'Story — Freedium',
        'Story – Freedium Web',
      ];
      for (final raw in suffixes) {
        expect(ArticleMeta.cleanTitle(raw), 'Story');
        expect(ArticleMeta.fromJson({'title': raw}).title, 'Story');
      }
    });

    test('keeps a title that only looks like a suffix', () {
      expect(ArticleMeta.cleanTitle('Freedium'), 'Freedium');
      expect(
        ArticleMeta.cleanTitle('Why I left Freedium for good'),
        'Why I left Freedium for good',
      );
      expect(ArticleMeta.cleanTitle('  Spaced  '), 'Spaced');
    });

    test('fromJson tolerates null or partial maps', () {
      final meta = ArticleMeta.fromJson(null);
      expect(meta.title, '');
      expect(meta.author, isNull);
      final partial = ArticleMeta.fromJson(const {'title': 'Only title'});
      expect(partial.wordCount, 0);
      expect(partial.readingTimeMinutes, 0);
    });

    test('toJson/fromJson round-trip', () {
      const meta = ArticleMeta(
        title: 'T',
        author: 'A',
        publication: 'P',
        wordCount: 100,
        imageUrl: 'https://miro.medium.com/v2/hero.png',
      );
      final restored = ArticleMeta.fromJson(meta.toJson());
      expect(restored.title, 'T');
      expect(restored.author, 'A');
      expect(restored.wordCount, 100);
      expect(restored.imageUrl, 'https://miro.medium.com/v2/hero.png');
    });
  });
}
