import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/neyhra_theme.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/comic_card.dart';
import '../../shared/widgets/shimmer_skeleton.dart';
import '../../state/providers.dart';

class GenreScreen extends ConsumerStatefulWidget {
  const GenreScreen({super.key});

  @override
  ConsumerState<GenreScreen> createState() => _GenreScreenState();
}

class _GenreScreenState extends ConsumerState<GenreScreen> {
  String _selectedGenre = 'Action';
  String _sort = 'date';
  int _page = 1;
  bool _loadingBrowse = false;
  List<ComicSummary> _items = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadGenre(_selectedGenre, 1));
  }

  Future<void> _loadGenre(String genre, int page) async {
    setState(() {
      _selectedGenre = genre;
      _page = page;
      _loadingBrowse = true;
    });
    try {
      final data = await ref.read(repositoryProvider).browseByGenre(
            genre,
            page: page,
            sort: _sort,
          );
      final raw = (data['series'] is List)
          ? data['series'] as List
          : (data['items'] is List ? data['items'] as List : const []);
      if (mounted) {
        setState(() {
          _items = raw.whereType<Map<String, dynamic>>().map(ComicSummary.fromJson).toList();
        });
      }
    } finally {
      if (mounted) setState(() => _loadingBrowse = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dirAsync = ref.watch(genreDirectoryProvider);
    final nsfw = ref.watch(nsfwModeProvider);
    final accent = Theme.of(context).colorScheme.primary;

    return dirAsync.when(
      loading: () => const Padding(padding: EdgeInsets.all(14), child: ComicGridSkeleton(count: 6)),
      error: (e, _) => Center(child: Text('Gagal memuat genre: $e')),
      data: (dir) {
        final mainList = (dir['genres'] is List ? dir['genres'] as List : const [])
            .map((e) => e is Map ? (e['name'] ?? '').toString() : e.toString())
            .where((s) => s.isNotEmpty)
            .toList();
        final nsfwList = (dir['nsfw_genres'] is List ? dir['nsfw_genres'] as List : const [])
            .map((e) => e is Map ? (e['name'] ?? '').toString() : e.toString())
            .where((s) => s.isNotEmpty)
            .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
              child: Row(
                children: [
                  Text('JELAJAH GENRE', style: NeyhraThemeBuilder.displayStyle(fontSize: 19)),
                  const Spacer(),
                  DropdownButton<String>(
                    value: _sort,
                    underline: const SizedBox.shrink(),
                    dropdownColor: NeyhraColors.surface2,
                    items: const [
                      DropdownMenuItem(value: 'date', child: Text('Terbaru')),
                      DropdownMenuItem(value: 'popular', child: Text('Populer')),
                      DropdownMenuItem(value: 'rating', child: Text('Rating')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setState(() => _sort = v);
                        _loadGenre(_selectedGenre, 1);
                      }
                    },
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: mainList.map((g) {
                  final active = g.toLowerCase() == _selectedGenre.toLowerCase();
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(g),
                      selected: active,
                      onSelected: (_) => _loadGenre(g, 1),
                    ),
                  );
                }).toList(),
              ),
            ),
            if (nsfw && nsfwList.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.fromLTRB(14, 8, 14, 4),
                child: Text(
                  'SUB-GENRE 18+ (NSFW)',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: NeyhraColors.danger),
                ),
              ),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  children: nsfwList.map((g) {
                    final active = g.toLowerCase() == _selectedGenre.toLowerCase();
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(g),
                        selected: active,
                        selectedColor: NeyhraColors.danger.withOpacity(0.25),
                        onSelected: (_) => _loadGenre(g, 1),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Expanded(
              child: _loadingBrowse
                  ? const Padding(padding: EdgeInsets.all(14), child: ComicGridSkeleton(count: 6))
                  : GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      itemCount: _items.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        childAspectRatio: 0.58,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemBuilder: (_, i) {
                        final c = _items[i];
                        return ComicCard(
                          comic: c,
                          heroTagPrefix: 'genre',
                          onTap: () => context.push('/detail/${c.slug}', extra: c),
                        );
                      },
                    ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: NeyhraColors.line))),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton(
                    onPressed: _page > 1 ? () => _loadGenre(_selectedGenre, _page - 1) : null,
                    child: const Text('Prev'),
                  ),
                  Text('$_selectedGenre · Hal $_page', style: TextStyle(color: accent, fontWeight: FontWeight.w600)),
                  OutlinedButton(
                    onPressed: _items.length >= 20 ? () => _loadGenre(_selectedGenre, _page + 1) : null,
                    child: const Text('Next'),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
