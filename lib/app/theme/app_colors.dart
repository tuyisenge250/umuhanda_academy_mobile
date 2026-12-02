import 'package:flutter/material.dart';

/// The whole palette, in order of use:
///
/// 1. white: backgrounds
/// 2. black: all text
/// 3. blue: buttons, icons, borders of emphasis, selection
/// 4. orange: small accents, progress, warnings
///
/// Only these four, and blends of them over white. The one text that is not
/// black is the white label on a solid blue button, where black would be
/// unreadable. `test/app/theme_test.dart` and `text_colour_test.dart` enforce
/// both rules.
abstract final class AppColors {
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color blue = Color(0xFF1B55A5);

  /// Never a text colour. Icons, borders and bars only.
  static const Color orange = Color(0xFFEF600F);

  /// Supporting text.
  static final Color textSecondary = _tint(black, 0.70);

  /// Neutral greys, for structure that should not draw the eye.
  static final Color outline = _tint(black, 0.45);
  static final Color divider = _tint(black, 0.12);
  static final Color surface = _tint(black, 0.04);

  /// Blue tints, for selection and emphasis. Black text sits on them.
  static final Color blueFill = _tint(blue, 0.14);
  static final Color blueSurface = _tint(blue, 0.06);

  static final Color orangeFill = _tint(orange, 0.10);

  static Color _tint(Color color, double opacity) =>
      Color.alphaBlend(color.withValues(alpha: opacity), white);
}
