import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/neyhra_theme.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/comic_card.dart';
import '../../shared/widgets/shimmer_skeleton.dart';
import '../../state/providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _formatFilter = 'ALL'; // ALL | Manhwa | Manga | Manhua

  List<ComicSummary> _parseList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.whereType<Map<String, dynamic>>().map(ComicSummary.fromJson).toList();
  }

  @override
  Widget build(BuildContext context) {
    final homeAsync = ref.watch(homeDataProvider);
    final accent = Theme.of(context).colorScheme.primary;

    return RefreshIndicator(
      color: accent,
      onRefresh: () async {
        HapticFeedback.lightImpact();
        ref.invalidate(homeDataProvider);
        await ref.read(homeDataProvider.future);
      },
      child: homeAsync.when(
        loading: () => ListView(
          padding: const EdgeInsets.all(14),
          children: const [ComicGridSkeleton(count: 9)],
        ),
        error: (err, _) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.cloud_off_rounded, size: 42, color: NeyhraColors.muted),
            const SizedBox(height: 10),
            Text('Gagal memuat Beranda: $err', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => ref.invalidate(homeDataProvider),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
        data: (data) {
          final featured = _parseList(data['featured'] ?? data['hero'] ?? data['trending']);
          final latest = _parseList(data['latest'] ?? data['recent'] ?? data['updates']);
          final popular = _parseList(data['popular'] ?? data['top'] ?? data['trending']);

          final filteredLatest = _formatFilter == 'ALL'
              ? latest
              : latest.where((c) => c.type.toLowerCase() == _formatFilter.toLowerCase()).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
            children: [
              // Hero Banner
              if (featured.isNotEmpty) ...[
                SizedBox(
                  height: 196,
                  child: PageView.builder(
                    itemCount: featured.take(5).length,
                    itemBuilder: (ctx, i) {
                      final item = featured[i];
                      return InkWell(
                        onTap: () => context.push('/detail/${item.slug}', extra: item),
                        child: Container(
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(NeyhraColors.rMd),
                            border: Border.all(color: NeyhraColors.lineStrong),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CachedNetworkImage(imageUrl: item.coverUrl, fit: BoxFit.cover),
                              Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [Colors.transparent, NeyhraColors.base.withOpacity(0.92)],
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 14,
                                right: 14,
                                bottom: 14,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: accent,
                                        borderRadius: BorderRadius.circular(NeyhraColors.rXs),
                                      ),
                                      child: Text(
                                        'REKOMENDASI · ${item.type.toUpperCase()}',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: Theme.of(context).colorScheme.onPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      item.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: NeyhraThemeBuilder.displayStyle(fontSize: 20),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // 2x2 Format Tabs (khas mobile web NeyhraComic)
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 4.2,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                children: ['ALL', 'Manhwa', 'Manga', 'Manhua'].map((f) {
                  final active = _formatFilter == f;
                  return InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _formatFilter = f);
                    },
                    borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: active ? accent.withOpacity(0.16) : NeyhraColors.surface,
                        borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                        border: Border.all(color: active ? accent : NeyhraColors.line),
                      ),
                      child: Text(
                        f == 'ALL' ? 'Semua Format' : f,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: active ? accent : NeyhraColors.text,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 18),
              Row(
                children: [
                  Text('UPDATE TERBARU', style: NeyhraThemeBuilder.displayStyle(fontSize: 19)),
                  const Spacer(),
                  Text('${filteredLatest.length} seri', style: const TextStyle(fontSize: 12, color: NeyhraColors.muted)),
                ],
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filteredLatest.take(12).length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 0.58,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemBuilder: (_, i) {
                  final c = filteredLatest[i];
                  return ComicCard(
                    comic: c,
                    heroTagPrefix: 'home_latest',
                    onTap: () => context.push('/detail/${c.slug}', extra: c),
                  );
                },
              ),

              if (popular.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text('POPULER MINGGU INI', style: NeyhraThemeBuilder.displayStyle(fontSize: 19)),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: popular.take(9).length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 0.58,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemBuilder: (_, i) {
                    final c = popular[i];
                    return ComicCard(
                      comic: c,
                      heroTagPrefix: 'home_pop',
                      onTap: () => context.push('/detail/${c.slug}', extra: c),
                    );
                  },
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
