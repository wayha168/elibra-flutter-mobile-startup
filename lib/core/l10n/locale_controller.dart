import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage { en, km }

class LocaleController extends ChangeNotifier {
  LocaleController._();
  static final LocaleController instance = LocaleController._();

  static const _key = 'elibra_language';

  AppLanguage _language = AppLanguage.en;

  AppLanguage get language => _language;
  bool get isKhmer => _language == AppLanguage.km;
  Locale get locale =>
      isKhmer ? const Locale('km') : const Locale('en');

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == 'km') {
      _language = AppLanguage.km;
    } else {
      _language = AppLanguage.en;
    }
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage language) async {
    if (_language == language) return;
    _language = language;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, language.name);
  }

  Future<void> toggle() => setLanguage(
        isKhmer ? AppLanguage.en : AppLanguage.km,
      );
}

class LocaleScope extends InheritedNotifier<LocaleController> {
  const LocaleScope({
    super.key,
    required LocaleController controller,
    required super.child,
  }) : super(notifier: controller);

  static LocaleController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LocaleScope>();
    assert(scope != null, 'LocaleScope not found');
    return scope!.notifier!;
  }
}

extension LocaleX on BuildContext {
  LocaleController get localeController => LocaleScope.of(this);
  bool get isKhmer => localeController.isKhmer;
}
