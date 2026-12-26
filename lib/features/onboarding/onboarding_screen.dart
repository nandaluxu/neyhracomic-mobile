import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/neyhra_theme.dart';
import '../../core/theme/theme_provider.dart';
import '../../core/utils/url_helper.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/media_picker_modal.dart';
import '../../shared/widgets/nc_logo.dart';
import '../../state/providers.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0; // 0: Profil, 1: Selera, 2: Tema, 3: Selesai
  bool _saving = false;
  String? _error;

  final _nameCtrl = TextEditingController();
  String _pfp = '';
  String _banner = '';
  final Set<String> _selectedGenres = {};
  List<MediaPresetItem> _avatarPresets = [];
  List<MediaPresetItem> _bannerPresets = [];

  static const List<String> _defaultGenres = [
    'Action', 'Fantasy', 'Romance', 'Adventure', 'Comedy', 'Drama',
    'Isekai', 'Martial Arts', 'Mystery', 'Sci-Fi', 'Slice of Life',
    'Supernatural', 'Horror', 'Psychological', 'School Life', 'Sports',
  ];

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    if (user != null) {
      _nameCtrl.text = user.name;
      _pfp = user.pfp;
      _banner = user.banner;
      _selectedGenres.addAll(user.genres);
    }
    _loadPresets();
  }

  Future<void> _loadPresets() async {
    try {
      final res = await ref.read(repositoryProvider).fetchMediaPresets();
      if (!mounted) return;
      setState(() {
        _avatarPresets = res.avatars;
        _bannerPresets = res.banners;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Widget _previewImage(String raw, {BoxFit fit = BoxFit.cover}) {
    if (raw.isEmpty) {
      return Container(
        color: NeyhraColors.surface2,
        child: const Icon(Icons.add_photo_alternate_outlined, color: NeyhraColors.muted),
      );
    }
    if (raw.startsWith('data:image/')) {
      final idx = raw.indexOf('base64,');
      if (idx != -1) {
        final bytes = base64Decode(raw.substring(idx + 7));
        return Image.memory(bytes, fit: fit);
      }
    }
    return CachedNetworkImage(imageUrl: normalizeNeyhraUrl(raw), fit: fit);
  }

  Future<void> _nextStep() async {
    setState(() => _error = null);
    if (_step == 0) {
      if (_nameCtrl.text.trim().isEmpty) {
        setState(() => _error = 'Nama tampilan wajib diisi.');
        return;
      }
      if (_pfp.isEmpty || _banner.isEmpty) {
        setState(() => _error = 'Foto profil (PFP) dan Banner wajib dipilih terlebih dahulu.');
        return;
      }
      HapticFeedback.selectionClick();
      setState(() => _step = 1);
      return;
    }

    if (_step == 1) {
      if (_selectedGenres.length < 3) {
        setState(() => _error = 'Pilih minimal 3 genre favoritmu.');
        return;
      }
      HapticFeedback.selectionClick();
      setState(() => _step = 2);
      return;
    }

    if (_step == 2) {
      setState(() => _saving = true);
      try {
        final theme = ref.read(accentThemeProvider);
        await ref.read(authProvider.notifier).updateProfile({
          'name': _nameCtrl.text.trim(),
          'pfp': _pfp,
          'banner': _banner,
          'genres': _selectedGenres.toList(),
          'color': theme.hex,
          'onboarding_done': true,
        });
        HapticFeedback.mediumImpact();
        if (mounted) setState(() => _step = 3);
      } catch (e) {
        setState(() => _error = e.toString());
      } finally {
        if (mounted) setState(() => _saving = false);
      }
      return;
    }

    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final accentTheme = ref.watch(accentThemeProvider);
    final accent = accentTheme.accent;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const NcLogo(size: 26),
            const SizedBox(width: 10),
            Text('ONBOARDING (${_step + 1}/4)', style: NeyhraThemeBuilder.displayStyle(fontSize: 18)),
          ],
        ),
      ),
      body: Column(
        children: [
          LinearProgressIndicator(
            value: (_step + 1) / 4,
            minHeight: 3,
            backgroundColor: NeyhraColors.surface2,
            color: accent,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: _buildStepBody(accentTheme),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              child: Text(_error!, style: const TextStyle(color: NeyhraColors.danger, fontSize: 12.5)),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
              child: Row(
                children: [
                  if (_step > 0 && _step < 3) ...[
                    OutlinedButton(
                      onPressed: _saving ? null : () => setState(() => _step--),
                      child: const Text('Kembali'),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _saving ? null : _nextStep,
                      child: _saving
                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(_step == 2
                              ? 'Simpan & Selesaikan'
                              : _step == 3
                                  ? 'Mulai Baca Komik'
                                  : 'Lanjut'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepBody(NeyhraAccentTheme accentTheme) {
    final accent = accentTheme.accent;

    if (_step == 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('1. IDENTITAS PROFIL', style: NeyhraThemeBuilder.displayStyle(fontSize: 22)),
          const SizedBox(height: 6),
          const Text(
            'Lengkapi Nama, Foto Profil (PFP), dan Banner wajib. Mendukung gambar & GIF animasi.',
            style: TextStyle(color: NeyhraColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          // Banner Picker
          GestureDetector(
            onTap: () async {
              final res = await showMediaPickerModal(
                context: context,
                title: 'PILIH BANNER',
                isBanner: true,
                presets: _bannerPresets,
              );
              if (res != null) setState(() => _banner = res);
            },
            child: Container(
              height: 120,
              width: double.infinity,
              decoration: BoxDecoration(
                color: NeyhraColors.surface2,
                borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                border: Border.all(color: _banner.isNotEmpty ? accent : NeyhraColors.lineStrong),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _previewImage(_banner),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: NeyhraColors.base.withOpacity(0.82),
                        borderRadius: BorderRadius.circular(NeyhraColors.rXs),
                      ),
                      child: const Text('Pilih Banner *', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          // PFP Picker + Name
          Row(
            children: [
              GestureDetector(
                onTap: () async {
                  final res = await showMediaPickerModal(
                    context: context,
                    title: 'PILIH FOTO PROFIL',
                    isBanner: false,
                    presets: _avatarPresets,
                  );
                  if (res != null) setState(() => _pfp = res);
                },
                child: Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    color: NeyhraColors.surface2,
                    borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                    border: Border.all(color: _pfp.isNotEmpty ? accent : NeyhraColors.lineStrong, width: 1.5),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _previewImage(_pfp),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: TextField(
                  controller: _nameCtrl,
                  maxLength: 28,
                  decoration: const InputDecoration(
                    labelText: 'Nama Tampilan *',
                    hintText: 'Masukkan nama panggilanmu',
                    counterText: '',
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    if (_step == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('2. SELERA GENRE', style: NeyhraThemeBuilder.displayStyle(fontSize: 22)),
          const SizedBox(height: 6),
          Text(
            'Pilih minimal 3 genre favoritmu (${_selectedGenres.length}/3 terpilih).',
            style: const TextStyle(color: NeyhraColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _defaultGenres.map((g) {
              final selected = _selectedGenres.contains(g);
              return FilterChip(
                label: Text(g),
                selected: selected,
                selectedColor: accent.withOpacity(0.22),
                checkmarkColor: accent,
                side: BorderSide(color: selected ? accent : NeyhraColors.line),
                onSelected: (v) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    if (v) {
                      _selectedGenres.add(g);
                    } else {
                      _selectedGenres.remove(g);
                    }
                  });
                },
              );
            }).toList(),
          ),
        ],
      );
    }

    if (_step == 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('3. TEMA WARNA AKSEN', style: NeyhraThemeBuilder.displayStyle(fontSize: 22)),
          const SizedBox(height: 6),
          const Text(
            'Tersimpan lokal di perangkat. Ganti warna langsung aktif 0ms termasuk ikon NC di header.',
            style: TextStyle(color: NeyhraColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          ...NeyhraColors.accentThemes.map((t) {
            final active = t.id == accentTheme.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: () => ref.read(accentThemeProvider.notifier).setTheme(t.id),
                borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: active ? t.accent.withOpacity(0.14) : NeyhraColors.surface,
                    borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                    border: Border.all(color: active ? t.accent : NeyhraColors.line, width: active ? 1.5 : 1),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: t.accent,
                          borderRadius: BorderRadius.circular(NeyhraColors.rXs),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                            Text(t.desc, style: const TextStyle(color: NeyhraColors.muted, fontSize: 12)),
                          ],
                        ),
                      ),
                      if (active) Icon(Icons.check_circle_rounded, color: t.accent),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      );
    }

    // Step 3: Selesai (Kartu Sambutan)
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: NeyhraColors.surface,
        borderRadius: BorderRadius.circular(NeyhraColors.rMd),
        border: Border.all(color: accent, width: 1.4),
      ),
      child: Column(
        children: [
          const NcLogo(size: 56),
          const SizedBox(height: 14),
          Text('SELAMAT DATANG, ${_nameCtrl.text.trim().toUpperCase()}!',
              textAlign: TextAlign.center,
              style: NeyhraThemeBuilder.displayStyle(fontSize: 24, color: accent)),
          const SizedBox(height: 8),
          const Text(
            'Profil, selera baca, dan tema aksen favoritmu sudah siap. Nikmati baca komik mulus dengan prefetch halaman dari Rust Core.',
            textAlign: TextAlign.center,
            style: TextStyle(color: NeyhraColors.muted, fontSize: 13.5, height: 1.5),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: _selectedGenres
                .map((g) => Chip(label: Text(g), visualDensity: VisualDensity.compact))
                .toList(),
          ),
        ],
      ),
    );
  }
}
