import 'package:flutter/material.dart';
import 'package:elibra_app/core/theme/app_palette.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends ChangeNotifier {
  static const _themeKey = 'elibra_theme_id';
  static const _darkKey = 'elibra_dark_mode';

  AppThemeId _id = AppThemeId.forest;
  bool _isDark = false;

  AppThemeId get id => _id;
  bool get isDark => _isDark || _id == AppThemeId.midnight;
  AppPalette get palette => AppPalette.of(_id, dark: isDark);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_themeKey);
    if (raw != null) {
      for (final value in AppThemeId.values) {
        if (value.name == raw) {
          _id = value;
          break;
        }
      }
    }
    _isDark = prefs.getBool(_darkKey) ?? (_id == AppThemeId.midnight);
    notifyListeners();
  }

  Future<void> setTheme(AppThemeId id) async {
    if (_id == id) return;
    _id = id;
    if (id == AppThemeId.midnight) {
      _isDark = true;
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, id.name);
    await prefs.setBool(_darkKey, _isDark);
  }

  Future<void> setDarkMode(bool dark) async {
    if (id == AppThemeId.midnight) {
      // Midnight stays dark; ignore turning off.
      if (!dark) return;
      _isDark = true;
    } else {
      if (_isDark == dark) return;
      _isDark = dark;
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkKey, _isDark);
  }

  Future<void> toggleDarkMode() => setDarkMode(!isDark);
}

class ThemeScope extends InheritedNotifier<ThemeController> {
  const ThemeScope({
    super.key,
    required ThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static ThemeController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ThemeScope>();
    assert(scope != null, 'ThemeScope not found');
    return scope!.notifier!;
  }

  static ThemeController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<ThemeScope>();
    assert(scope != null, 'ThemeScope not found');
    return scope!.notifier!;
  }
}

extension PaletteX on BuildContext {
  AppPalette get palette => ThemeScope.of(this).palette;
}
