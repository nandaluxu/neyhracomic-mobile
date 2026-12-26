import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/neyhra_theme.dart';
import '../../data/models/models.dart';

class ComicCard extends StatelessWidget {
  final ComicSummary comic;
  final VoidCallback onTap;
  final String heroTagPrefix;

  const ComicCard({
    super.key,
    required this.comic,
    required this.onTap,
    this.heroTagPrefix = 'comic',
  });

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(NeyhraColors.rSm),
      child: Container(
        decoration: BoxDecoration(
          color: NeyhraColors.surface,
          borderRadius: BorderRadius.circular(NeyhraColors.rSm),
          border: Border.all(color: NeyhraColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: '${heroTagPrefix}_${comic.slug}',
                    child: CachedNetworkImage(
                      imageUrl: comic.coverUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: NeyhraColors.surface2),
                      errorWidget: (_, __, ___) => Container(
                        color: NeyhraColors.surface2,
                        child: const Icon(Icons.broken_image_outlined, color: NeyhraColors.muted),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: NeyhraColors.base.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(NeyhraColors.rXs),
                        border: Border.all(color: NeyhraColors.lineStrong),
                      ),
                      child: Text(
                        comic.type.toUpperCase(),
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: accent,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                  if (comic.nsfw)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: NeyhraColors.danger,
                          borderRadius: BorderRadius.circular(NeyhraColors.rXs),
                        ),
                        child: const Text(
                          '18+',
                          style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    comic.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                      color: NeyhraColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          comic.latestChapter.isNotEmpty
                              ? 'Ch. ${comic.latestChapter}'
                              : '${comic.chaptersCount} Ch',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: accent,
                          ),
                        ),
                      ),
                      if (comic.rating > 0) ...[
                        const Icon(Icons.star_rounded, size: 13, color: NeyhraColors.warn),
                        const SizedBox(width: 2),
                        Text(
                          comic.rating.toStringAsFixed(1),
                          style: const TextStyle(fontSize: 11, color: NeyhraColors.muted),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
