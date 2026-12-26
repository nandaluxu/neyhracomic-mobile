import 'package:flutter/material.dart';

class NeyhraRank {
  final String id;
  final int minLv;
  final Color color;
  final Color borderColor;
  final String title;
  final bool mythic;

  const NeyhraRank({
    required this.id,
    required this.minLv,
    required this.color,
    required this.borderColor,
    required this.title,
    this.mythic = false,
  });
}

class LevelProgress {
  final int level;
  final int xpIntoLevel;
  final int xpPerLevel;
  final double progress;
  final NeyhraRank rank;

  const LevelProgress({
    required this.level,
    required this.xpIntoLevel,
    required this.xpPerLevel,
    required this.progress,
    required this.rank,
  });
}

class NeyhraRankSystem {
  static const int xpBase = 100;
  static const int xpStep = 25;

  static const List<NeyhraRank> ranks = [
    NeyhraRank(id: 'F', minLv: 1, color: Color(0xFF788294), borderColor: Color(0xFF788294), title: 'Awakened'),
    NeyhraRank(id: 'F+', minLv: 10, color: Color(0xFF8A95A8), borderColor: Color(0xFF8A95A8), title: 'Initiate'),
    NeyhraRank(id: 'E', minLv: 20, color: Color(0xFF94A3B8), borderColor: Color(0xFF94A3B8), title: 'Novice'),
    NeyhraRank(id: 'E+', minLv: 35, color: Color(0xFFA3B8CC), borderColor: Color(0xFFA3B8CC), title: 'Scout'),
    NeyhraRank(id: 'D', minLv: 50, color: Color(0xFF34D399), borderColor: Color(0xFF34D399), title: 'Tracker'),
    NeyhraRank(id: 'D+', minLv: 75, color: Color(0xFF10B981), borderColor: Color(0xFF10B981), title: 'Ranger'),
    NeyhraRank(id: 'C-', minLv: 100, color: Color(0xFF38BDF8), borderColor: Color(0xFF38BDF8), title: 'Seeker'),
    NeyhraRank(id: 'C', minLv: 140, color: Color(0xFF0EA5E9), borderColor: Color(0xFF0EA5E9), title: 'Vanguard'),
    NeyhraRank(id: 'C+', minLv: 180, color: Color(0xFF3B82F6), borderColor: Color(0xFF3B82F6), title: 'Striker'),
    NeyhraRank(id: 'B-', minLv: 230, color: Color(0xFF818CF8), borderColor: Color(0xFF818CF8), title: 'Sentinel'),
    NeyhraRank(id: 'B', minLv: 290, color: Color(0xFFA78BFA), borderColor: Color(0xFFA78BFA), title: 'Warden'),
    NeyhraRank(id: 'B+', minLv: 350, color: Color(0xFFC084FC), borderColor: Color(0xFFC084FC), title: 'Commander'),
    NeyhraRank(id: 'A-', minLv: 420, color: Color(0xFFE879F9), borderColor: Color(0xFFE879F9), title: 'Champion'),
    NeyhraRank(id: 'A', minLv: 500, color: Color(0xFFF472B6), borderColor: Color(0xFFF472B6), title: 'Master'),
    NeyhraRank(id: 'A+', minLv: 600, color: Color(0xFFFB7185), borderColor: Color(0xFFFB7185), title: 'Grandmaster'),
    NeyhraRank(id: 'S', minLv: 700, color: Color(0xFFFB923C), borderColor: Color(0xFFFB923C), title: 'Heroic'),
    NeyhraRank(id: 'S+', minLv: 850, color: Color(0xFFF97316), borderColor: Color(0xFFF97316), title: 'Legend'),
    NeyhraRank(id: 'SS', minLv: 1000, color: Color(0xFFFBBF24), borderColor: Color(0xFFFBBF24), title: 'Sovereign'),
    NeyhraRank(id: 'SS+', minLv: 1150, color: Color(0xFFF59E0B), borderColor: Color(0xFFF59E0B), title: 'Emperor'),
    NeyhraRank(id: 'SSS', minLv: 1300, color: Color(0xFFB8E836), borderColor: Color(0xFFB8E836), title: 'Transcendent'),
    NeyhraRank(id: 'EX', minLv: 1500, color: Color(0xFFF4F4F5), borderColor: Color(0xFFDC2626), title: 'Monarch EX', mythic: true),
  ];

  static int computeXp({
    required int totalChapters,
    required int totalSeries,
    int totalComments = 0,
    int totalReviews = 0,
    int totalChat = 0,
  }) {
    return (totalChapters * 12) +
        (totalSeries * 25) +
        (totalComments * 18) +
        (totalReviews * 35) +
        (totalChat * 4);
  }

  static NeyhraRank rankForLevel(int level) {
    NeyhraRank matched = ranks.first;
    for (final r in ranks) {
      if (level >= r.minLv) matched = r;
    }
    return matched;
  }

  static LevelProgress fromXp(int totalXp) {
    int rem = totalXp < 0 ? 0 : totalXp;
    int lv = 1;
    int need = xpBase;
    while (rem >= need && lv < 9999) {
      rem -= need;
      lv += 1;
      need = xpBase + (lv - 1) * xpStep;
    }
    return LevelProgress(
      level: lv,
      xpIntoLevel: rem,
      xpPerLevel: need,
      progress: (rem / (need == 0 ? 1 : need)).clamp(0.0, 1.0),
      rank: rankForLevel(lv),
    );
  }
}
