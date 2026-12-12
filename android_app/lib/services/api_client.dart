import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/media_item.dart';

const _compiledApiBase = String.fromEnvironment('NOVA_API_BASE_URL');

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ApiPage {
  const ApiPage({
    required this.items,
    required this.page,
    required this.total,
    required this.hasMore,
  });
  final List<MediaItem> items;
  final int page;
  final int total;
  final bool hasMore;
}

class ApiClient {
  ApiClient(this.prefs);
  final SharedPreferences prefs;
  static const apiBaseKey = 'nova.api_base_url.v1';
  final http.Client _client = http.Client();

  String get baseUrl => (prefs.getString(apiBaseKey) ?? '').trim().isNotEmpty
      ? prefs.getString(apiBaseKey)!.trim()
      : _compiledApiBase.trim();

  bool get isConfigured => baseUrl.isNotEmpty;

  Future<void> saveBaseUrl(String value) async {
    final clean = value.trim();
    if (clean.isEmpty) {
      await prefs.remove(apiBaseKey);
      return;
    }
    final uri = _normalise(clean);
    if (uri.scheme != 'https' && uri.scheme != 'http') {
      throw const ApiException('استخدم رابطاً يبدأ بـ https:// أو http://');
    }
    await prefs.setString(apiBaseKey, uri.toString());
  }

  Uri _normalise(String value) {
    final candidate = value.contains('://') ? value : 'https://$value';
    final parsed = Uri.tryParse(candidate);
    if (parsed == null || parsed.host.isEmpty) {
      throw const ApiException('عنوان الخادم غير صالح');
    }
    var path = parsed.path.replaceAll(RegExp(r'/+$'), '');
    if (path.isEmpty || path == '/') {
      path = '/api/index';
    } else if (path.endsWith('/api')) {
      path = '$path/index';
    } else if (!path.endsWith('/api/index')) {
      path = '$path/api/index';
    }
    return parsed.replace(path: path);
  }

  Uri _uri(Map<String, Object?> params) {
    final base = baseUrl;
    if (base.isEmpty) {
      throw const ApiException('أضف رابط خادم API من الإعدادات أولاً');
    }
    final root = _normalise(base);
    final query = <String, String>{
      ...root.queryParameters,
      for (final entry in params.entries)
        if (entry.value != null && entry.value.toString().isNotEmpty)
          entry.key: entry.value.toString(),
    };
    return root.replace(queryParameters: query);
  }

  Future<dynamic> getJson(
    Map<String, Object?> params, {
    Duration timeout = const Duration(seconds: 25),
  }) async {
    try {
      final response = await _client.get(_uri(params),
          headers: const {'Accept': 'application/json'}).timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException('HTTP ${response.statusCode} من خادم المحتوى');
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map && decoded['error'] != null) {
        throw ApiException(decoded['error'].toString());
      }
      return decoded;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException('انتهت مهلة الاتصال بالخادم');
    } catch (error) {
      throw ApiException('تعذر الاتصال بالخادم: $error');
    }
  }

  Future<Map<String, dynamic>> home() async {
    final data = await getJson(const {'route': 'home'});
    if (data is! Map) throw const ApiException('استجابة الرئيسية غير مفهومة');
    return Map<String, dynamic>.from(data);
  }

  Future<ApiPage> posts({
    String type = 'all',
    String category = '',
    int page = 1,
  }) async {
    final data = await getJson({
      'route': 'posts',
      'type': type,
      'category': category,
      'page': page,
    });
    return _page(data);
  }

  Future<ApiPage> search(String query, {String type = 'all'}) async {
    final data = await getJson({
      'route': 'search',
      'q': query,
      if (type != 'all') 'type': type,
    });
    return _page(data);
  }

  ApiPage _page(dynamic data) {
    final map =
        data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
    final raw = map['items'] is List ? map['items'] as List : const [];
    return ApiPage(
      items: raw
          .whereType<Map>()
          .map((item) => MediaItem.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      page: (map['page'] as num?)?.toInt() ?? 1,
      total: (map['total'] as num?)?.toInt() ?? 0,
      hasMore: map['hasMore'] == true,
    );
  }

  Future<Map<String, dynamic>> detail(String id) async {
    final data = await getJson({'route': 'detail', 'id': id});
    if (data is! Map) throw const ApiException('تفاصيل العمل غير متاحة');
    return Map<String, dynamic>.from(data);
  }

  Future<List<MediaItem>> episodes(String seasonSlug) async {
    final data =
        await getJson({'route': 'episodes', 'season_slug': seasonSlug});
    final map = data is Map ? data : const <String, dynamic>{};
    final list = map['episodes'] is List ? map['episodes'] as List : const [];
    return list
        .whereType<Map>()
        .map((item) => MediaItem.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<Map<String, dynamic>> stream(String realId) async {
    final data = await getJson(
      {'route': 'stream', 'realid': realId},
      timeout: const Duration(seconds: 35),
    );
    if (data is! Map || (data['url'] ?? '').toString().isEmpty) {
      throw const ApiException('لم يرجع الخادم رابط تشغيل صالحاً');
    }
    return Map<String, dynamic>.from(data);
  }

  Future<List<MediaItem>> mySeedSearch(String query,
      {String type = 'movie'}) async {
    final data = await getJson({
      'route': 'myseed-search',
      'q': query,
      'type': type,
    });
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((entry) => MediaItem.fromJson({
              ...Map<String, dynamic>.from(entry),
              'realid': entry['id'],
            }))
        .toList();
  }

  Future<Map<String, dynamic>> mySeedResolve(String url) async {
    final data = await getJson({'route': 'myseed-resolve', 'url': url});
    if (data is! Map) throw const ApiException('تعذر حلّ مصدر التشغيل');
    return Map<String, dynamic>.from(data);
  }

  String? imageUrl(String poster, {int width = 420}) {
    if (poster.isEmpty) return null;
    if (!isConfigured) return poster.startsWith('http') ? poster : null;
    try {
      return _uri({'route': 'image', 'u': poster, 'w': width}).toString();
    } catch (_) {
      return poster.startsWith('http') ? poster : null;
    }
  }

  String resolveMediaUrl(String value) {
    final parsed = Uri.tryParse(value);
    if (parsed != null && parsed.hasScheme) return value;
    final root = _normalise(baseUrl);
    return root.resolve(value).toString();
  }

  Future<bool> health() async {
    final data = await getJson(const {'route': 'health'});
    return data is Map && data['ok'] == true;
  }

  void dispose() => _client.close();
}
