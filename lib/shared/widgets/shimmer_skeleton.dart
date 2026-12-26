import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/theme/neyhra_theme.dart';

class ComicGridSkeleton extends StatelessWidget {
  final int count;
  const ComicGridSkeleton({super.key, this.count = 6});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: NeyhraColors.surface,
      highlightColor: NeyhraColors.surface3,
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: count,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 0.60,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemBuilder: (_, __) => Container(
          decoration: BoxDecoration(
            color: NeyhraColors.surface2,
            borderRadius: BorderRadius.circular(NeyhraColors.rSm),
          ),
        ),
      ),
    );
  }
}
