import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/neyhra_theme.dart';
import '../../data/models/models.dart';
import '../../state/providers.dart';

class ReaderScreen extends ConsumerStatefulWidget {
  final String slug;
  final String chapter;

  const ReaderScreen({super.key, required this.slug, required this.chapter});

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  ChapterReadData? _data;
  bool _loading = true;
  String? _error;
  bool _hudVisible = true;
  bool _isScrubbing = false;
  int _currentPage = 1;
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadChapter(widget.chapter);
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isScrubbing || _data == null || _data!.images.isEmpty) return;
    final max = _scrollCtrl.position.maxScrollExtent;
    if (max <= 0) return;
    final ratio = (_scrollCtrl.offset / max).clamp(0.0, 1.0);
    final pg = (ratio * (_data!.images.length - 1)).round() + 1;
    if (pg != _currentPage) {
      setState(() => _currentPage = pg);
      // Prefetch 4 halaman berikutnya lewat Rust core
      if (!_data!.isOffline) {
        final nextBatch = _data!.images.skip(pg).take(4).toList();
        if (nextBatch.isNotEmpty) {
          ref.read(rustBridgeProvider).prefetchPages(nextBatch, concurrency: 3);
        }
      }
    }
  }

  Future<void> _loadChapter(String chapterNum) async {
    setState(() {
      _loading = true;
      _error = null;
      _currentPage = 1;
    });
    try {
      final repo = ref.read(repositoryProvider);
      final data = await repo.fetchChapterPages(widget.slug, chapterNum);
      if (mounted) {
        setState(() => _data = data);
        if (_scrollCtrl.hasClients) _scrollCtrl.jumpTo(0);
      }

      // Prefetch 5 halaman pertama di Rust
      if (!data.isOffline && data.images.isNotEmpty) {
        ref.read(rustBridgeProvider).prefetchPages(data.images.take(5).toList(), concurrency: 4);
      }

      // Auto-sync view & progress baca
      repo.recordView(widget.slug, chapter: chapterNum).catchError((_) {});
      _syncHistoryProgress(chapterNum);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _syncHistoryProgress(String chapterNum) async {
    if (!ref.read(authProvider).isAuthenticated) return;
    try {
      final repo = ref.read(repositoryProvider);
      final cur = await repo.fetchLibrary();
      final lib = Map<String, dynamic>.from(
        (cur['library'] is Map<String, dynamic>) ? cur['library'] : {},
      );
      final history = List<Map<String, dynamic>>.from(
        (lib['history'] is List ? lib['history'] : const []).whereType<Map<String, dynamic>>(),
      );
      history.removeWhere((e) => (e['slug'] ?? e['id']) == widget.slug);
      history.insert(0, {
        'slug': widget.slug,
        'chapter': chapterNum,
        'updatedAt': DateTime.now().toIso8601String(),
      });
      lib['history'] = history.take(100).toList();
      await repo.saveLibrary(lib);
      ref.invalidate(libraryProvider);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final total = _data?.images.length ?? 0;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_error != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Gagal membuka chapter: $_error', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => _loadChapter(widget.chapter),
                      child: const Text('Muat Ulang'),
                    ),
                  ],
                ),
              ),
            )
          else if (_data != null)
            GestureDetector(
              onTap: () => setState(() => _hudVisible = !_hudVisible),
              child: InteractiveViewer(
                minScale: 1.0,
                maxScale: 3.0,
                child: ListView.builder(
                  controller: _scrollCtrl,
                  cacheExtent: 2500,
                  padding: EdgeInsets.zero,
                  itemCount: _data!.images.length,
                  itemBuilder: (_, idx) {
                    final src = _data!.images[idx];
                    if (_data!.isOffline) {
                      return Image.file(
                        File(src),
                        fit: BoxFit.fitWidth,
                        width: double.infinity,
                      );
                    }
                    return _RustCachedPageImage(url: src, pageNumber: idx + 1);
                  },
                ),
              ),
            ),

          // Top HUD
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            top: _hudVisible ? 0 : -110,
            left: 0,
            right: 0,
            child: Container(
              color: NeyhraColors.base.withOpacity(0.92),
              child: SafeArea(
                bottom: false,
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => context.pop(),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.slug,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                          Text(
                            'Chapter ${_data?.chapter ?? widget.chapter} · ${_data?.serverUsed ?? ''}',
                            style: TextStyle(fontSize: 11, color: accent),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom HUD (Scrubber + Prev/Next Chapter)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            bottom: _hudVisible ? 0 : -140,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              decoration: BoxDecoration(
                color: NeyhraColors.base.withOpacity(0.94),
                border: const Border(top: BorderSide(color: NeyhraColors.line)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (total > 1)
                      Row(
                        children: [
                          Text('$_currentPage/$total',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accent)),
                          Expanded(
                            child: Slider(
                              value: _currentPage.toDouble().clamp(1, total.toDouble()),
                              min: 1,
                              max: total.toDouble(),
                              activeColor: accent,
                              onChangeStart: (_) => setState(() => _isScrubbing = true),
                              onChanged: (v) {
                                setState(() => _currentPage = v.round());
                                if (_scrollCtrl.hasClients && _scrollCtrl.position.maxScrollExtent > 0) {
                                  final frac = (v - 1) / (total - 1);
                                  _scrollCtrl.jumpTo(frac * _scrollCtrl.position.maxScrollExtent);
                                }
                              },
                              onChangeEnd: (_) => setState(() => _isScrubbing = false),
                            ),
                          ),
                        ],
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.chevron_left_rounded, size: 18),
                            label: const Text('Prev Ch'),
                            onPressed: (_data?.prevChapter != null && _data!.prevChapter!.isNotEmpty)
                                ? () {
                                    HapticFeedback.lightImpact();
                                    _loadChapter(_data!.prevChapter!);
                                  }
                                : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.chevron_right_rounded, size: 18),
                            label: const Text('Next Ch'),
                            onPressed: (_data?.nextChapter != null && _data!.nextChapter!.isNotEmpty)
                                ? () {
                                    HapticFeedback.lightImpact();
                                    _loadChapter(_data!.nextChapter!);
                                  }
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RustCachedPageImage extends ConsumerWidget {
  final String url;
  final int pageNumber;

  const _RustCachedPageImage({required this.url, required this.pageNumber});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<String>(
      future: ref.read(rustBridgeProvider).fetchOrCacheImage(url),
      builder: (ctx, snap) {
        if (snap.hasData) {
          return Image.file(
            File(snap.data!),
            fit: BoxFit.fitWidth,
            width: double.infinity,
          );
        }
        if (snap.hasError) {
          return Container(
            height: 220,
            color: NeyhraColors.surface,
            alignment: Alignment.center,
            child: Text('Halaman $pageNumber gagal dimuat', style: const TextStyle(color: NeyhraColors.muted)),
          );
        }
        return Container(
          height: 360,
          color: NeyhraColors.surface,
          alignment: Alignment.center,
          child: Text('Memuat halaman $pageNumber...', style: const TextStyle(color: NeyhraColors.muted)),
        );
      },
    );
  }
}
