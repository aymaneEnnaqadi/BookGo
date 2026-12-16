import 'package:flutter/material.dart';

import 'app_tokens.dart';

ThemeData buildAppTheme() {
  // Yellow is too light for text or icons on white, so `primary` is the ink
  // color and yellow is only used as a background.
  final colorScheme = ColorScheme.fromSeed(
    seedColor: AppColors.actionPrimaryBg,
    primary: AppColors.textPrimary,
    onPrimary: AppColors.bgApp,
    primaryContainer: AppColors.actionPrimaryBg,
    onPrimaryContainer: AppColors.actionPrimaryFg,
    secondaryContainer: AppColors.bgSelected,
    onSecondaryContainer: AppColors.textPrimary,
    surface: AppColors.bgApp,
    onSurface: AppColors.textPrimary,
    onSurfaceVariant: AppColors.textSecondary,
    error: AppColors.statusError,
  );

  return ThemeData(
    colorScheme: colorScheme,
    fontFamily: AppTextStyles.fontFamily,
    scaffoldBackgroundColor: AppColors.bgApp,
    textTheme:
        const TextTheme(
          headlineMedium: AppTextStyles.headline,
          titleLarge: AppTextStyles.title,
          bodyLarge: AppTextStyles.body,
          bodyMedium: AppTextStyles.supporting,
          labelLarge: AppTextStyles.label,
        ).apply(
          bodyColor: AppColors.textPrimary,
          displayColor: AppColors.textPrimary,
        ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.actionPrimaryBg,
        foregroundColor: AppColors.actionPrimaryFg,
        minimumSize: const Size(AppSize.touch, AppSize.touch),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.field),
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.bgSurface,
      elevation: AppElevation.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
    ),
    dialogTheme: DialogThemeData(
      elevation: AppElevation.modal,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.dialog),
      ),
    ),
  );
}
