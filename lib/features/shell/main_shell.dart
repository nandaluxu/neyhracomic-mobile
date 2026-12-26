import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/neyhra_theme.dart';
import '../../shared/widgets/nc_logo.dart';
import '../../state/providers.dart';
import '../community/community_screen.dart';
import '../genre/genre_screen.dart';
import '../home/home_screen.dart';
import '../library/library_screen.dart';
import '../series/series_screen.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _index = 0;

  static const _pages = [
    HomeScreen(),
    SeriesScreen(),
    LibraryScreen(),
    CommunityScreen(),
    GenreScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: Row(
          children: [
            const NcLogo(size: 30),
            const SizedBox(width: 10),
            Text('NEYHRA', style: NeyhraThemeBuilder.displayStyle(fontSize: 20)),
            Text('COMIC', style: NeyhraThemeBuilder.displayStyle(fontSize: 20, color: accent)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Leaderboard',
            icon: const Icon(Icons.emoji_events_outlined),
            onPressed: () {
              HapticFeedback.selectionClick();
              context.push('/leaderboard');
            },
          ),
          IconButton(
            tooltip: 'Cari Komik',
            icon: const Icon(Icons.search_rounded),
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _index = 1);
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12, left: 4),
            child: InkWell(
              borderRadius: BorderRadius.circular(NeyhraColors.rSm),
              onTap: () {
                HapticFeedback.selectionClick();
                if (auth.isAuthenticated) {
                  context.push('/profile');
                } else {
                  context.push('/login');
                }
              },
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: NeyhraColors.surface2,
                  borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                  border: Border.all(color: accent.withOpacity(0.6)),
                ),
                clipBehavior: Clip.antiAlias,
                child: auth.user != null && auth.user!.pfpUrl.isNotEmpty
                    ? CachedNetworkImage(imageUrl: auth.user!.pfpUrl, fit: BoxFit.cover)
                    : Icon(Icons.person_outline_rounded, size: 19, color: accent),
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: NeyhraColors.bgElevated,
          border: Border(top: BorderSide(color: NeyhraColors.line)),
        ),
        child: NavigationBar(
          height: 64,
          backgroundColor: NeyhraColors.bgElevated,
          indicatorColor: accent.withOpacity(0.16),
          indicatorShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(NeyhraColors.rSm),
          ),
          selectedIndex: _index,
          onDestinationSelected: (i) {
            HapticFeedback.selectionClick();
            setState(() => _index = i);
          },
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Beranda'),
            NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view_rounded), label: 'Series'),
            NavigationDestination(icon: Icon(Icons.bookmark_border_rounded), selectedIcon: Icon(Icons.bookmark_rounded), label: 'Library'),
            NavigationDestination(icon: Icon(Icons.forum_outlined), selectedIcon: Icon(Icons.forum_rounded), label: 'Community'),
            NavigationDestination(icon: Icon(Icons.category_outlined), selectedIcon: Icon(Icons.category_rounded), label: 'Genre'),
          ],
        ),
      ),
    );
  }
}
