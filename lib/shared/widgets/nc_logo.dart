import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/theme/theme_provider.dart';

/// Logo monogram flat NC khas NeyhraComic yang warnanya berubah 0ms mengikuti tema aksen aktif.
class NcLogo extends ConsumerWidget {
  final double size;
  const NcLogo({super.key, this.size = 32});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(accentThemeProvider);
    final c = theme.hex;
    final svg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">
  <rect x="4" y="4" width="56" height="56" rx="12" fill="$c"/>
  <rect x="9" y="9" width="46" height="46" rx="8" fill="none" stroke="#FAFAFA" stroke-width="1.5" stroke-opacity="0.35"/>
  <path d="M16 48 L20 16 H27.5 L24 48 Z" fill="#FAFAFA"/>
  <path d="M37.5 48 L41.5 16 H49 L45 48 Z" fill="#FAFAFA"/>
  <path d="M26.5 16 L38.5 48 H31.5 L20.5 16 Z" fill="#FAFAFA"/>
  <line x1="21" y1="31" x2="39" y2="35" stroke="$c" stroke-width="2.5"/>
</svg>
''';
    return SvgPicture.string(svg, width: size, height: size);
  }
}
