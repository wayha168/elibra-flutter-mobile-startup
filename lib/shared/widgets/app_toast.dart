import 'package:flutter/material.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';

enum AppToastType { success, error, info, loading }

/// Lightweight toast / snackbar helpers for success, error, and loading.
class AppToast {
  AppToast._();

  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _loading;

  static void success(BuildContext context, String message) {
    hideLoading(context);
    _show(context, message, AppToastType.success);
  }

  static void error(BuildContext context, String message) {
    hideLoading(context);
    _show(context, message, AppToastType.error);
  }

  static void info(BuildContext context, String message) {
    hideLoading(context);
    _show(context, message, AppToastType.info);
  }

  static void loading(BuildContext context, [String message = 'Loading…']) {
    hideLoading(context);
    final p = context.palette;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    _loading = messenger.showSnackBar(
      SnackBar(
        duration: const Duration(days: 1),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        backgroundColor: p.surfaceGlassStrong,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: p.borderGlass),
        ),
        content: Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: p.brand600,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: p.textPrimary,
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void hideLoading(BuildContext context) {
    final controller = _loading;
    _loading = null;
    if (controller != null) {
      try {
        controller.close();
      } catch (_) {}
    } else {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
    }
  }

  static void _show(
    BuildContext context,
    String message,
    AppToastType type,
  ) {
    final p = context.palette;
    late final Color bg;
    late final Color fg;
    late final IconData icon;
    switch (type) {
      case AppToastType.success:
        bg = p.brand600;
        fg = Colors.white;
        icon = Icons.check_circle_rounded;
        break;
      case AppToastType.error:
        bg = const Color(0xFFC0392B);
        fg = Colors.white;
        icon = Icons.error_rounded;
        break;
      case AppToastType.info:
      case AppToastType.loading:
        bg = p.brand700;
        fg = Colors.white;
        icon = Icons.info_rounded;
        break;
    }

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          backgroundColor: bg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: Row(
            children: [
              Icon(icon, color: fg, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: fg,
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
