import '../../core/utils/url_helper.dart';

class UserReadSettings {
  final String mode; // gulir | halaman | dua_halaman
  final String width; // pas | lebar
  final bool infinity;
  final int delay; // 0 | 3 | 5

  const UserReadSettings({
    this.mode = 'gulir',
    this.width = 'pas',
    this.infinity = false,
    this.delay = 3,
  });

  factory UserReadSettings.fromJson(Map<String, dynamic>? json) {
    final m = json ?? const {};
    return UserReadSettings(
      mode: (m['mode'] ?? 'gulir').toString(),
      width: (m['width'] ?? 'pas').toString(),
      infinity: m['infinity'] == true,
      delay: (m['delay'] is num) ? (m['delay'] as num).toInt() : 3,
    );
  }

  Map<String, dynamic> toJson() => {
        'mode': mode,
        'width': width,
        'infinity': infinity,
        'delay': delay,
      };
}

class UserPrivacySettings {
  final bool publicBookmarks;
  final bool publicHistory;
  final bool publicReviews;
  final bool publicComments;
  final bool publicGenres;

  const UserPrivacySettings({
    this.publicBookmarks = true,
    this.publicHistory = true,
    this.publicReviews = true,
    this.publicComments = true,
    this.publicGenres = true,
  });

  factory UserPrivacySettings.fromJson(Map<String, dynamic>? json) {
    final m = json ?? const {};
    return UserPrivacySettings(
      publicBookmarks: m['public_bookmarks'] != false,
      publicHistory: m['public_history'] != false,
      publicReviews: m['public_reviews'] != false,
      publicComments: m['public_comments'] != false,
      publicGenres: m['public_genres'] != false,
    );
  }

  Map<String, dynamic> toJson() => {
        'public_bookmarks': publicBookmarks,
        'public_history': publicHistory,
        'public_reviews': publicReviews,
        'public_comments': publicComments,
        'public_genres': publicGenres,
      };
}

class NeyhraUser {
  final String uid;
  final String username;
  final String name;
  final String bio;
  final String pfp;
  final String banner;
  final String bannerPreset;
  final String color;
  final List<String> genres;
  final bool onboardingDone;
  final bool isAdmin;
  final UserReadSettings readSettings;
  final UserPrivacySettings privacySettings;

  const NeyhraUser({
    required this.uid,
    required this.username,
    required this.name,
    this.bio = '',
    this.pfp = '',
    this.banner = '',
    this.bannerPreset = '',
    this.color = '#b8e836',
    this.genres = const [],
    this.onboardingDone = false,
    this.isAdmin = false,
    this.readSettings = const UserReadSettings(),
    this.privacySettings = const UserPrivacySettings(),
  });

  String get pfpUrl => normalizeNeyhraUrl(pfp);
  String get bannerUrl => normalizeNeyhraUrl(banner);

