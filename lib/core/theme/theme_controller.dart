import 'package:flutter/material.dart';
import 'package:elibra_app/core/theme/app_palette.dart';

class ThemeController extends ChangeNotifier {
  AppThemeId _id = AppThemeId.forest;

  AppThemeId get id => _id;
  AppPalette get palette => AppPalette.of(_id);

  void setTheme(AppThemeId id) {
    if (_id == id) return;
    _id = id;
    notifyListeners();
  }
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
