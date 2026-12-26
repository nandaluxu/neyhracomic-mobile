import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'neyhra_theme.dart';

const String kThemeStorageKey = 'neyhra_accent_theme';

final sharedPrefsProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPrefsProvider must be overridden in main()');
});

class AccentThemeNotifier extends StateNotifier<NeyhraAccentTheme> {
  final SharedPreferences _prefs;

  AccentThemeNotifier(this._prefs)
      : super(NeyhraColors.byId(_prefs.getString(kThemeStorageKey)));

  void setTheme(String themeId) {
    final next = NeyhraColors.byId(themeId);
    if (next.id == state.id) return;
    HapticFeedback.selectionClick();
    state = next;
    _prefs.setString(kThemeStorageKey, next.id);
  }
}

final accentThemeProvider =
    StateNotifierProvider<AccentThemeNotifier, NeyhraAccentTheme>((ref) {
  final prefs = ref.watch(sharedPrefsProvider);
  return AccentThemeNotifier(prefs);
});
