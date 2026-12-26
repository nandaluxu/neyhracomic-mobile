import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/neyhra_theme.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/comic_card.dart';
import '../../shared/widgets/shimmer_skeleton.dart';
import '../../state/providers.dart';

class SeriesScreen extends ConsumerStatefulWidget {
  const SeriesScreen({super.key});

  @override
  ConsumerState<SeriesScreen> createState() => _SeriesScreenState();
}

class _SeriesScreenState extends ConsumerState<SeriesScreen> {
  final _searchCtrl = TextEditingController();
  String _sort = 'views'; // views | rating | title
  String _type = 'ALL';
  int _page = 1;
  static const int _pageSize = 24;

  List<ComicSummary>? _liveResults;
  bool _searching = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _runLiveSearch(String q) async {
    if (q.trim().isEmpty) {
      setState(() => _liveResults = null);
      return;
    }
    setState(() => _searching = true);
    try {
      final res = await ref.read(repositoryProvider).searchSeries(q);
      if (mounted) setState(() => _liveResults = res);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allAsync = ref.watch(allSeriesProvider);
    final nsfwEnabled = ref.watch(nsfwModeProvider);
    final accent = Theme.of(context).colorScheme.primary;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Column(
            children: [
              TextField(
                controller: _searchCtrl,
                textInputAction: TextInputAction.search,
                onSubmitted: _runLiveSearch,
                decoration: InputDecoration(
                  hintText: 'Cari judul komik lintas server...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _liveResults = null);
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final t in ['ALL', 'Manhwa', 'Manga', 'Manhua'])
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(t == 'ALL' ? 'Semua' : t),
                          selected: _type == t,
                          onSelected: (_) => setState(() {
                            _type = t;
                            _page = 1;
                          }),
                        ),
                      ),
                    const SizedBox(width: 8),
                    DropdownButton<String>(
                      value: _sort,
                      underline: const SizedBox.shrink(),
                      dropdownColor: NeyhraColors.surface2,
                      items: const [
                        DropdownMenuItem(value: 'views', child: Text('Populer')),
                        DropdownMenuItem(value: 'rating', child: Text('Rating')),
                        DropdownMenuItem(value: 'title', child: Text('A-Z')),
                      ],
                      onChanged: (v) => setState(() => _sort = v ?? 'views'),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: Text(nsfwEnabled ? 'NSFW: ON' : 'SFW'),
                      selected: nsfwEnabled,
                      selectedColor: NeyhraColors.danger.withOpacity(0.2),
                      onSelected: (v) => ref.read(nsfwModeProvider.notifier).toggle(v),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _searching
              ? const Padding(padding: EdgeInsets.all(14), child: ComicGridSkeleton(count: 6))
              : allAsync.when(
                  loading: () => const Padding(padding: EdgeInsets.all(14), child: ComicGridSkeleton(count: 9)),
                  error: (e, _) => Center(child: Text('Gagal memuat katalog: $e')),
                  data: (all) {
                    var list = List<ComicSummary>.from(_liveResults ?? all);
                    if (_type != 'ALL') {
                      list = list.where((c) => c.type.toLowerCase() == _type.toLowerCase()).toList();
                    }
                    if (_sort == 'views') {
                      list.sort((a, b) => b.views.compareTo(a.views));
                    } else if (_sort == 'rating') {
                      list.sort((a, b) => b.rating.compareTo(a.rating));
                    } else {
                      list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
                    }

                    final totalPages = (list.length / _pageSize).ceil().clamp(1, 999);
                    final safePage = _page.clamp(1, totalPages);
                    final start = (safePage - 1) * _pageSize;
                    final pageItems = list.skip(start).take(_pageSize).toList();

                    return Column(
                      children: [
                        Expanded(
                          child: GridView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            itemCount: pageItems.length,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              childAspectRatio: 0.58,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                            ),
                            itemBuilder: (_, i) {
                              final c = pageItems[i];
                              return ComicCard(
                                comic: c,
                                heroTagPrefix: 'series',
                                onTap: () => context.push('/detail/${c.slug}', extra: c),
                              );
                            },
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: const BoxDecoration(
                            border: Border(top: BorderSide(color: NeyhraColors.line)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              OutlinedButton(
                                onPressed: safePage > 1 ? () => setState(() => _page = safePage - 1) : null,
                                child: const Text('Prev'),
                              ),
                              Text(
                                'Hal $safePage / $totalPages (${list.length} seri)',
                                style: TextStyle(fontSize: 12, color: accent, fontWeight: FontWeight.w600),
                              ),
                              OutlinedButton(
                                onPressed: safePage < totalPages ? () => setState(() => _page = safePage + 1) : null,
                                child: const Text('Next'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}
