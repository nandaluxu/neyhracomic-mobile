import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class NeyhraAccentTheme {
  final String id;
  final String name;
  final String desc;
  final Color accent;
  final Color hover;
  final Color ink;

  const NeyhraAccentTheme({
    required this.id,
    required this.name,
    required this.desc,
    required this.accent,
    required this.hover,
    required this.ink,
  });

  String get hex {
    final v = accent.value & 0xFFFFFF;
    return '#${v.toRadixString(16).padLeft(6, '0')}';
  }
}

class NeyhraColors {
  static const Color base = Color(0xFF0C0D10);
  static const Color bgElevated = Color(0xFF111318);
  static const Color surface = Color(0xFF15181E);
  static const Color surface2 = Color(0xFF1C2028);
  static const Color surface3 = Color(0xFF242934);
  static const Color line = Color(0x14FFFFFF);
  static const Color lineStrong = Color(0x29FFFFFF);
  static const Color text = Color(0xFFF2F4F0);
  static const Color muted = Color(0xFF8E95A3);
  static const Color muted2 = Color(0xFF626977);
  static const Color danger = Color(0xFFFF6B6B);
  static const Color warn = Color(0xFFFFC53D);

  static const double rXs = 3.0;
  static const double rSm = 6.0;
  static const double rMd = 8.0;
  static const double rLg = 10.0;

  static const List<NeyhraAccentTheme> accentThemes = [
    NeyhraAccentTheme(
      id: 'graphlime',
      name: 'GraphLime',
      desc: 'Hijau lime neon khas NeyhraComic',
      accent: Color(0xFFB8E836),
      hover: Color(0xFFC9F254),
      ink: Color(0xFF0C0D10),
    ),
    NeyhraAccentTheme(
      id: 'cybercyan',
      name: 'CyberCyan',
      desc: 'Biru cyan elektrik dingin & tajam',
      accent: Color(0xFF38BDF8),
      hover: Color(0xFF7DD3FC),
      ink: Color(0xFF06131A),
    ),
    NeyhraAccentTheme(
      id: 'crimson',
      name: 'Crimson',
      desc: 'Merah mawar berani & kontras tinggi',
      accent: Color(0xFFF43F5E),
      hover: Color(0xFFFB7185),
      ink: Color(0xFFFFFFFF),
    ),
    NeyhraAccentTheme(
      id: 'amethyst',
      name: 'Amethyst',
      desc: 'Ungu neon misterius bernuansa malam',
      accent: Color(0xFFA855F7),
      hover: Color(0xFFC084FC),
      ink: Color(0xFFFFFFFF),
    ),
    NeyhraAccentTheme(
      id: 'amber',
      name: 'Amber Gold',
      desc: 'Kuning emas hangat & elegan',
      accent: Color(0xFFF59E0B),
      hover: Color(0xFFFBBF24),
      ink: Color(0xFF0C0D10),
    ),
    NeyhraAccentTheme(
      id: 'sakura',
      name: 'Sakura',
      desc: 'Merah muda cerah bergaya anime',
      accent: Color(0xFFF472B6),
      hover: Color(0xFFF9A8D4),
      ink: Color(0xFF160912),
    ),
    NeyhraAccentTheme(
      id: 'emerald',
      name: 'Emerald',
      desc: 'Hijau zamrud segar & nyaman di mata',
      accent: Color(0xFF10B981),
      hover: Color(0xFF34D399),
      ink: Color(0xFF06140F),
    ),
  ];

  static NeyhraAccentTheme byId(String? id) {
    return accentThemes.firstWhere(
      (t) => t.id == id,
      orElse: () => accentThemes.first,
    );
  }
}

class NeyhraThemeBuilder {
  static TextStyle displayStyle({
    double fontSize = 22,
    Color color = NeyhraColors.text,
    double letterSpacing = 0.6,
  }) {
    return GoogleFonts.anton(
      fontSize: fontSize,
      color: color,
      letterSpacing: letterSpacing,
      height: 1.12,
    );
  }

  static ThemeData build(NeyhraAccentTheme accentTheme) {
    final baseTextTheme = GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).apply(
      bodyColor: NeyhraColors.text,
      displayColor: NeyhraColors.text,
    );

    final colorScheme = ColorScheme.dark(
      primary: accentTheme.accent,
      onPrimary: accentTheme.ink,
      secondary: accentTheme.hover,
      onSecondary: accentTheme.ink,
      surface: NeyhraColors.surface,
      onSurface: NeyhraColors.text,
      error: NeyhraColors.danger,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: NeyhraColors.base,
      colorScheme: colorScheme,
      textTheme: baseTextTheme,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: NeyhraColors.bgElevated,
        foregroundColor: NeyhraColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: NeyhraColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NeyhraColors.rSm),
          side: const BorderSide(color: NeyhraColors.line),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentTheme.accent,
          foregroundColor: accentTheme.ink,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(NeyhraColors.rSm),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: NeyhraColors.text,
          side: const BorderSide(color: NeyhraColors.lineStrong),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(NeyhraColors.rSm),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: NeyhraColors.surface2,
        hintStyle: const TextStyle(color: NeyhraColors.muted, fontSize: 13.5),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NeyhraColors.rSm),
          borderSide: const BorderSide(color: NeyhraColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NeyhraColors.rSm),
          borderSide: const BorderSide(color: NeyhraColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NeyhraColors.rSm),
          borderSide: BorderSide(color: accentTheme.accent, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: NeyhraColors.surface2,
        selectedColor: accentTheme.accent.withOpacity(0.18),
        side: const BorderSide(color: NeyhraColors.line),
        labelStyle: GoogleFonts.poppins(fontSize: 12, color: NeyhraColors.text),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NeyhraColors.rSm),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: NeyhraColors.line,
        thickness: 1,
        space: 1,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
