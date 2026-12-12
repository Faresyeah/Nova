import 'package:flutter_test/flutter_test.dart';
import 'package:nova_cinema/models/media_item.dart';

void main() {
  group('MediaItem', () {
    test('parses normalized API fields used by the catalog and player', () {
      final item = MediaItem.fromJson({
        'id': 'entry-123',
        'realid': 'stream-456',
        'title': 'A Film',
        'type': 'movie',
        'poster': 'https://example.test/poster.jpg',
        'year': '2025',
        'rating': 8.2,
        'genres': ['Drama'],
      });
      expect(item.id, 'entry-123');
      expect(item.realId, 'stream-456');
      expect(item.rating, 8.2);
      expect(item.isSeries, isFalse);
      expect(item.genres, ['Drama']);
    });

    test('identifies a series from its slug even if type is omitted', () {
      final item = MediaItem.fromJson({
        'id': 'series-123',
        'title': 'A Series',
        'series_slug': 'a-series',
      });
      expect(item.isSeries, isTrue);
      expect(item.seriesSlug, 'a-series');
    });
  });
}
