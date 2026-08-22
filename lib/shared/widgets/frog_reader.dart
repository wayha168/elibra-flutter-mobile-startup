import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:elibra_app/core/theme/app_palette.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';

class ReadingFrogCharacter extends StatefulWidget {
  const ReadingFrogCharacter({
    super.key,
    this.size = 120,
    this.animate = true,
    this.compact = false,
  });

  final double size;
  final bool animate;
  final bool compact;

  @override
  State<ReadingFrogCharacter> createState() => _ReadingFrogCharacterState();
}

class _ReadingFrogCharacterState extends State<ReadingFrogCharacter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    if (widget.animate) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant ReadingFrogCharacter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final bob = math.sin(_controller.value * math.pi) * 4;
          return Transform.translate(
            offset: widget.animate ? Offset(0, -bob) : Offset.zero,
            child: CustomPaint(
              painter: _FrogReaderPainter(
                palette: p,
                motion: widget.animate ? _controller.value : 0.4,
                compact: widget.compact,
              ),
            ),
          );
        },
      ),
    );
  }
}

class ReadingLoadingIndicator extends StatelessWidget {
  const ReadingLoadingIndicator({super.key, this.size = 58});

  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: p.brand600,
              backgroundColor: p.brand100.withValues(alpha: 0.55),
            ),
          ),
          Icon(Icons.menu_book_rounded, color: p.brand700, size: size * 0.44),
        ],
      ),
    );
  }
}

class _FrogReaderPainter extends CustomPainter {
  const _FrogReaderPainter({
    required this.palette,
    required this.motion,
    required this.compact,
  });

  final AppPalette palette;
  final double motion;
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final scale = s / 120;
    canvas.scale(scale);
    final paint = Paint()..isAntiAlias = true;
    final outline = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..color = palette.isDark
          ? Colors.white.withValues(alpha: 0.38)
          : const Color(0xFF15592F).withValues(alpha: 0.55);

    paint.color = palette.glow.withValues(alpha: 0.22);
    canvas.drawOval(const Rect.fromLTWH(18, 92, 84, 18), paint);

    paint.color = palette.brand500;
    canvas.drawOval(const Rect.fromLTWH(27, 36, 66, 58), paint);
    canvas.drawOval(const Rect.fromLTWH(25, 21, 24, 24), paint);
    canvas.drawOval(const Rect.fromLTWH(71, 21, 24, 24), paint);

    paint.color = palette.brand400;
    canvas.drawOval(const Rect.fromLTWH(36, 44, 48, 42), paint);

    paint.color = Colors.white;
    canvas.drawCircle(const Offset(37, 33), 8.5, paint);
    canvas.drawCircle(const Offset(83, 33), 8.5, paint);
    paint.color = const Color(0xFF14261B);
    canvas.drawCircle(Offset(37 + motion * 1.6, 34), 3.5, paint);
    canvas.drawCircle(Offset(83 + motion * 1.6, 34), 3.5, paint);

    final smile = Path()
      ..moveTo(47, 56)
      ..quadraticBezierTo(60, 65 + motion * 2, 73, 56);
    canvas.drawPath(smile, outline);

    paint.color = palette.brand600;
    canvas.drawOval(const Rect.fromLTWH(22, 72, 26, 20), paint);
    canvas.drawOval(const Rect.fromLTWH(72, 72, 26, 20), paint);

    final wave = math.sin(motion * math.pi) * 0.22;
    canvas.save();
    canvas.translate(31, 67);
    canvas.rotate(-0.42 - wave);
    paint.color = palette.brand500;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-7, 0, 15, 35),
        const Radius.circular(9),
      ),
      paint,
    );
    canvas.restore();

    canvas.save();
    canvas.translate(89, 67);
    canvas.rotate(0.42 + wave);
    paint.color = palette.brand500;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-8, 0, 15, 35),
        const Radius.circular(9),
      ),
      paint,
    );
    canvas.restore();

    final bookTop = compact ? 66.0 : 72.0;
    paint.color = palette.isDark ? const Color(0xFFEAF6EE) : Colors.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(22, bookTop, 37, 32),
        const Radius.circular(5),
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(61, bookTop, 37, 32),
        const Radius.circular(5),
      ),
      paint,
    );

    paint.color = palette.brand200;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(21, bookTop - 2, 39, 7),
        const Radius.circular(4),
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(60, bookTop - 2, 39, 7),
        const Radius.circular(4),
      ),
      paint,
    );

    final pageLift = math.sin(motion * math.pi) * 8;
    paint.color = palette.brand50;
    final page = Path()
      ..moveTo(60, bookTop + 2)
      ..quadraticBezierTo(72, bookTop - pageLift, 92, bookTop + 7)
      ..lineTo(92, bookTop + 29)
      ..quadraticBezierTo(74, bookTop + 23, 60, bookTop + 32)
      ..close();
    canvas.drawPath(page, paint);

    paint.color = palette.textMuted.withValues(alpha: 0.45);
    for (final y in [bookTop + 12, bookTop + 18, bookTop + 24]) {
      canvas.drawLine(
        Offset(30, y),
        Offset(52, y - 1),
        outline..color = paint.color,
      );
      canvas.drawLine(
        Offset(68, y - 1),
        Offset(91, y),
        outline..color = paint.color,
      );
    }

    canvas.drawLine(
      Offset(60, bookTop + 3),
      Offset(60, bookTop + 33),
      outline..color = palette.brand600.withValues(alpha: 0.32),
    );
  }

  @override
  bool shouldRepaint(covariant _FrogReaderPainter oldDelegate) {
    return oldDelegate.motion != motion ||
        oldDelegate.palette != palette ||
        oldDelegate.compact != compact;
  }
}
