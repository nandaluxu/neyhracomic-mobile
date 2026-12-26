import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/services/rust_bridge_service.dart';
import '../core/theme/theme_provider.dart';
import '../data/models/models.dart';
import '../data/repositories/neyhra_repository.dart';

final rustBridgeProvider = Provider<RustBridgeService>((ref) => RustBridgeService.instance);

final repositoryProvider = Provider<NeyhraRepository>((ref) {
  return NeyhraRepository(ref.watch(rustBridgeProvider));
});

class AuthState {
  final NeyhraUser? user;
  final bool loading;
  final String? error;

  const AuthState({this.user, this.loading = false, this.error});

  bool get isAuthenticated => user != null;
}

class AuthNotifier extends StateNotifier<AuthState> {
  final NeyhraRepository _repo;

  AuthNotifier(this._repo) : super(const AuthState(loading: true)) {
    restoreSession();
  }

  Future<void> restoreSession() async {
    state = const AuthState(loading: true);
    try {
      final user = await _repo.fetchMe();
      state = AuthState(user: user, loading: false);
    } catch (_) {
      state = const AuthState(user: null, loading: false);
    }
  }

  Future<NeyhraUser> login(String username, String password) async {
    state = AuthState(user: state.user, loading: true);
    try {
      final u = await _repo.login(username, password);
      state = AuthState(user: u, loading: false);
      return u;
    } catch (e) {
      state = AuthState(user: null, loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<NeyhraUser> register(String username, String password) async {
    state = AuthState(user: state.user, loading: true);
    try {
      final u = await _repo.register(username, password);
      state = AuthState(user: u, loading: false);
      return u;
    } catch (e) {
      state = AuthState(user: null, loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<NeyhraUser> updateProfile(Map<String, dynamic> patch) async {
    final u = await _repo.updateProfile(patch);
    state = AuthState(user: u, loading: false);
    return u;
  }

  Future<void> logout() async {
    await _repo.logout();
    state = const AuthState(user: null, loading: false);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(repositoryProvider));
});

class NsfwModeNotifier extends StateNotifier<bool> {
  final Ref _ref;

  NsfwModeNotifier(this._ref)
      : super(_ref.read(sharedPrefsProvider).getBool(kNsfwKey) ?? false);

  void toggle(bool value) {
    HapticFeedback.lightImpact();
    state = value;
    _ref.read(sharedPrefsProvider).setBool(kNsfwKey, value);
    _ref.read(rustBridgeProvider).setNsfwMode(value);
  }
}

final nsfwModeProvider = StateNotifierProvider<NsfwModeNotifier, bool>((ref) {
  return NsfwModeNotifier(ref);
});

final homeDataProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  ref.watch(nsfwModeProvider);
  return ref.watch(repositoryProvider).fetchHome();
});

final allSeriesProvider = FutureProvider<List<ComicSummary>>((ref) async {
  ref.watch(nsfwModeProvider);
  return ref.watch(repositoryProvider).fetchAllSeries();
});

final genreDirectoryProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  ref.watch(nsfwModeProvider);
  return ref.watch(repositoryProvider).fetchGenreDirectory();
});

final libraryProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final auth = ref.watch(authProvider);
  if (!auth.isAuthenticated) return const {'library': {}};
  return ref.watch(repositoryProvider).fetchLibrary();
});
