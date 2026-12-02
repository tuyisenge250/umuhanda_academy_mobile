import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umuhanda_academy/app/theme/app_colors.dart';
import 'package:umuhanda_academy/app/theme/app_theme.dart';

/// True when [color] is white, black, blue or orange at any opacity, either as
/// a translucent colour or already blended over white.
bool isBrandColor(Color color) {
  bool close(double a, double b) => (a - b).abs() < 0.01;
  for (final base in [
    AppColors.white,
    AppColors.black,
    AppColors.blue,
    AppColors.orange,
  ]) {
    if (close(color.r, base.r) &&
        close(color.g, base.g) &&
        close(color.b, base.b)) {
      return true;
    }
    if (base == AppColors.white) continue;
    // Solve color = t * base + (1 - t) * white, using the channel of the base
    // that is furthest from white.
    final t = base == AppColors.orange
        ? (1 - color.b) / (1 - base.b)
        : (1 - color.r) / (1 - base.r);
    if (t >= 0 &&
        t <= 1.001 &&
        close(color.r, t * base.r + 1 - t) &&
        close(color.g, t * base.g + 1 - t) &&
        close(color.b, t * base.b + 1 - t)) {
      return true;
    }
  }
  return false;
}

double contrast(Color a, Color b) {
  final high = math.max(a.computeLuminance(), b.computeLuminance());
  final low = math.min(a.computeLuminance(), b.computeLuminance());
  return (high + 0.05) / (low + 0.05);
}

void main() {
  final s = AppTheme.colorScheme();

  test('the check itself rejects other hues', () {
    expect(isBrandColor(const Color(0xFF6750A4)), isFalse);
    expect(isBrandColor(Colors.red), isFalse);
    expect(isBrandColor(Colors.green), isFalse);
    expect(isBrandColor(const Color(0xFF334466)), isFalse);
    expect(isBrandColor(AppColors.textSecondary), isTrue);
    expect(isBrandColor(AppColors.blueFill), isTrue);
    expect(isBrandColor(AppColors.orangeFill), isTrue);
  });

  test('every colour role stays inside the brand palette', () {
    final roles = <String, Color>{
      'primary': s.primary,
      'onPrimary': s.onPrimary,
      'primaryContainer': s.primaryContainer,
      'onPrimaryContainer': s.onPrimaryContainer,
      'primaryFixed': s.primaryFixed,
      'primaryFixedDim': s.primaryFixedDim,
      'onPrimaryFixed': s.onPrimaryFixed,
      'onPrimaryFixedVariant': s.onPrimaryFixedVariant,
      'secondary': s.secondary,
      'onSecondary': s.onSecondary,
      'secondaryContainer': s.secondaryContainer,
      'onSecondaryContainer': s.onSecondaryContainer,
      'secondaryFixed': s.secondaryFixed,
      'secondaryFixedDim': s.secondaryFixedDim,
      'onSecondaryFixed': s.onSecondaryFixed,
      'onSecondaryFixedVariant': s.onSecondaryFixedVariant,
      'tertiary': s.tertiary,
      'onTertiary': s.onTertiary,
      'tertiaryContainer': s.tertiaryContainer,
      'onTertiaryContainer': s.onTertiaryContainer,
      'tertiaryFixed': s.tertiaryFixed,
      'tertiaryFixedDim': s.tertiaryFixedDim,
      'onTertiaryFixed': s.onTertiaryFixed,
      'onTertiaryFixedVariant': s.onTertiaryFixedVariant,
      'error': s.error,
      'onError': s.onError,
      'errorContainer': s.errorContainer,
      'onErrorContainer': s.onErrorContainer,
      'surface': s.surface,
      'onSurface': s.onSurface,
      'onSurfaceVariant': s.onSurfaceVariant,
      'surfaceDim': s.surfaceDim,
      'surfaceBright': s.surfaceBright,
      'surfaceContainerLowest': s.surfaceContainerLowest,
      'surfaceContainerLow': s.surfaceContainerLow,
      'surfaceContainer': s.surfaceContainer,
      'surfaceContainerHigh': s.surfaceContainerHigh,
      'surfaceContainerHighest': s.surfaceContainerHighest,
      'outline': s.outline,
      'outlineVariant': s.outlineVariant,
      'shadow': s.shadow,
      'scrim': s.scrim,
      'inverseSurface': s.inverseSurface,
      'onInverseSurface': s.onInverseSurface,
      'inversePrimary': s.inversePrimary,
      'surfaceTint': s.surfaceTint,
    };

    final offBrand = roles.entries
        .where((e) => !isBrandColor(e.value))
        .map((e) => e.key)
        .toList();
    expect(offBrand, isEmpty);
  });

  test('normal-size text pairs reach 4.5:1', () {
    for (final (name, foreground, background) in [
      ('on primary', s.onPrimary, s.primary),
      ('body', s.onSurface, s.surface),
      ('secondary text', s.onSurfaceVariant, s.surface),
      ('secondary on grey', s.onSurfaceVariant, s.surfaceContainer),
      ('on blue fill', s.onPrimaryContainer, s.primaryContainer),
      ('on pale blue', s.onSurface, AppColors.blueSurface),
      ('on orange fill', s.onErrorContainer, s.errorContainer),
    ]) {
      expect(
        contrast(foreground, background),
        greaterThanOrEqualTo(4.5),
        reason: name,
      );
    }
  });

  test('black is the text colour on every pale or white background', () {
    for (final (name, color) in [
      ('onSurface', s.onSurface),
      ('onPrimaryContainer', s.onPrimaryContainer),
      ('onSecondary', s.onSecondary),
      ('onSecondaryContainer', s.onSecondaryContainer),
      ('onTertiaryContainer', s.onTertiaryContainer),
      ('onError', s.onError),
      ('onErrorContainer', s.onErrorContainer),
    ]) {
      expect(color, AppColors.black, reason: name);
    }
    // A white label is used on solid blue, where black cannot be read.
    expect(contrast(AppColors.black, AppColors.blue), lessThan(4.5));
    expect(s.onPrimary, AppColors.white);
  });

  test('orange is strong enough for icons and bars', () {
    expect(
      contrast(AppColors.orange, AppColors.white),
      greaterThanOrEqualTo(3),
    );
  });
}
