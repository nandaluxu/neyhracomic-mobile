import '../../core/services/rust_bridge_service.dart';
import '../models/models.dart';

class NeyhraRepository {
  final RustBridgeService _rust;

  NeyhraRepository(this._rust);

  // --- AUTH ---
  Future<NeyhraUser?> fetchMe() async {
    final data = await _rust.getJson('/api/auth/me');
    if (data['authenticated'] == true && data['user'] is Map<String, dynamic>) {
      return NeyhraUser.fromJson(data['user']);
    }
    return null;
  }

  Future<NeyhraUser> login(String username, String password) async {
    final data = await _rust.postJson('/api/auth/login', {
      'username': username.trim(),
      'password': password,
    });
    final token = data['token']?.toString();
    await _rust.saveToken(token);
    return NeyhraUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<NeyhraUser> register(String username, String password) async {
    final data = await _rust.postJson('/api/auth/register', {
      'username': username.trim(),
      'password': password,
    });
    final token = data['token']?.toString();
    await _rust.saveToken(token);
    return NeyhraUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<void> logout() async {
    try {
      await _rust.postJson('/api/auth/logout', {});
    } finally {
      await _rust.saveToken(null);
    }
  }

  Future<NeyhraUser> updateProfile(Map<String, dynamic> patch) async {
    final data = await _rust.putJson('/api/auth/profile', patch);
    return NeyhraUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  // --- HOME, SERIES, SEARCH, GENRES ---
  Future<Map<String, dynamic>> fetchHome() => _rust.getJson('/api/home');

  Future<List<ComicSummary>> fetchAllSeries() async {
    final data = await _rust.getJson('/api/series');
    final list = (data['series'] is List) ? data['series'] as List : const [];
    return list.whereType<Map<String, dynamic>>().map(ComicSummary.fromJson).toList();
  }

  Future<List<ComicSummary>> searchSeries(String query, {int limit = 24}) async {
    final q = Uri.encodeQueryComponent(query.trim());
    final data = await _rust.getJson('/api/search?q=$q&limit=$limit');
    final list = (data['results'] is List)
        ? data['results'] as List
        : (data['series'] is List ? data['series'] as List : const []);
    return list.whereType<Map<String, dynamic>>().map(ComicSummary.fromJson).toList();
  }

  Future<Map<String, dynamic>> fetchGenreDirectory() => _rust.getJson('/api/genres');

  Future<Map<String, dynamic>> browseByGenre(
    String genreName, {
    int page = 1,
    int limit = 24,
    String sub = '',
    String type = '',
    String sort = 'date',
  }) async {
    final encoded = Uri.encodeComponent(genreName);
    final qp = StringBuffer('?page=$page&limit=$limit&sort=$sort');
    if (sub.isNotEmpty) qp.write('&sub=${Uri.encodeQueryComponent(sub)}');
    if (type.isNotEmpty) qp.write('&type=${Uri.encodeQueryComponent(type)}');
    return _rust.getJson('/api/genre/$encoded$qp');
  }

  // --- DETAIL & READER ---
  Future<ComicDetail> fetchSeriesDetail(String slug, {bool refresh = false}) async {
    final q = refresh ? '?refresh=1' : '';
    final data = await _rust.getJson('/api/series/${Uri.encodeComponent(slug)}$q');
    return ComicDetail.fromJson(data);
  }

  Future<ChapterReadData> fetchChapterPages(
    String slug,
    String chapter, {
    String? server,
  }) async {
    // Cek offline terlebih dahulu di Rust SQLite
    final offlinePages = await _rust.getOfflinePages(slug, chapter);
    if (offlinePages.isNotEmpty) {
      return ChapterReadData(
        slug: slug,
        chapter: chapter,
        serverUsed: 'Offline (Rust Cache)',
        images: offlinePages,
        isOffline: true,
      );
    }

    final qs = (server != null && server.isNotEmpty) ? '?server=$server' : '';
    final data = await _rust.getJson(
      '/api/read/${Uri.encodeComponent(slug)}/${Uri.encodeComponent(chapter)}$qs',
    );
    return ChapterReadData.fromJson(data, slug, chapter);
  }

  Future<void> recordView(String slug, {String? chapter}) async {
    await _rust.postJson('/api/stats/${Uri.encodeComponent(slug)}/view', {
      if (chapter != null) 'chapter': chapter,
    });
  }

  // --- LIBRARY ---
  Future<Map<String, dynamic>> fetchLibrary() => _rust.getJson('/api/library');

  Future<void> saveLibrary(Map<String, dynamic> libraryPayload) async {
    await _rust.putJson('/api/library', {'library': libraryPayload});
  }

  // --- LEADERBOARD, PROFILE, PRESETS, COMMUNITY ---
  Future<List<LeaderboardEntry>> fetchLeaderboard({
    String category = 'chapters',
    int limit = 50,
    String? uid,
  }) async {
    final u = (uid != null && uid.isNotEmpty) ? '&uid=${Uri.encodeQueryComponent(uid)}' : '';
    final data = await _rust.getJson('/api/leaderboard?category=$category&limit=$limit$u');
    final raw = (data['leaderboard'] is List)
        ? data['leaderboard'] as List
        : (data['leaders'] is List ? data['leaders'] as List : const []);
    return [
      for (var i = 0; i < raw.length; i++)
        if (raw[i] is Map<String, dynamic>) LeaderboardEntry.fromJson(raw[i], i),
    ];
  }

  Future<PublicUserProfile> fetchPublicProfile(String username) async {
    final data = await _rust.getJson('/api/users/public/${Uri.encodeComponent(username)}');
    return PublicUserProfile.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> fetchProfileStats(String uid) =>
      _rust.getJson('/api/profile/stats?uid=${Uri.encodeQueryComponent(uid)}');

  Future<Map<String, dynamic>> fetchProfileActivity(String uid, String name) =>
      _rust.getJson(
        '/api/profile/activity?uid=${Uri.encodeQueryComponent(uid)}&name=${Uri.encodeQueryComponent(name)}',
      );

  Future<({List<MediaPresetItem> avatars, List<MediaPresetItem> banners})> fetchMediaPresets() async {
    final data = await _rust.getJson('/api/media-presets');
    final avs = (data['avatars'] is List ? data['avatars'] as List : const [])
        .whereType<Map<String, dynamic>>()
        .map(MediaPresetItem.fromJson)
        .toList();
    final bans = (data['banners'] is List ? data['banners'] as List : const [])
        .whereType<Map<String, dynamic>>()
        .map(MediaPresetItem.fromJson)
        .toList();
    return (avatars: avs, banners: bans);
  }

  Future<({List<ChatMessageItem> messages, int online})> fetchChat(String room) async {
    final data = await _rust.getJson('/api/chat?room=${Uri.encodeQueryComponent(room)}&limit=80');
    final msgs = (data['messages'] is List ? data['messages'] as List : const [])
        .whereType<Map<String, dynamic>>()
        .map(ChatMessageItem.fromJson)
        .toList();
    final online = (data['online'] is num) ? (data['online'] as num).toInt() : 1;
    return (messages: msgs, online: online);
  }

  Future<ChatMessageItem> sendChat(String room, String text) async {
    final data = await _rust.postJson('/api/chat', {'room': room, 'text': text.trim()});
    return ChatMessageItem.fromJson(data['message'] as Map<String, dynamic>);
  }

  Future<void> reactChat(String room, String msgId, String emoji, String userId) async {
    await _rust.postJson('/api/chat/react', {
      'room': room,
      'msgId': msgId,
      'emoji': emoji,
      'userId': userId,
    });
  }
}
