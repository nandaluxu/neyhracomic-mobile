import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/neyhra_theme.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/rank_badge.dart';
import '../../state/providers.dart';

class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  String _category = 'chapters';
  List<LeaderboardEntry> _entries = [];
  bool _loading = true;

  static const _cats = [
    ('chapters', 'Chapter'),
    ('series', 'Komik'),
    ('level', 'Level'),
    ('comments', 'Komentar'),
    ('chat', 'Chat'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final uid = ref.read(authProvider).user?.uid;
      final list = await ref.read(repositoryProvider).fetchLeaderboard(category: _category, uid: uid);
      if (mounted) setState(() => _entries = list);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _metricLabel(LeaderboardEntry e) {
    switch (_category) {
      case 'series':
        return '${e.seriesCount} judul';
      case 'level':
        return 'Lv. ${e.level}';
      case 'comments':
        return '${e.commentsCount} cmt';
      case 'chat':
        return '${e.chatCount} chat';
      default:
        return '${e.chaptersCount} ch';
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final top1 = _entries.isNotEmpty ? _entries[0] : null;
    final top2 = _entries.length > 1 ? _entries[1] : null;
    final top3 = _entries.length > 2 ? _entries[2] : null;
    final rest = _entries.length > 3 ? _entries.sublist(3) : const <LeaderboardEntry>[];

    return Scaffold(
      appBar: AppBar(title: Text('LEADERBOARD SEPUH', style: NeyhraThemeBuilder.displayStyle(fontSize: 20))),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              children: _cats.map((c) {
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(c.$2),
                    selected: _category == c.$1,
                    onSelected: (_) {
                      setState(() => _category = c.$1);
                      _load();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.all(14),
                      children: [
                        // Podium Tangga #2 | #1 | #3
                        if (top1 != null)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: top2 != null
                                    ? _PodiumCard(
                                        entry: top2,
                                        height: 172,
                                        medalColor: const Color(0xFFC0C0C0),
                                        metric: _metricLabel(top2),
                                        onTap: () => context.push('/u/${top2.username}'),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _PodiumCard(
                                  entry: top1,
                                  height: 206,
                                  medalColor: const Color(0xFFFFC53D),
                                  metric: _metricLabel(top1),
                                  onTap: () => context.push('/u/${top1.username}'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: top3 != null
                                    ? _PodiumCard(
                                        entry: top3,
                                        height: 158,
                                        medalColor: const Color(0xFFCD7F32),
                                        metric: _metricLabel(top3),
                                        onTap: () => context.push('/u/${top3.username}'),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        const SizedBox(height: 16),
                        // Daftar #4 ke bawah
                        ...rest.map((e) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                tileColor: NeyhraColors.surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                                  side: const BorderSide(color: NeyhraColors.line),
                                ),
                                leading: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 28,
                                      child: Text('#${e.rank}',
                                          style: NeyhraThemeBuilder.displayStyle(fontSize: 16, color: accent)),
                                    ),
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: NeyhraColors.surface2,
                                        borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: e.avatarUrl.isNotEmpty
                                          ? CachedNetworkImage(imageUrl: e.avatarUrl, fit: BoxFit.cover)
                                          : const Icon(Icons.person, size: 18),
                                    ),
                                  ],
                                ),
                                title: Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Row(
                                    children: [
                                      RankBadge(level: e.level),
                                      const SizedBox(width: 6),
                                      Text('Lv.${e.level}',
                                          style: const TextStyle(fontSize: 11.5, color: NeyhraColors.muted)),
                                    ],
                                  ),
                                ),
                                trailing: Text(_metricLabel(e),
                                    style: TextStyle(fontWeight: FontWeight.w700, color: accent)),
                                onTap: () => context.push('/u/${e.username}'),
                              ),
                            )),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PodiumCard extends StatelessWidget {
  final LeaderboardEntry entry;
  final double height;
  final Color medalColor;
  final String metric;
  final VoidCallback onTap;

  const _PodiumCard({
    required this.entry,
    required this.height,
    required this.medalColor,
    required this.metric,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(NeyhraColors.rSm),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: NeyhraColors.surface,
          borderRadius: BorderRadius.circular(NeyhraColors.rSm),
          border: Border.all(color: medalColor.withOpacity(0.75), width: 1.4),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (entry.bannerUrl.isNotEmpty)
              CachedNetworkImage(imageUrl: entry.bannerUrl, fit: BoxFit.cover),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black.withOpacity(0.20), NeyhraColors.base.withOpacity(0.92)],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: medalColor,
                      borderRadius: BorderRadius.circular(NeyhraColors.rXs),
                    ),
                    child: Text('#${entry.rank}',
                        style: const TextStyle(
                            color: Colors.black, fontWeight: FontWeight.w900, fontSize: 11)),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                      border: Border.all(color: medalColor, width: 1.6),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: entry.avatarUrl.isNotEmpty
                        ? CachedNetworkImage(imageUrl: entry.avatarUrl, fit: BoxFit.cover)
                        : const Icon(Icons.person),
                  ),
                  const SizedBox(height: 6),
                  Text(entry.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                  Text(metric, style: TextStyle(color: medalColor, fontWeight: FontWeight.w700, fontSize: 11.5)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
