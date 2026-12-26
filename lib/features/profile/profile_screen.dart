import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/neyhra_theme.dart';
import '../../core/utils/ranks.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/media_picker_modal.dart';
import '../../shared/widgets/rank_badge.dart';
import '../../state/providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  final String? publicUsername;

  const ProfileScreen({super.key, this.publicUsername});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  PublicUserProfile? _publicProfile;
  bool _loading = true;

  bool get _isOwnProfile => widget.publicUsername == null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final repo = ref.read(repositoryProvider);
      final target = widget.publicUsername ?? ref.read(authProvider).user?.username;
      if (target != null && target.isNotEmpty) {
        final prof = await repo.fetchPublicProfile(target);
        if (mounted) setState(() => _publicProfile = prof);
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openEditProfile(NeyhraUser user) async {
    final nameCtrl = TextEditingController(text: user.name);
    final bioCtrl = TextEditingController(text: user.bio);
    String pfp = user.pfp;
    String banner = user.banner;
    final presets = await ref.read(repositoryProvider).fetchMediaPresets();

    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: NeyhraColors.bgElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(NeyhraColors.rMd)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('EDIT PROFIL', style: NeyhraThemeBuilder.displayStyle(fontSize: 20)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.face_rounded, size: 17),
                      label: const Text('Ganti PFP (GIF/Img)'),
                      onPressed: () async {
                        final res = await showMediaPickerModal(
                          context: ctx,
                          title: 'GANTI FOTO PROFIL',
                          isBanner: false,
                          presets: presets.avatars,
                        );
                        if (res != null) setModalState(() => pfp = res);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.panorama_outlined, size: 17),
                      label: const Text('Ganti Banner'),
                      onPressed: () async {
                        final res = await showMediaPickerModal(
                          context: ctx,
                          title: 'GANTI BANNER',
                          isBanner: true,
                          presets: presets.banners,
                        );
                        if (res != null) setModalState(() => banner = res);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Tampilan')),
              const SizedBox(height: 10),
              TextField(controller: bioCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Bio')),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () async {
                  await ref.read(authProvider.notifier).updateProfile({
                    'name': nameCtrl.text.trim(),
                    'bio': bioCtrl.text.trim(),
                    'pfp': pfp,
                    'banner': banner,
                  });
                  if (ctx.mounted) Navigator.pop(ctx);
                  _load();
                },
                child: const Text('Simpan Perubahan'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final accent = Theme.of(context).colorScheme.primary;
    final p = _publicProfile;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isOwnProfile ? 'Profil Saya' : '@${widget.publicUsername}'),
        actions: [
          if (_isOwnProfile && auth.user != null) ...[
            IconButton(
              tooltip: 'Edit Profil',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _openEditProfile(auth.user!),
            ),
            IconButton(
              tooltip: 'Pengaturan',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => context.push('/settings'),
            ),
          ],
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : p == null
              ? const Center(child: Text('Profil tidak ditemukan.'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 32),
                    children: [
                      // Banner (mendukung GIF animasi via CachedNetworkImage)
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            height: 156,
                            width: double.infinity,
                            color: NeyhraColors.surface2,
                            child: p.bannerUrl.isNotEmpty
                                ? CachedNetworkImage(imageUrl: p.bannerUrl, fit: BoxFit.cover)
                                : null,
                          ),
                          Positioned(
                            left: 16,
                            bottom: -36,
                            child: Container(
                              width: 82,
                              height: 82,
                              decoration: BoxDecoration(
                                color: NeyhraColors.surface,
                                borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                                border: Border.all(color: accent, width: 2),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: p.pfpUrl.isNotEmpty
                                  ? CachedNetworkImage(imageUrl: p.pfpUrl, fit: BoxFit.cover)
                                  : const Icon(Icons.person, size: 36),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 44),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(p.name, style: NeyhraThemeBuilder.displayStyle(fontSize: 24)),
                                ),
                                const SizedBox(width: 10),
                                RankBadge(level: p.level, showTitle: true),
                              ],
                            ),
                            Text('@${p.username} · Level ${p.level}',
                                style: const TextStyle(color: NeyhraColors.muted, fontSize: 13)),
                            if (p.bio.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(p.bio, style: const TextStyle(fontSize: 13.5, height: 1.45)),
                            ],
                            const SizedBox(height: 14),
                            // XP Progress Bar
                            Builder(builder: (_) {
                              final lp = NeyhraRankSystem.fromXp(p.xp);
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  LinearProgressIndicator(
                                    value: lp.progress,
                                    minHeight: 6,
                                    borderRadius: BorderRadius.circular(NeyhraColors.rXs),
                                    backgroundColor: NeyhraColors.surface2,
                                    color: accent,
                                  ),
                                  const SizedBox(height: 4),
                                  Text('${lp.xpIntoLevel} / ${lp.xpPerLevel} XP menuju Level ${lp.level + 1}',
                                      style: const TextStyle(fontSize: 11.5, color: NeyhraColors.muted)),
                                ],
                              );
                            }),
                            const SizedBox(height: 16),

                            // Statistik Baca (selalu tampil meski riwayat baca disembunyikan!)
                            Text('STATISTIK BACA', style: NeyhraThemeBuilder.displayStyle(fontSize: 17)),
                            const SizedBox(height: 8),
                            GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              childAspectRatio: 2.5,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                              children: [
                                _StatBox(label: 'Chapter Dibaca', value: '${p.totalChapters}', accent: accent),
                                _StatBox(label: 'Judul Komik', value: '${p.totalSeries}', accent: accent),
                                _StatBox(label: 'Komentar', value: '${p.totalComments}', accent: accent),
                                _StatBox(label: 'Ulasan', value: '${p.totalReviews}', accent: accent),
                              ],
                            ),

                            const SizedBox(height: 18),
                            Text('RIWAYAT BACA', style: NeyhraThemeBuilder.displayStyle(fontSize: 17)),
                            const SizedBox(height: 8),
                            if (!p.publicHistory)
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: NeyhraColors.surface,
                                  borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                                  border: Border.all(color: NeyhraColors.line),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.visibility_off_outlined, color: NeyhraColors.muted, size: 18),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Daftar riwayat baca disembunyikan oleh pengguna. Statistik total tetap ditampilkan.',
                                        style: TextStyle(color: NeyhraColors.muted, fontSize: 12.5),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else if (p.recentHistory.isEmpty)
                              const Text('Belum ada riwayat baca terbaru.',
                                  style: TextStyle(color: NeyhraColors.muted))
                            else
                              ...p.recentHistory.take(8).map((h) => ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    title: Text((h['title'] ?? h['slug'] ?? '').toString()),
                                    subtitle: Text('Chapter ${h['chapter'] ?? '-'}',
                                        style: TextStyle(color: accent, fontSize: 12)),
                                  )),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;
  const _StatBox({required this.label, required this.value, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: NeyhraColors.surface,
        borderRadius: BorderRadius.circular(NeyhraColors.rSm),
        border: Border.all(color: NeyhraColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(value, style: NeyhraThemeBuilder.displayStyle(fontSize: 20, color: accent)),
          Text(label, style: const TextStyle(fontSize: 11.5, color: NeyhraColors.muted)),
        ],
      ),
    );
  }
}
