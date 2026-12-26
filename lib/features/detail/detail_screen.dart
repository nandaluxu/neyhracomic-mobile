import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/neyhra_theme.dart';
import '../../data/models/models.dart';
import '../../state/providers.dart';

class DetailScreen extends ConsumerStatefulWidget {
  final String slug;
  final ComicSummary? initialSummary;

  const DetailScreen({super.key, required this.slug, this.initialSummary});

  @override
  ConsumerState<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends ConsumerState<DetailScreen> {
  ComicDetail? _detail;
  bool _loading = true;
  String? _error;
  bool _bookmarked = false;
  final Set<String> _downloading = {};
  final Set<String> _downloaded = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(repositoryProvider);
      final d = await repo.fetchSeriesDetail(widget.slug);
      final offline = await ref.read(rustBridgeProvider).listOfflineChapters();
      final offSet = offline.where((o) => o.slug == widget.slug).map((o) => o.chapter).toSet();
      if (mounted) {
        setState(() {
          _detail = d;
          _downloaded.addAll(offSet);
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _downloadChapter(ChapterItem ch) async {
    if (_downloading.contains(ch.number)) return;
    HapticFeedback.lightImpact();
    setState(() => _downloading.add(ch.number));
    try {
      final repo = ref.read(repositoryProvider);
      final readData = await repo.fetchChapterPages(widget.slug, ch.number);
      if (readData.images.isEmpty) throw Exception('Halaman chapter kosong.');
      await ref.read(rustBridgeProvider).downloadChapterOffline(
            slug: widget.slug,
            chapter: ch.number,
            title: _detail?.summary.title ?? widget.slug,
            coverUrl: _detail?.summary.coverUrl ?? '',
            pageUrls: readData.images,
          );
      if (mounted) {
        setState(() => _downloaded.add(ch.number));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Chapter ${ch.number} tersimpan untuk baca offline.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal unduh: $e')));
      }
    } finally {
      if (mounted) setState(() => _downloading.remove(ch.number));
    }
  }

  Future<void> _toggleBookmark() async {
    HapticFeedback.mediumImpact();
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated) {
      context.push('/login');
      return;
    }
    setState(() => _bookmarked = !_bookmarked);
    try {
      final repo = ref.read(repositoryProvider);
      final cur = await repo.fetchLibrary();
      final lib = Map<String, dynamic>.from(
        (cur['library'] is Map<String, dynamic>) ? cur['library'] : {},
      );
      final list = List<Map<String, dynamic>>.from(
        (lib['bookmarks'] is List ? lib['bookmarks'] : const []).whereType<Map<String, dynamic>>(),
      );
      list.removeWhere((e) => (e['slug'] ?? e['id']) == widget.slug);
      if (_bookmarked && _detail != null) {
        list.insert(0, {
          'slug': widget.slug,
          'title': _detail!.summary.title,
          'cover': _detail!.summary.cover,
          'status': 'Membaca',
          'updatedAt': DateTime.now().toIso8601String(),
        });
      }
      lib['bookmarks'] = list;
      await repo.saveLibrary(lib);
      ref.invalidate(libraryProvider);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final summary = _detail?.summary ?? widget.initialSummary;

    return Scaffold(
      appBar: AppBar(
        title: Text(summary?.title ?? widget.slug, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            icon: Icon(_bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                color: _bookmarked ? accent : null),
            onPressed: _toggleBookmark,
          ),
        ],
      ),
      body: _loading && summary == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _detail == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton(onPressed: _load, child: const Text('Coba Lagi')),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Hero(
                            tag: 'home_latest_${widget.slug}',
                            child: Container(
                              width: 118,
                              height: 168,
                              decoration: BoxDecoration(
                                color: NeyhraColors.surface2,
                                borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                                border: Border.all(color: NeyhraColors.lineStrong),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: summary != null && summary.coverUrl.isNotEmpty
                                  ? CachedNetworkImage(imageUrl: summary.coverUrl, fit: BoxFit.cover)
                                  : const Icon(Icons.book_outlined),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  summary?.title ?? widget.slug,
                                  style: NeyhraThemeBuilder.displayStyle(fontSize: 20),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${summary?.type ?? '-'} · ${summary?.status ?? '-'}',
                                  style: TextStyle(color: accent, fontWeight: FontWeight.w600, fontSize: 12.5),
                                ),
                                if (_detail != null) ...[
                                  const SizedBox(height: 4),
                                  Text('Author: ${_detail!.author}',
                                      style: const TextStyle(color: NeyhraColors.muted, fontSize: 12)),
                                ],
                                const SizedBox(height: 10),
                                if ((_detail?.chapters ?? const []).isNotEmpty)
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      icon: const Icon(Icons.menu_book_rounded, size: 17),
                                      label: Text('Baca Ch. ${_detail!.chapters.last.number}'),
                                      onPressed: () => context.push(
                                        '/reader/${widget.slug}/${_detail!.chapters.last.number}',
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (summary != null && summary.genres.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: summary.genres
                              .map((g) => Chip(label: Text(g), visualDensity: VisualDensity.compact))
                              .toList(),
                        ),
                      ],
                      if (summary != null && summary.desc.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(summary.desc,
                            style: const TextStyle(color: NeyhraColors.muted, fontSize: 13, height: 1.55)),
                      ],
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Text('DAFTAR CHAPTER', style: NeyhraThemeBuilder.displayStyle(fontSize: 18)),
                          const Spacer(),
                          Text('${_detail?.chapters.length ?? 0} chapter',
                              style: const TextStyle(color: NeyhraColors.muted, fontSize: 12)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_detail == null)
                        const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
                      else
                        ..._detail!.chapters.map((ch) {
                          final isDl = _downloaded.contains(ch.number);
                          final isBusy = _downloading.contains(ch.number);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              tileColor: NeyhraColors.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                                side: const BorderSide(color: NeyhraColors.line),
                              ),
                              title: Text('Chapter ${ch.number}',
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                              subtitle: ch.date.isNotEmpty
                                  ? Text(ch.date, style: const TextStyle(fontSize: 11.5, color: NeyhraColors.muted))
                                  : null,
                              trailing: IconButton(
                                icon: isBusy
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : Icon(
                                        isDl ? Icons.offline_pin_rounded : Icons.download_outlined,
                                        color: isDl ? accent : NeyhraColors.muted,
                                      ),
                                onPressed: isDl ? null : () => _downloadChapter(ch),
                              ),
                              onTap: () => context.push('/reader/${widget.slug}/${ch.number}'),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
    );
  }
}
