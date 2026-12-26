import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/theme/neyhra_theme.dart';
import 'core/theme/theme_provider.dart';
import 'data/models/models.dart';
import 'features/auth/login_screen.dart';
import 'features/detail/detail_screen.dart';
import 'features/leaderboard/leaderboard_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/reader/reader_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/shell/main_shell.dart';

final _router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (_, __) => const MainShell()),
    GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
    GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
    GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
    GoRoute(
      path: '/u/:username',
      builder: (_, state) => ProfileScreen(publicUsername: state.pathParameters['username']),
    ),
    GoRoute(path: '/leaderboard', builder: (_, __) => const LeaderboardScreen()),
    GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
    GoRoute(
      path: '/detail/:slug',
      builder: (_, state) => DetailScreen(
        slug: state.pathParameters['slug']!,
        initialSummary: state.extra is ComicSummary ? state.extra as ComicSummary : null,
      ),
    ),
    GoRoute(
      path: '/reader/:slug/:chapter',
      builder: (_, state) => ReaderScreen(
        slug: state.pathParameters['slug']!,
        chapter: state.pathParameters['chapter']!,
      ),
    ),
  ],
);

class NeyhraComicApp extends ConsumerWidget {
  const NeyhraComicApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accentTheme = ref.watch(accentThemeProvider);
    return MaterialApp.router(
      title: 'NeyhraComic',
      debugShowCheckedModeBanner: false,
      theme: NeyhraThemeBuilder.build(accentTheme),
      routerConfig: _router,
    );
  }
}
