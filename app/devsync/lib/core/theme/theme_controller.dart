import 'package:devsync/core/database/cache.dart';
import 'package:flutter/material.dart';

// App-wide theme mode controller persisted via CacheHelper.
class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController._() : super(ThemeMode.light);

  static final ThemeController instance = ThemeController._();

  static const _cacheKey = 'app_theme_mode';

  bool get isDark => value == ThemeMode.dark;

  void load() {
    try {
      final saved = CacheHelper.getDataString(key: _cacheKey);
      if (saved == 'dark') {
        value = ThemeMode.dark;
      } else if (saved == 'light') {
        value = ThemeMode.light;
      }
    } catch (_) {}
  }

  Future<void> setMode(ThemeMode mode) async {
    if (value == mode) return;
    value = mode;
    try {
      await CacheHelper.saveData(
        key: _cacheKey,
        value: mode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (_) {}
  }

  Future<void> toggle() => setMode(isDark ? ThemeMode.light : ThemeMode.dark);
}
