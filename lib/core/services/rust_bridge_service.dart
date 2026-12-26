import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../src/rust/api/neyhra_api.dart' as rust_api;
import '../../src/rust/frb_generated.dart';
import '../utils/url_helper.dart';

const String kTokenKey = 'neyhra_bearer_token';
const String kNsfwKey = 'neyhra_nsfw_enabled';
const String kCacheLimitKey = 'neyhra_cache_limit_mb';

class RustApiException implements Exception {
  final int status;
  final String message;
  final String? code;

  RustApiException(this.status, this.message, {this.code});

  @override
  String toString() => message;
}

class RustBridgeService {
  static final RustBridgeService instance = RustBridgeService._();
  RustBridgeService._();

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  bool _initialized = false;

  Future<void> init(SharedPreferences prefs) async {
    if (_initialized) return;
    await RustLib.init();
    final cacheDir = await getApplicationSupportDirectory();
    final limitMb = prefs.getInt(kCacheLimitKey) ?? 300;
    await rust_api.initCore(
      baseUrl: kNeyhraBaseUrl,
      cacheDir: '${cacheDir.path}/neyhra_rust_cache',
      maxCacheMb: limitMb,
    );

    final token = await _secureStorage.read(key: kTokenKey);
    if (token != null && token.isNotEmpty) {
      rust_api.setAuthToken(token: token);
    }
    final nsfw = prefs.getBool(kNsfwKey) ?? false;
    rust_api.setNsfwMode(enabled: nsfw);
    _initialized = true;
  }

  Future<String?> readToken() => _secureStorage.read(key: kTokenKey);

  Future<void> saveToken(String? token) async {
    if (token == null || token.isEmpty) {
      await _secureStorage.delete(key: kTokenKey);
      rust_api.setAuthToken(token: null);
    } else {
      await _secureStorage.write(key: kTokenKey, value: token);
      rust_api.setAuthToken(token: token);
    }
  }

  void setNsfwMode(bool enabled) {
    rust_api.setNsfwMode(enabled: enabled);
  }

  String normalizeUrl(String raw) {
    if (!_initialized) return normalizeNeyhraUrl(raw);
    return rust_api.normalizeMediaUrl(rawUrl: raw);
  }

  Map<String, dynamic> _parseJsonOrThrow(rust_api.ApiResponse res) {
    dynamic decoded;
    try {
      decoded = res.body.isEmpty ? <String, dynamic>{} : jsonDecode(res.body);
    } catch (_) {
      decoded = {'error': 'Respons server tidak valid (HTTP ${res.status}).'};
    }
    final map = decoded is Map<String, dynamic>
        ? decoded
        : <String, dynamic>{'data': decoded};
    if (!res.ok) {
      throw RustApiException(
        res.status,
        (map['error'] ?? 'Permintaan gagal (HTTP ${res.status})').toString(),
        code: map['code']?.toString(),
      );
    }
    return map;
  }

  Future<Map<String, dynamic>> getJson(String path) async {
    final res = await rust_api.apiGet(path: path);
    return _parseJsonOrThrow(res);
  }

  Future<Map<String, dynamic>> postJson(String path, Map<String, dynamic> body) async {
    final res = await rust_api.apiPost(path: path, jsonBody: jsonEncode(body));
    return _parseJsonOrThrow(res);
  }

  Future<Map<String, dynamic>> putJson(String path, Map<String, dynamic> body) async {
    final res = await rust_api.apiPut(path: path, jsonBody: jsonEncode(body));
    return _parseJsonOrThrow(res);
  }

  Future<Map<String, dynamic>> deleteJson(String path) async {
    final res = await rust_api.apiDelete(path: path);
    return _parseJsonOrThrow(res);
  }

  Future<String> fetchOrCacheImage(String url) =>
      rust_api.fetchOrCacheImage(rawUrl: url);

  Future<int> prefetchPages(List<String> urls, {int concurrency = 4}) =>
      rust_api.prefetchChapterPages(urls: urls, concurrency: concurrency);

  Future<rust_api.OfflineChapterDto> downloadChapterOffline({
    required String slug,
    required String chapter,
    required String title,
    required String coverUrl,
    required List<String> pageUrls,
  }) =>
      rust_api.downloadChapterOffline(
        slug: slug,
        chapter: chapter,
        title: title,
        coverUrl: coverUrl,
        pageUrls: pageUrls,
      );

  Future<List<String>> getOfflinePages(String slug, String chapter) =>
      rust_api.getOfflineChapterPages(slug: slug, chapter: chapter);

  Future<List<rust_api.OfflineChapterDto>> listOfflineChapters() =>
      rust_api.listOfflineChapters();

  Future<bool> deleteOfflineChapter(String slug, String chapter) =>
      rust_api.deleteOfflineChapter(slug: slug, chapter: chapter);

  Future<rust_api.CacheStatsDto> getCacheStats() => rust_api.getCacheStats();

  Future<BigInt> clearImageCache() => rust_api.clearImageCache();

  Future<void> setCacheLimitMb(int limitMb) =>
      rust_api.setCacheLimitMb(limitMb: limitMb);
}
