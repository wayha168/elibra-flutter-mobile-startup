import 'package:flutter/material.dart';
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

  @override
  void dispose() {
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ThemeScope(
      controller: _themeController,
      child: AnimatedBuilder(
        animation: _themeController,
        builder: (context, _) {
          return MaterialApp(
            title: 'E-Libra',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.fromPalette(_themeController.palette),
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
