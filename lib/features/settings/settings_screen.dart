import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/rust_bridge_service.dart';
import '../../core/theme/neyhra_theme.dart';
import '../../core/theme/theme_provider.dart';
import '../../core/utils/url_helper.dart';
import '../../state/providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  int _cacheLimitMb = 300;
  String _cacheSummaryText = 'Memuat statistik cache...';

  @override
  void initState() {
    super.initState();
    _cacheLimitMb = ref.read(sharedPrefsProvider).getInt(kCacheLimitKey) ?? 300;
    _refreshCacheStats();
  }

  Future<void> _refreshCacheStats() async {
    try {
      final s = await ref.read(rustBridgeProvider).getCacheStats();
      if (mounted) {
        setState(() {
          _cacheSummaryText =
              'Cache Gambar: ${formatBytes(s.imageCacheBytes.toInt())} (${s.imageCacheCount} file)\n'
              'Offline Chapter: ${formatBytes(s.offlineBytes.toInt())} (${s.offlineChapterCount} chapter)';
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleHideHistory(bool hideHistory) async {
    final user = ref.read(authProvider).user;
    if (user == null) return;
    await ref.read(authProvider.notifier).updateProfile({
      'settings': {
        'privacy': {
          ...user.privacySettings.toJson(),
          'public_history': !hideHistory,
        },
      },
    });
  }

  @override
  Widget build(BuildContext context) {
    final accentTheme = ref.watch(accentThemeProvider);
    final nsfw = ref.watch(nsfwModeProvider);
    final auth = ref.watch(authProvider);
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(title: Text('PENGATURAN', style: NeyhraThemeBuilder.displayStyle(fontSize: 20))),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // 1. Tampilan / 7 Tema Warna Aksen
          _SectionTitle('1. TAMPILAN & TEMA WARNA AKSEN'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: NeyhraColors.accentThemes.map((t) {
              final active = t.id == accentTheme.id;
              return InkWell(
                onTap: () => ref.read(accentThemeProvider.notifier).setTheme(t.id),
                borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: active ? t.accent.withOpacity(0.18) : NeyhraColors.surface,
                    borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                    border: Border.all(color: active ? t.accent : NeyhraColors.line, width: active ? 1.5 : 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: t.accent,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(t.name, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 20),
          // 2. Privasi & Konten (Sembunyikan Riwayat & Mode NSFW)
          _SectionTitle('2. PRIVASI & KONTEN'),
          const SizedBox(height: 8),
          SwitchListTile(
            tileColor: NeyhraColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(NeyhraColors.rSm),
              side: const BorderSide(color: NeyhraColors.line),
            ),
            title: const Text('Mode NSFW (18+)'),
            subtitle: const Text('Aktifkan katalog & sub-genre 18+ (X-Neyhra-Nsfw: 1)',
                style: TextStyle(fontSize: 12, color: NeyhraColors.muted)),
            value: nsfw,
            onChanged: (v) => ref.read(nsfwModeProvider.notifier).toggle(v),
          ),
          const SizedBox(height: 8),
          if (user != null)
            SwitchListTile(
              tileColor: NeyhraColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                side: const BorderSide(color: NeyhraColors.line),
              ),
              title: const Text('Sembunyikan Riwayat Baca Publik'),
              subtitle: const Text('Daftar riwayat disembunyikan di /u/:username, statistik baca tetap tampil.',
                  style: TextStyle(fontSize: 12, color: NeyhraColors.muted)),
              value: !user.privacySettings.publicHistory,
              onChanged: _toggleHideHistory,
            ),

          const SizedBox(height: 20),
          // 3. Pengaturan Baca & Selera Baca
          _SectionTitle('3. BACA & SELERA BACA'),
          const SizedBox(height: 8),
          ListTile(
            tileColor: NeyhraColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(NeyhraColors.rSm),
              side: const BorderSide(color: NeyhraColors.line),
            ),
            title: const Text('Mode Baca Default'),
            subtitle: Text('Webtoon Gulir Vertikal · Prefetch Rust Aktif',
                style: TextStyle(fontSize: 12, color: accentTheme.accent)),
          ),
          const SizedBox(height: 8),
          if (user != null)
            ListTile(
              tileColor: NeyhraColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                side: const BorderSide(color: NeyhraColors.line),
              ),
              title: const Text('Ubah Selera Genre (Onboarding)'),
              subtitle: Text(
                user.genres.isEmpty ? 'Belum dipilih' : user.genres.join(', '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: NeyhraColors.muted),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/onboarding'),
            ),

          const SizedBox(height: 20),
          // 4. Kelola Cache & Unduhan (Rust SQLite)
          _SectionTitle('4. KELOLA CACHE & UNDUHAN (RUST CORE)'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: NeyhraColors.surface,
              borderRadius: BorderRadius.circular(NeyhraColors.rSm),
              border: Border.all(color: NeyhraColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_cacheSummaryText, style: const TextStyle(fontSize: 12.5, height: 1.5)),
                const SizedBox(height: 10),
                Text('Batas Ukuran Disk Cache: $_cacheLimitMb MB',
                    style: const TextStyle(fontSize: 12, color: NeyhraColors.muted)),
                Slider(
                  value: _cacheLimitMb.toDouble(),
                  min: 100,
                  max: 1500,
                  divisions: 14,
                  activeColor: accentTheme.accent,
                  onChanged: (v) => setState(() => _cacheLimitMb = v.round()),
                  onChangeEnd: (v) async {
                    final mb = v.round();
                    await ref.read(sharedPrefsProvider).setInt(kCacheLimitKey, mb);
                    await ref.read(rustBridgeProvider).setCacheLimitMb(mb);
                    _refreshCacheStats();
                  },
                ),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.cleaning_services_outlined, size: 17),
                    label: const Text('Bersihkan Cache Gambar'),
                    onPressed: () async {
                      HapticFeedback.mediumImpact();
                      final freed = await ref.read(rustBridgeProvider).clearImageCache();
                      await _refreshCacheStats();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Berhasil membebaskan ${formatBytes(freed.toInt())}.')),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          // 5. Akun
          _SectionTitle('5. AKUN'),
          const SizedBox(height: 8),
          if (user != null)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: NeyhraColors.danger, foregroundColor: Colors.white),
              icon: const Icon(Icons.logout_rounded),
              label: Text('Keluar dari @${user.username}'),
              onPressed: () async {
                await ref.read(authProvider.notifier).logout();
                if (mounted) context.go('/');
              },
            )
          else
            ElevatedButton.icon(
              icon: const Icon(Icons.login_rounded),
              label: const Text('Masuk / Daftar Akun'),
              onPressed: () => context.push('/login'),
            ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text, style: NeyhraThemeBuilder.displayStyle(fontSize: 16, color: NeyhraColors.muted));
  }
}