  factory NeyhraUser.fromJson(Map<String, dynamic> json) {
    final settings = json['settings'] is Map<String, dynamic>
        ? json['settings'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return NeyhraUser(
      uid: (json['uid'] ?? json['id'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      name: (json['name'] ?? json['username'] ?? 'Pembaca').toString(),
      bio: (json['bio'] ?? '').toString(),
      pfp: (json['pfp'] ?? '').toString(),
      banner: (json['banner'] ?? '').toString(),
      bannerPreset: (json['bannerPreset'] ?? json['banner_preset'] ?? '').toString(),
      color: (json['color'] ?? '#b8e836').toString(),
      genres: (json['genres'] is List)
          ? (json['genres'] as List).map((e) => e.toString()).toList()
          : const [],
      onboardingDone: json['onboarding_done'] == true,
      isAdmin: json['is_admin'] == true,
      readSettings: UserReadSettings.fromJson(
        settings['read'] is Map<String, dynamic> ? settings['read'] : null,
      ),
      privacySettings: UserPrivacySettings.fromJson(
        settings['privacy'] is Map<String, dynamic> ? settings['privacy'] : null,
      ),
    );
  }
}

class ComicSummary {
  final String id;
  final String slug;
  final String title;
  final String cover;
  final String type;
  final String status;
  final double rating;
  final int views;
  final String latestChapter;
  final int chaptersCount;
  final List<String> genres;
  final bool nsfw;
  final String desc;

  const ComicSummary({
    required this.id,
    required this.slug,
    required this.title,
    required this.cover,
    this.type = 'Manhwa',
    this.status = 'Ongoing',
    this.rating = 0,
    this.views = 0,
    this.latestChapter = '',
    this.chaptersCount = 0,
    this.genres = const [],
    this.nsfw = false,
    this.desc = '',
  });

  String get coverUrl => normalizeNeyhraUrl(cover);

  factory ComicSummary.fromJson(Map<String, dynamic> json) {
    final rawSlug = (json['slug'] ?? json['id'] ?? '').toString();
    final rawLatest = json['latest_ch'] ?? json['latestChapter'] ?? json['last_chapter'] ?? '';
    return ComicSummary(
      id: (json['id'] ?? rawSlug).toString(),
      slug: rawSlug,
      title: (json['title'] ?? rawSlug).toString(),
      cover: (json['cover'] ?? json['thumbnail'] ?? '').toString(),
      type: (json['type'] ?? 'Manhwa').toString(),
      status: (json['status'] ?? 'Ongoing').toString(),
      rating: (json['rating'] is num)
          ? (json['rating'] as num).toDouble()
          : double.tryParse('${json['rating'] ?? 0}') ?? 0,
      views: (json['views'] is num) ? (json['views'] as num).toInt() : 0,
      latestChapter: rawLatest.toString(),
      chaptersCount: (json['chapters_count'] is num)
          ? (json['chapters_count'] as num).toInt()
          : (json['chapters'] is List ? (json['chapters'] as List).length : 0),
      genres: (json['genres'] is List)
          ? (json['genres'] as List).map((e) => e.toString()).toList()
          : const [],
      nsfw: json['nsfw'] == true || json['is_nsfw'] == true,
      desc: (json['desc'] ?? json['synopsis'] ?? '').toString(),
    );
  }
}

class ChapterItem {
  final String number;
  final String title;
  final String date;

  const ChapterItem({
    required this.number,
    required this.title,
    this.date = '',
  });

  factory ChapterItem.fromJson(Map<String, dynamic> json) {
    final numStr = (json['number'] ?? json['ch'] ?? json['chapter'] ?? '').toString();
    return ChapterItem(
      number: numStr,
      title: (json['title'] ?? 'Chapter $numStr').toString(),
      date: (json['date'] ?? json['updated_at'] ?? json['time'] ?? '').toString(),
    );
  }
}

class ComicDetail {
  final ComicSummary summary;
  final String author;
  final String artist;
  final List<ChapterItem> chapters;
  final List<String> availableServers;

  const ComicDetail({
    required this.summary,
    this.author = '-',
    this.artist = '-',
    this.chapters = const [],
    this.availableServers = const [],
  });

  factory ComicDetail.fromJson(Map<String, dynamic> json) {
    final rawCh = (json['chapters'] is List) ? json['chapters'] as List : const [];
    final servers = (json['available_servers'] is List)
        ? (json['available_servers'] as List)
            .map((e) => e is Map ? (e['label'] ?? e['key'] ?? '').toString() : e.toString())
            .where((s) => s.isNotEmpty)
            .toList()
        : const <String>[];
    return ComicDetail(
      summary: ComicSummary.fromJson(json),
      author: (json['author'] ?? '-').toString(),
      artist: (json['artist'] ?? '-').toString(),
      chapters: rawCh
          .whereType<Map<String, dynamic>>()
          .map(ChapterItem.fromJson)
          .toList(),
      availableServers: servers,
    );
  }
}

class ChapterReadData {
  final String slug;
  final String chapter;
  final String? prevChapter;
  final String? nextChapter;
  final String serverUsed;
  final List<String> images;
  final bool isOffline;

  const ChapterReadData({
    required this.slug,
    required this.chapter,
    this.prevChapter,
    this.nextChapter,
    this.serverUsed = 'default',
    required this.images,
    this.isOffline = false,
  });

  factory ChapterReadData.fromJson(Map<String, dynamic> json, String slug, String chapter) {
    final rawImgs = (json['images'] is List)
        ? json['images'] as List
        : (json['pages'] is List ? json['pages'] as List : const []);
    final imgs = rawImgs
        .map((e) => e is Map ? (e['url'] ?? e['src'] ?? '').toString() : e.toString())
        .map(normalizeNeyhraUrl)
        .where((u) => u.isNotEmpty)
        .toList();
    return ChapterReadData(
      slug: slug,
      chapter: chapter,
      prevChapter: json['prev']?.toString(),
      nextChapter: json['next']?.toString(),
      serverUsed: (json['server'] ?? json['source'] ?? 'Server 1').toString(),
      images: imgs,
    );
  }
}

class LeaderboardEntry {
  final int rank;
  final String uid;
  final String username;
  final String name;
  final String avatar;
  final String banner;
  final String color;
  final int chaptersCount;
  final int seriesCount;
  final int commentsCount;
  final int chatCount;
  final int level;
  final String rankBadge;

  const LeaderboardEntry({
    required this.rank,
    required this.uid,
    required this.username,
    required this.name,
    this.avatar = '',
    this.banner = '',
    this.color = '#b8e836',
    this.chaptersCount = 0,
    this.seriesCount = 0,
    this.commentsCount = 0,
    this.chatCount = 0,
    this.level = 1,
    this.rankBadge = 'F',
  });

  String get avatarUrl => normalizeNeyhraUrl(avatar);
  String get bannerUrl => normalizeNeyhraUrl(banner);

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json, int index) {
    return LeaderboardEntry(
      rank: (json['rank'] is num) ? (json['rank'] as num).toInt() : index + 1,
      uid: (json['uid'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      name: (json['name'] ?? json['username'] ?? 'Pembaca').toString(),
      avatar: (json['avatar'] ?? json['pfp'] ?? '').toString(),
      banner: (json['banner'] ?? '').toString(),
      color: (json['color'] ?? '#b8e836').toString(),
      chaptersCount: (json['chapters_count'] is num) ? (json['chapters_count'] as num).toInt() : 0,
      seriesCount: (json['series_count'] is num) ? (json['series_count'] as num).toInt() : 0,
      commentsCount: (json['comments_count'] is num) ? (json['comments_count'] as num).toInt() : 0,
      chatCount: (json['chat_count'] is num) ? (json['chat_count'] as num).toInt() : 0,
      level: (json['level'] is num) ? (json['level'] as num).toInt() : 1,
      rankBadge: (json['rank_id'] ?? json['rank_badge'] ?? 'F').toString(),
    );
  }
}

class MediaPresetItem {
  final String id;
  final String label;
  final String url;

  const MediaPresetItem({required this.id, required this.label, required this.url});

  String get fullUrl => normalizeNeyhraUrl(url);

  factory MediaPresetItem.fromJson(Map<String, dynamic> json) {
    return MediaPresetItem(
      id: (json['id'] ?? '').toString(),
      label: (json['label'] ?? 'Preset').toString(),
      url: (json['url'] ?? json['image'] ?? '').toString(),
    );
  }
}

class ChatMessageItem {
  final String id;
  final String room;
  final String uid;
  final String author;
  final String pfp;
  final String color;
  final String text;
  final String createdAt;
  final Map<String, int> reactions;

  const ChatMessageItem({
    required this.id,
    required this.room,
    required this.uid,
    required this.author,
    this.pfp = '',
    this.color = '#b8e836',
    required this.text,
    this.createdAt = '',
    this.reactions = const {},
  });

  String get pfpUrl => normalizeNeyhraUrl(pfp);

  factory ChatMessageItem.fromJson(Map<String, dynamic> json) {
    final rawReact = json['reactions'];
    final reactMap = <String, int>{};
    if (rawReact is Map) {
      rawReact.forEach((k, v) {
        if (v is List) {
          reactMap[k.toString()] = v.length;
        } else if (v is num) {
          reactMap[k.toString()] = v.toInt();
        }
      });
    }
    return ChatMessageItem(
      id: (json['id'] ?? '').toString(),
      room: (json['room'] ?? 'umum').toString(),
      uid: (json['uid'] ?? '').toString(),
      author: (json['author'] ?? 'Anonim').toString(),
      pfp: (json['pfp'] ?? '').toString(),
      color: (json['color'] ?? '#b8e836').toString(),
      text: (json['text'] ?? '').toString(),
      createdAt: (json['created_at'] ?? json['ts'] ?? '').toString(),
      reactions: reactMap,
    );
  }
}

class PublicUserProfile {
  final String uid;
  final String username;
  final String name;
  final String bio;
  final String pfp;
  final String banner;
  final String color;
  final int level;
  final int xp;
  final int totalChapters;
  final int totalSeries;
  final int totalComments;
  final int totalReviews;
  final bool publicHistory;
  final List<String> genres;
  final List<Map<String, dynamic>> recentHistory;

  const PublicUserProfile({
    required this.uid,
    required this.username,
    required this.name,
    this.bio = '',
    this.pfp = '',
    this.banner = '',
    this.color = '#b8e836',
    this.level = 1,
    this.xp = 0,
    this.totalChapters = 0,
    this.totalSeries = 0,
    this.totalComments = 0,
    this.totalReviews = 0,
    this.publicHistory = true,
    this.genres = const [],
    this.recentHistory = const [],
  });

  String get pfpUrl => normalizeNeyhraUrl(pfp);
  String get bannerUrl => normalizeNeyhraUrl(banner);

  factory PublicUserProfile.fromJson(Map<String, dynamic> json) {
    final stats = json['stats'] is Map<String, dynamic>
        ? json['stats'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return PublicUserProfile(
      uid: (json['uid'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      name: (json['name'] ?? json['username'] ?? 'Pembaca').toString(),
      bio: (json['bio'] ?? '').toString(),
      pfp: (json['pfp'] ?? '').toString(),
      banner: (json['banner'] ?? '').toString(),
      color: (json['color'] ?? '#b8e836').toString(),
      level: (json['level'] is num) ? (json['level'] as num).toInt() : 1,
      xp: (json['xp'] is num) ? (json['xp'] as num).toInt() : 0,
      totalChapters: (stats['total_chapters_read'] ?? json['total_chapters'] ?? 0) is num
          ? ((stats['total_chapters_read'] ?? json['total_chapters'] ?? 0) as num).toInt()
          : 0,
      totalSeries: (stats['total_series_read'] ?? json['total_series'] ?? 0) is num
          ? ((stats['total_series_read'] ?? json['total_series'] ?? 0) as num).toInt()
          : 0,
      totalComments: (stats['total_comments'] ?? json['total_comments'] ?? 0) is num
          ? ((stats['total_comments'] ?? json['total_comments'] ?? 0) as num).toInt()
          : 0,
      totalReviews: (stats['total_reviews'] ?? json['total_reviews'] ?? 0) is num
          ? ((stats['total_reviews'] ?? json['total_reviews'] ?? 0) as num).toInt()
          : 0,
      publicHistory: json['public_history'] != false,
      genres: (json['genres'] is List)
          ? (json['genres'] as List).map((e) => e.toString()).toList()
          : const [],
      recentHistory: (json['history'] is List)
          ? (json['history'] as List).whereType<Map<String, dynamic>>().toList()
          : const [],
    );
  }
}
