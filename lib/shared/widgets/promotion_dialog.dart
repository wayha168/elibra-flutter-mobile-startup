import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:elibra_app/core/l10n/app_strings.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/shared/widgets/buttons.dart';

enum PromotionSheetResult { viewOffer, subscribe, dismiss }

/// Bottom-sheet promotion modal (coupon + subscribe / view offer).
Future<PromotionSheetResult?> showPromotionSheet(
  BuildContext context, {
  Book? book,
}) {
  return showModalBottomSheet<PromotionSheetResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (context) => PromotionSheet(book: book),
  );
}

/// Legacy dialog entry — routes to the bottom sheet.
Future<bool?> showPromotionDialog(
  BuildContext context, {
  required Book book,
}) async {
  final result = await showPromotionSheet(context, book: book);
  if (result == PromotionSheetResult.viewOffer ||
      result == PromotionSheetResult.subscribe) {
    return true;
  }
  return false;
}

class PromotionSheet extends StatelessWidget {
  const PromotionSheet({super.key, this.book});

  final Book? book;

  String get _couponCode {
    final d = book?.discountPercent;
    if (d != null && d > 0) {
      return 'OFF${d.toStringAsFixed(0)}NEW';
    }
    final id = book?.id ?? 'ELIBRA';
    final short = id.length >= 4 ? id.substring(id.length - 4).toUpperCase() : 'READ';
    return 'ELIB$short';
  }

  String _headline(S s) {
    final d = book?.discountPercent;
    if (d != null && d > 0) {
      return '${d.toStringAsFixed(0)}% ${s.off}!';
    }
    if (book != null && book!.onSale) return s.specialOffer;
    return s.promoHeadline;
  }

  String _body(S s) {
    if (book != null) {
      return s.promoBodyFor(book!.title, book!.priceLabel);
    }
    return s.promoBodySubscribe;
  }

  String _expires(S s) {
    final now = DateTime.now().add(const Duration(days: 14));
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final label = '${now.day} ${months[now.month - 1]} ${now.year}';
    return s.expiresOn(label);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final accent = const Color(0xFFF5A623);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: p.isDark ? p.surfaceGlassStrong : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: p.borderGlass),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 24,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.borderSoft,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [accent, accent.withValues(alpha: 0.85)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.4),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.local_offer_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _headline(s),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                    letterSpacing: -0.4,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _body(s),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.hourglass_bottom_rounded, size: 16, color: accent),
                    const SizedBox(width: 6),
                    Text(
                      _expires(s),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _CouponCodeBox(
                  code: _couponCode,
                  label: s.couponCode,
                ),
                const SizedBox(height: 18),
                AppButton(
                  label: s.subscribeNow,
                  onPressed: () => Navigator.of(context)
                      .pop(PromotionSheetResult.subscribe),
                ),
                if (book != null) ...[
                  const SizedBox(height: 8),
                  AppButton(
                    label: s.viewOffer,
                    variant: AppButtonVariant.outline,
                    onPressed: () => Navigator.of(context)
                        .pop(PromotionSheetResult.viewOffer),
                  ),
                ],
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).pop(PromotionSheetResult.dismiss),
                  child: Text(
                    s.cancel,
                    style: TextStyle(color: p.textMuted),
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

class _CouponCodeBox extends StatelessWidget {
  const _CouponCodeBox({required this.code, required this.label});

  final String code;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return CustomPaint(
      painter: _DashedRRectPainter(color: p.borderSoft),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: -28,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  color: p.isDark ? p.surfaceGlassStrong : Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.textMuted,
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Icon(Icons.confirmation_number_outlined,
                    color: p.brand600, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    code,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: p.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: label,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: code));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(context.s.couponCopied),
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: Icon(Icons.sell_outlined, color: p.brand600, size: 22),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(14),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      const dash = 6.0;
      const gap = 4.0;
      while (distance < metric.length) {
        final next = (distance + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Compact deal card — place under author sections; tap opens [showPromotionSheet].
class PromotionDealCard extends StatelessWidget {
  const PromotionDealCard({
    super.key,
    this.book,
    this.onOpened,
  });

  final Book? book;
  final ValueChanged<PromotionSheetResult>? onOpened;

  Future<void> _open(BuildContext context) async {
    final result = await showPromotionSheet(context, book: book);
    if (result != null && result != PromotionSheetResult.dismiss) {
      onOpened?.call(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final accent = const Color(0xFFF5A623);
    final title = book?.title ?? s.hotDealsForYou;
    final subtitle = book != null
        ? (book!.discountPercent != null && book!.discountPercent! > 0
            ? '${book!.discountPercent!.toStringAsFixed(0)}% ${s.off} · ${book!.priceLabel}'
            : '${s.specialOffer} · ${book!.priceLabel}')
        : s.tapToOpenPromo;

    return GestureDetector(
      onTap: () => _open(context),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        decoration: BoxDecoration(
          color: p.isDark ? p.surfaceGlassStrong : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.borderGlass),
          boxShadow: [
            BoxShadow(
              color: p.glow.withValues(alpha: 0.2),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  colors: [accent, accent.withValues(alpha: 0.85)],
                ),
              ),
              child: const Icon(
                Icons.local_offer_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.hotDealsForYou,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.brand600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.textMuted),
          ],
        ),
      ),
    );
  }
}
