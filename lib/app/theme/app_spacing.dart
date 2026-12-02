abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
}

abstract final class AppRadius {
  static const double control = 12;
  static const double card = 16;
}

/// Android's minimum touch target is 48. Primary buttons are slightly taller.
abstract final class AppSizes {
  static const double buttonHeight = 52;
  static const double minTouchTarget = 48;
  static const double maxContentWidth = 560;
}
