import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/auth/token_store.dart';
import 'package:elibra_app/core/theme/app_theme.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';

class ElibraApp extends StatefulWidget {
  const ElibraApp({super.key});

  @override
  State<ElibraApp> createState() => _ElibraAppState();
}

class _ElibraAppState extends State<ElibraApp> {
  final ThemeController _themeController = ThemeController();
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _themeController.load();
    if (mounted) setState(() => _ready = true);
  }

  @override
  void dispose() {
    _themeController.dispose();
    super.dispose();
  }

  void _syncSystemUi(bool isDark) {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return ThemeScope(
      controller: _themeController,
      child: AnimatedBuilder(
        animation: _themeController,
        builder: (context, _) {
          final palette = _themeController.palette;
          _syncSystemUi(palette.isDark);
          return MaterialApp(
            title: 'E-Libra',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.fromPalette(palette),
            initialRoute: TokenStore.instance.hasToken
                ? AppRoutes.home
                : AppRoutes.login,
            onGenerateRoute: AppRouter.onGenerateRoute,
          );
        },
      ),
    );
  }
}
