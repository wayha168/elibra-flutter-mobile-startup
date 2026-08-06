import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

/// Enables click-drag scrolling with mouse / trackpad (desktop & web).
class MouseDragScrollBehavior extends MaterialScrollBehavior {
  const MouseDragScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}
