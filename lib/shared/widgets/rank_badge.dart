import 'package:flutter/material.dart';
import '../../core/theme/neyhra_theme.dart';
import '../../core/utils/ranks.dart';

class RankBadge extends StatelessWidget {
  final int level;
  final bool showTitle;

  const RankBadge({super.key, required this.level, this.showTitle = false});

  @override
  Widget build(BuildContext context) {
    final rank = NeyhraRankSystem.rankForLevel(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        gradient: rank.mythic
            ? const LinearGradient(
                colors: [Color(0xFF09090B), Color(0xFF1C1012), Color(0xFF450A0A)],
              )
            : null,
        color: rank.mythic ? null : rank.color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(NeyhraColors.rXs),
        border: Border.all(color: rank.borderColor, width: rank.mythic ? 1.4 : 1.0),
      ),
      child: Text(
        showTitle ? 'RANK ${rank.id} · ${rank.title}' : 'RANK ${rank.id}',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          color: rank.color,
        ),
      ),
    );
  }
}
