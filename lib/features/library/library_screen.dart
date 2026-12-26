import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/neyhra_theme.dart';
import '../../core/utils/url_helper.dart';
import '../../state/providers.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final libAsync = ref.watch(libraryProvider);
    final accent = Theme.of(context).colorScheme.primary;

    return Column(
      children: [
        TabBar(
          controller: _tabCtrl,
          indicatorColor: accent,
          labelColor: accent,
          unselectedLabelColor: NeyhraColors.muted,
          tabs: const [
            Tab(text: 'Bookmark'),
            Tab(text: 'Riwayat'),
            Tab(text: 'Offline'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              // Tab 1: Bookmarks
              !auth.isAuthenticated
                  ? _NeedLoginView(onLogin: () => context.push('/login'))
                  : libAsync.when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(child: Text('Gagal memuat library: $e')),
                      data: (data) {
                        final lib = data['library'] is Map<String, dynamic>
                            ? data['library'] as Map<String, dynamic>
                            : const <String, dynamic>{};
                        final bookmarks = lib['bookmarks'] is List ? lib['bookmarks'] as List : const [];
                        if (bookmarks.isEmpty) {
                          return const Center(
                            child: Text('Belum ada komik di Bookmark.', style: TextStyle(color: NeyhraColors.muted)),
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.all(14),
                          itemCount: bookmarks.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final b = bookmarks[i] is Map ? bookmarks[i] as Map : const {};
                            final slug = (b['slug'] ?? b['id'] ?? '').toString();
                            final title = (b['title'] ?? slug).toString();
                            return ListTile(
                              tileColor: NeyhraColors.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                                side: const BorderSide(color: NeyhraColors.line),
                              ),
                              title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text((b['status'] ?? 'Membaca').toString(),
                                  style: const TextStyle(fontSize: 12, color: NeyhraColors.muted)),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => context.push('/detail/$slug'),
                            );
                          },
                        );
                      },
                    ),

              // Tab 2: Riwayat Baca
              !auth.isAuthenticated
                  ? _NeedLoginView(onLogin: () => context.push('/login'))
                  : libAsync.when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(child: Text('Gagal memuat riwayat: $e')),
                      data: (data) {
                        final lib = data['library'] is Map<String, dynamic>
                            ? data['library'] as Map<String, dynamic>
                            : const <String, dynamic>{};
                        final history = lib['history'] is List ? lib['history'] as List : const [];
                        if (history.isEmpty) {
                          return const Center(
                            child: Text('Riwayat baca masih kosong.', style: TextStyle(color: NeyhraColors.muted)),
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.all(14),
                          itemCount: history.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final h = history[i] is Map ? history[i] as Map : const {};
                            final slug = (h['slug'] ?? h['id'] ?? '').toString();
                            final ch = (h['chapter'] ?? h['lastChapter'] ?? '1').toString();
                            return ListTile(
                              tileColor: NeyhraColors.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                                side: const BorderSide(color: NeyhraColors.line),
                              ),
                              title: Text((h['title'] ?? slug).toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text('Terakhir baca: Chapter $ch',
                                  style: TextStyle(fontSize: 12, color: accent)),
                              trailing: const Icon(Icons.play_arrow_rounded),
                              onTap: () => context.push('/reader/$slug/$ch'),
                            );
                          },
                        );
                      },
                    ),

              // Tab 3: Unduhan Offline (Rust SQLite)
              FutureBuilder(
                future: ref.watch(rustBridgeProvider).listOfflineChapters(),
                builder: (ctx, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final items = snap.data ?? const [];
                  if (items.isEmpty) {
                    return const Center(
                      child: Text(
                        'Belum ada chapter offline.\nUnduh dari halaman Detail Komik.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: NeyhraColors.muted),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final item = items[i];
                      return ListTile(
                        tileColor: NeyhraColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                          side: const BorderSide(color: NeyhraColors.line),
                        ),
                        title: Text('${item.title} · Ch. ${item.chapter}',
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(
                          '${item.pageCount} halaman · ${formatBytes(item.sizeBytes.toInt())}',
                          style: const TextStyle(fontSize: 12, color: NeyhraColors.muted),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, color: NeyhraColors.danger),
                          onPressed: () async {
                            await ref.read(rustBridgeProvider).deleteOfflineChapter(item.slug, item.chapter);
                            setState(() {});
                          },
                        ),
                        onTap: () => context.push('/reader/${item.slug}/${item.chapter}'),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NeedLoginView extends StatelessWidget {
  final VoidCallback onLogin;
  const _NeedLoginView({required this.onLogin});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline_rounded, size: 42, color: NeyhraColors.muted),
            const SizedBox(height: 10),
            const Text('Masuk akun untuk menyinkronkan Library & Riwayat baca.', textAlign: TextAlign.center),
            const SizedBox(height: 14),
            ElevatedButton(onPressed: onLogin, child: const Text('Masuk / Daftar')),
          ],
        ),
      ),
    );
  }
}
