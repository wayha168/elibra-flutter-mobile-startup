import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:elibra_app/core/constants/app_spacing.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';

class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(color: p.surfacePage),
        ),
        Positioned(
          left: -60,
          top: -80,
          child: _Blob(color: p.blobA.withValues(alpha: 0.55), size: 220),
        ),
        Positioned(
          right: -40,
          top: 120,
          child: _Blob(color: p.blobC.withValues(alpha: 0.35), size: 180),
        ),
        Positioned(
          left: 40,
          bottom: -60,
          child: _Blob(color: p.blobB.withValues(alpha: 0.5), size: 200),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
      ),
    );
  }
}

class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
    this.strong = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radius = borderRadius ?? BorderRadius.circular(AppRadii.xl);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: strong ? 22 : 16,
          sigmaY: strong ? 22 : 16,
        ),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: strong ? p.surfaceGlassStrong : p.surfaceGlass,
            borderRadius: radius,
            border: Border.all(color: p.borderGlass),
            boxShadow: [
              BoxShadow(
                color: p.glow.withValues(alpha: 0.12),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class AppLogoMark extends StatelessWidget {
  const AppLogoMark({super.key, this.size = 42});

  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.33),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.brand400, p.brand600],
        ),
        boxShadow: [
          BoxShadow(
            color: p.glow,
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Icon(
        Icons.menu_book_rounded,
        color: Colors.white,
        size: size * 0.52,
      ),
    );
  }
}
