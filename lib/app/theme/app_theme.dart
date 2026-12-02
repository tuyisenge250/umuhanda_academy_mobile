import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

abstract final class AppTheme {
  static ThemeData light() {
    final scheme = colorScheme();
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
    );
    const buttonSize = Size(64, AppSizes.buttonHeight);
    final buttonText = base.textTheme.labelLarge!.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w700,
    );

    OutlineInputBorder inputBorder(Color color, [double width = 1.5]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: color, width: width),
        );

    final text = base.textTheme.apply(
      bodyColor: AppColors.black,
      displayColor: AppColors.black,
    );
    final label = TextStyle(color: AppColors.textSecondary);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.white,
      textTheme: text.copyWith(
        headlineMedium: text.headlineMedium?.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: text.titleMedium?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: text.bodyLarge?.copyWith(fontSize: 16),
        bodyMedium: text.bodyMedium?.copyWith(fontSize: 14),
      ),
      iconTheme: const IconThemeData(color: AppColors.blue),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: base.textTheme.titleLarge!.copyWith(
          color: AppColors.black,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: AppColors.divider),
        ),
      ),
      // Solid blue with a white label: the main action on a screen.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          shape: controlShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.black,
          iconColor: AppColors.blue,
          minimumSize: buttonSize,
          shape: controlShape,
          textStyle: buttonText,
          side: const BorderSide(color: AppColors.blue, width: 1.5),
        ),
      ),
      // Underlined, because black text alone does not look tappable.
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.black,
          iconColor: AppColors.blue,
          textStyle: base.textTheme.labelLarge!.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          foregroundColor: AppColors.black,
          selectedForegroundColor: AppColors.black,
          selectedBackgroundColor: AppColors.blueFill,
          side: const BorderSide(color: AppColors.blue),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        textColor: AppColors.black,
        iconColor: AppColors.blue,
      ),
      expansionTileTheme: const ExpansionTileThemeData(
        textColor: AppColors.black,
        collapsedTextColor: AppColors.black,
        iconColor: AppColors.blue,
        collapsedIconColor: AppColors.blue,
      ),
      // The orange border carries the error colour; the words stay black.
      inputDecorationTheme: InputDecorationTheme(
        border: inputBorder(AppColors.outline),
        enabledBorder: inputBorder(AppColors.outline),
        focusedBorder: inputBorder(AppColors.blue, 2),
        errorBorder: inputBorder(AppColors.orange),
        focusedErrorBorder: inputBorder(AppColors.orange, 2),
        labelStyle: label,
        hintStyle: label,
        helperStyle: label,
        floatingLabelStyle: const TextStyle(color: AppColors.black),
        suffixIconColor: AppColors.blue,
        errorStyle: const TextStyle(
          color: AppColors.black,
          fontWeight: FontWeight.w600,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.white,
        elevation: 0,
        height: 68,
        indicatorColor: AppColors.blueFill,
        iconTheme: const WidgetStatePropertyAll(
          IconThemeData(color: AppColors.blue),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            color: AppColors.black,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: AppColors.blueSurface,
        contentTextStyle: base.textTheme.bodyMedium!.copyWith(
          color: AppColors.black,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          side: const BorderSide(color: AppColors.blue),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        textStyle: base.textTheme.bodySmall!.copyWith(color: AppColors.black),
        decoration: BoxDecoration(
          color: AppColors.white,
          border: Border.all(color: AppColors.blue),
          borderRadius: BorderRadius.circular(AppSpacing.sm),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.orange,
        linearTrackColor: AppColors.divider,
      ),
      dividerTheme: DividerThemeData(color: AppColors.divider, space: 1),
    );
  }

  /// Every role is set explicitly. Letting Material derive them from a seed
  /// colour would introduce hues outside the brand palette.
  static ColorScheme colorScheme() {
    const white = AppColors.white;
    const black = AppColors.black;
    const blue = AppColors.blue;
    const orange = AppColors.orange;

    return ColorScheme(
      brightness: Brightness.light,
      primary: blue,
      onPrimary: white,
      primaryContainer: AppColors.blueFill,
      onPrimaryContainer: black,
      primaryFixed: AppColors.blueFill,
      primaryFixedDim: AppColors.blueFill,
      onPrimaryFixed: black,
      onPrimaryFixedVariant: black,
      secondary: orange,
      onSecondary: black,
      secondaryContainer: AppColors.blueFill,
      onSecondaryContainer: black,
      secondaryFixed: AppColors.orangeFill,
      secondaryFixedDim: AppColors.orangeFill,
      onSecondaryFixed: black,
      onSecondaryFixedVariant: black,
      tertiary: blue,
      onTertiary: white,
      tertiaryContainer: AppColors.orangeFill,
      onTertiaryContainer: black,
      tertiaryFixed: AppColors.blueFill,
      tertiaryFixedDim: AppColors.blueFill,
      onTertiaryFixed: black,
      onTertiaryFixedVariant: black,
      error: orange,
      onError: black,
      errorContainer: AppColors.orangeFill,
      onErrorContainer: black,
      surface: white,
      onSurface: black,
      onSurfaceVariant: AppColors.textSecondary,
      surfaceDim: AppColors.divider,
      surfaceBright: white,
      surfaceContainerLowest: white,
      surfaceContainerLow: white,
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.surface,
      surfaceContainerHighest: AppColors.surface,
      outline: AppColors.outline,
      outlineVariant: AppColors.divider,
      shadow: black.withValues(alpha: 0),
      scrim: black.withValues(alpha: 0.4),
      inverseSurface: black,
      onInverseSurface: white,
      inversePrimary: white,
      surfaceTint: white.withValues(alpha: 0),
    );
  }
}
