import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/media_item.dart';

class LocalStore {
  LocalStore(this.prefs);
  final SharedPreferences prefs;
  static const _favoritesKey = 'nova.list.v1';
  static const _progressKey = 'nova.progress.v1';
  static const _recentKey = 'nova.recent.v1';
  final ValueNotifier<int> favoritesVersion = ValueNotifier<int>(0);
  final ValueNotifier<int> progressVersion = ValueNotifier<int>(0);

  List<MediaItem> favorites() => _decodeItems(_favoritesKey);

  bool isFavorite(String id) => favorites().any((item) => item.id == id);

  Future<bool> toggleFavorite(MediaItem item) async {
    final list = favorites();
    final index = list.indexWhere((entry) => entry.id == item.id);
    final added = index < 0;
    if (added) {
      list.insert(0, item);
    } else {
      list.removeAt(index);
    }
    await prefs.setStringList(
      _favoritesKey,
      list.map((entry) => jsonEncode(entry.toJson())).toList(),
    );
    favoritesVersion.value++;
    return added;
  }

  Future<void> clearFavorites() async {
    await prefs.remove(_favoritesKey);
    favoritesVersion.value++;
  }

  List<WatchProgress> progress() {
    final values = prefs.getStringList(_progressKey) ?? const <String>[];
    final out = <WatchProgress>[];
    for (final value in values) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map) {
          out.add(WatchProgress.fromJson(Map<String, dynamic>.from(decoded)));
        }
      } catch (_) {
        // Skip a damaged local entry without losing the rest of the history.
      }
    }
    out.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return out;
  }

  WatchProgress? progressFor(String itemId) {
    for (final entry in progress()) {
      if (entry.item.id == itemId) return entry;
    }
    return null;
  }

  Future<void> saveProgress(
    MediaItem item,
    Duration position,
    Duration duration,
  ) async {
    if (duration.inSeconds < 30 || position.inSeconds < 0) return;
    final current = progress();
    if (position.inSeconds >= duration.inSeconds - 15) {
      current.removeWhere((entry) => entry.item.id == item.id);
    } else {
      current.removeWhere((entry) => entry.item.id == item.id);
      current.insert(
        0,
        WatchProgress(
          item: item,
          seconds: position.inSeconds,
          durationSeconds: duration.inSeconds,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }
    await prefs.setStringList(
      _progressKey,
      current.take(20).map((entry) => jsonEncode(entry.toJson())).toList(),
    );
    progressVersion.value++;
  }

  Future<void> removeProgress(String id) async {
    final current = progress()..removeWhere((entry) => entry.item.id == id);
    await prefs.setStringList(
      _progressKey,
      current.map((entry) => jsonEncode(entry.toJson())).toList(),
    );
    progressVersion.value++;
  }

  Future<void> clearProgress() async {
    await prefs.remove(_progressKey);
    progressVersion.value++;
  }

  List<String> recentSearches() => prefs.getStringList(_recentKey) ?? const [];

  Future<void> addRecentSearch(String value) async {
    final query = value.trim();
    if (query.isEmpty) return;
    final entries = recentSearches().where((entry) => entry != query).toList();
    entries.insert(0, query);
    await prefs.setStringList(_recentKey, entries.take(12).toList());
  }

  Future<void> clearRecentSearches() => prefs.remove(_recentKey);

  List<MediaItem> _decodeItems(String key) {
    final values = prefs.getStringList(key) ?? const <String>[];
    final out = <MediaItem>[];
    for (final value in values) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map)
          out.add(MediaItem.fromJson(Map<String, dynamic>.from(decoded)));
      } catch (_) {
        // Ignore invalid entries while keeping the rest of the saved list.
      }
    }
    return out;
  }
}
