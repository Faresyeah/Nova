class MediaItem {
  const MediaItem({
    required this.id,
    required this.title,
    required this.type,
    this.realId = '',
    this.poster = '',
    this.year = '',
    this.rating = 0,
    this.quality = '',
    this.story = '',
    this.duration = '',
    this.genres = const [],
    this.actors = const [],
    this.directors = const [],
    this.seriesSlug = '',
    this.episodeNumber = '',
    this.demo = false,
    this.raw = const {},
  });

  final String id;
  final String title;
  final String type;
  final String realId;
  final String poster;
  final String year;
  final double rating;
  final String quality;
  final String story;
  final String duration;
  final List<String> genres;
  final List<String> actors;
  final List<String> directors;
  final String seriesSlug;
  final String episodeNumber;
  final bool demo;
  final Map<String, dynamic> raw;

  bool get isSeries => type == 'series';

  factory MediaItem.fromJson(Map<String, dynamic> json) {
    String text(Object? value) => value == null ? '' : value.toString();
    List<String> list(Object? value) => value is List
        ? value.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : const <String>[];
    final title = text(json['title'] ?? json['name'] ?? 'بدون عنوان');
    final id = text(json['id'] ?? json['realid'] ?? json['url'] ?? '');
    final seriesSlug = text(json['seriesSlug'] ?? json['series_slug']);
    final typeValue = text(json['type']);
    final isSeries = typeValue == 'series' ||
        json['is_series'] == true ||
        seriesSlug.isNotEmpty ||
        json['series_id'] != null;
    final ratingValue = json['rating'];
    final rating = ratingValue is num
        ? ratingValue.toDouble()
        : double.tryParse(text(ratingValue)) ?? 0;
    return MediaItem(
      id: id,
      title: title,
      type: isSeries ? 'series' : 'movie',
      realId: text(json['realid'] ?? json['realId'] ?? json['id'] ?? id),
      poster: text(json['poster'] ??
          json['thumbnail'] ??
          json['cover'] ??
          json['image']),
      year: text(json['year']),
      rating: rating,
      quality: text(json['quality']),
      story: text(json['story'] ?? json['content'] ?? json['description']),
      duration: text(json['duration']),
      genres: list(json['genres'] ?? json['categories']),
      actors: list(json['actors'] ?? json['cast']),
      directors: list(json['director'] ?? json['directors']),
      seriesSlug: seriesSlug,
      episodeNumber: text(json['episodeNumber'] ?? json['episode_num']),
      demo: json['demo'] == true,
      raw: Map<String, dynamic>.from(json),
    );
  }

  Map<String, dynamic> toJson() => {
        ...raw,
        'id': id,
        'realid': realId,
        'title': title,
        'type': type,
        'poster': poster,
        'year': year,
        'rating': rating,
        'quality': quality,
        'story': story,
        'duration': duration,
        'genres': genres,
        'actors': actors,
        'director': directors,
        'seriesSlug': seriesSlug,
        'episodeNumber': episodeNumber,
        'demo': demo,
      };
}

class WatchProgress {
  const WatchProgress({
    required this.item,
    required this.seconds,
    required this.durationSeconds,
    required this.updatedAt,
  });

  final MediaItem item;
  final int seconds;
  final int durationSeconds;
  final int updatedAt;

  double get fraction =>
      durationSeconds <= 0 ? 0 : (seconds / durationSeconds).clamp(0.0, 1.0);

  int get remainingMinutes => ((durationSeconds - seconds) / 60).ceil();

  Map<String, dynamic> toJson() => {
        'item': item.toJson(),
        'seconds': seconds,
        'durationSeconds': durationSeconds,
        'updatedAt': updatedAt,
      };

  factory WatchProgress.fromJson(Map<String, dynamic> json) => WatchProgress(
        item:
            MediaItem.fromJson(Map<String, dynamic>.from(json['item'] as Map)),
        seconds: (json['seconds'] as num?)?.toInt() ?? 0,
        durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
        updatedAt: (json['updatedAt'] as num?)?.toInt() ?? 0,
      );
}
