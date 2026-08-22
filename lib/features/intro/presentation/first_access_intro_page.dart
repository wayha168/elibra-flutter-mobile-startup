import 'dart:async';

import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/auth/token_store.dart';
import 'package:elibra_app/core/l10n/app_strings.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/shared/widgets/frog_reader.dart';
import 'package:elibra_app/shared/widgets/glass.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FirstAccessIntroPage extends StatefulWidget {
  const FirstAccessIntroPage({super.key});

  static const seenKey = 'elibra_intro_seen_v1';

  @override
  State<FirstAccessIntroPage> createState() => _FirstAccessIntroPageState();
}

class _FirstAccessIntroPageState extends State<FirstAccessIntroPage> {
  Timer? _timer;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2800), _finish);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_leaving || !mounted) return;
    setState(() => _leaving = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(FirstAccessIntroPage.seenKey, true);
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
      TokenStore.instance.hasToken ? AppRoutes.home : AppRoutes.login,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _finish,
                    child: Text(
                      s.skip,
                      style: TextStyle(
                        color: p.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.88, end: 1),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutBack,
                  builder: (context, value, child) {
                    return Transform.scale(scale: value, child: child);
                  },
                  child: const ReadingFrogCharacter(size: 190),
                ),
                const SizedBox(height: 28),
                Text(
                  s.introTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                    height: 1.08,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  s.introSubtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: p.textSecondary,
                    height: 1.45,
                  ),
                ),
                const Spacer(),
                GlassPanel(
                  borderRadius: BorderRadius.circular(22),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  strong: true,
                  child: Row(
                    children: [
                      const ReadingLoadingIndicator(size: 52),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              s.introLoadingTitle,
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              s.introLoadingSubtitle,
                              style: TextStyle(
                                color: p.textMuted,
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
