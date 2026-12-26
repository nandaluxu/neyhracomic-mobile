import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/neyhra_theme.dart';
import '../../data/models/models.dart';

/// Modal pemilih PFP / Banner wajib: Galeri Preset + Acak + Upload/Crop + Via URL.
Future<String?> showMediaPickerModal({
  required BuildContext context,
  required String title,
  required bool isBanner,
  required List<MediaPresetItem> presets,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: NeyhraColors.bgElevated,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(NeyhraColors.rMd)),
      side: BorderSide(color: NeyhraColors.lineStrong),
    ),
    builder: (ctx) => _MediaPickerSheet(
      title: title,
      isBanner: isBanner,
      presets: presets,
    ),
  );
}

class _MediaPickerSheet extends StatefulWidget {
  final String title;
  final bool isBanner;
  final List<MediaPresetItem> presets;

  const _MediaPickerSheet({
    required this.title,
    required this.isBanner,
    required this.presets,
  });

  @override
  State<_MediaPickerSheet> createState() => _MediaPickerSheetState();
}

class _MediaPickerSheetState extends State<_MediaPickerSheet> {
  final _urlCtrl = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndCrop() async {
    setState(() => _busy = true);
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 88);
      if (picked == null) return;

      final cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        aspectRatio: widget.isBanner
            ? const CropAspectRatio(ratioX: 16, ratioY: 6)
            : const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: widget.isBanner ? 'Crop Banner' : 'Crop Foto Profil',
            toolbarColor: NeyhraColors.bgElevated,
            toolbarWidgetColor: NeyhraColors.text,
            backgroundColor: NeyhraColors.base,
            lockAspectRatio: true,
          ),
        ],
      );
      final file = File(cropped?.path ?? picked.path);
      final bytes = await file.readAsBytes();
      final ext = file.path.toLowerCase().endsWith('.gif')
          ? 'gif'
          : (file.path.toLowerCase().endsWith('.png') ? 'png' : 'jpeg');
      final dataUri = 'data:image/$ext;base64,${base64Encode(bytes)}';
      if (mounted) Navigator.pop(context, dataUri);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _pickRandom() {
    if (widget.presets.isEmpty) return;
    HapticFeedback.lightImpact();
    final item = widget.presets[Random().nextInt(widget.presets.length)];
    Navigator.pop(context, item.url);
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(widget.title, style: NeyhraThemeBuilder.displayStyle(fontSize: 20)),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: widget.presets.isEmpty ? null : _pickRandom,
                icon: const Icon(Icons.shuffle_rounded, size: 16),
                label: const Text('Acak'),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _busy ? null : _pickAndCrop,
                icon: const Icon(Icons.upload_rounded, size: 16),
                label: Text(_busy ? '...' : 'Upload'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _urlCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Tempel URL gambar / GIF langsung (https://...)',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  final u = _urlCtrl.text.trim();
                  if (u.startsWith('http://') || u.startsWith('https://')) {
                    Navigator.pop(context, u);
                  }
                },
                child: const Text('Pakai'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Galeri Preset NeyhraComic (${widget.presets.length})',
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: NeyhraColors.muted),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 240,
            child: widget.presets.isEmpty
                ? const Center(
                    child: Text('Belum ada preset media dari server.', style: TextStyle(color: NeyhraColors.muted)),
                  )
                : GridView.builder(
                    itemCount: widget.presets.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: widget.isBanner ? 2 : 4,
                      childAspectRatio: widget.isBanner ? 2.4 : 1.0,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemBuilder: (_, i) {
                      final item = widget.presets[i];
                      return InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          Navigator.pop(context, item.url);
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                            border: Border.all(color: accent.withOpacity(0.45)),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: CachedNetworkImage(
                            imageUrl: item.fullUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(color: NeyhraColors.surface2),
                            errorWidget: (_, __, ___) => const Icon(Icons.image_not_supported_outlined),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
