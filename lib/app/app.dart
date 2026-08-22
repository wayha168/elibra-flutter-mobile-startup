import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/auth/token_store.dart';
import 'package:elibra_app/core/l10n/locale_controller.dart';
import 'package:elibra_app/core/network/api_client.dart';
import 'package:elibra_app/core/theme/app_theme.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/features/intro/presentation/first_access_intro_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ElibraApp extends StatefulWidget {
  const ElibraApp({super.key});

  @override
  State<ElibraApp> createState() => _ElibraAppState();
}

class _ElibraAppState extends State<ElibraApp> {
  final ThemeController _themeController = ThemeController();
  final LocaleController _localeController = LocaleController.instance;
  bool _ready = false;
  bool _showIntro = false;

  @override
  void initState() {
    super.initState();
    ApiClient.onUnauthorized = () {
      final nav = AppRouter.navigatorKey.currentState;
      if (nav == null) return;
      nav.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
    };
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await Future.wait([_themeController.load(), _localeController.load()]);
    final prefs = await SharedPreferences.getInstance();
    _showIntro = !(prefs.getBool(FirstAccessIntroPage.seenKey) ?? false);
    if (mounted) setState(() => _ready = true);
  }

  @override
  void dispose() {
    ApiClient.onUnauthorized = null;
    _themeController.dispose();
    super.dispose();
  }

  void _syncSystemUi(bool isDark) {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    return ThemeScope(
      controller: _themeController,
      child: LocaleScope(
        controller: _localeController,
        child: AnimatedBuilder(
          animation: Listenable.merge([_themeController, _localeController]),
          builder: (context, _) {
            final palette = _themeController.palette;
            final khmer = _localeController.isKhmer;
            _syncSystemUi(palette.isDark);
            return MaterialApp(
              key: ValueKey(_ready),
              title: khmer ? 'អ៊ី-លីប្រា' : 'E-Libra',
              debugShowCheckedModeBanner: false,
              navigatorKey: AppRouter.navigatorKey,
              // MaterialLocalizations has no full Khmer bundle — keep framework
              // on English. App chrome Khmer comes from LocaleScope + S strings.
              locale: const Locale('en'),
              supportedLocales: const [Locale('en'), Locale('km')],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: AppTheme.fromPalette(palette, khmer: khmer),
              initialRoute: _showIntro
                  ? AppRoutes.intro
                  : TokenStore.instance.hasToken
                  ? AppRoutes.home
                  : AppRoutes.login,
              onGenerateRoute: AppRouter.onGenerateRoute,
            );
          },
        ),
      ),
    );
  }
}
