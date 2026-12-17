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

  const buttonSize = Size(AppSize.touch, AppSize.touch);
  const buttonPadding = EdgeInsets.symmetric(
    horizontal: AppSpacing.section,
    vertical: AppSpacing.icon,
  );
  OutlineInputBorder fieldBorder(Color color, double width) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.field),
        borderSide: BorderSide(color: color, width: width),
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
    appBarTheme: const AppBarTheme(
      toolbarHeight: 56,
      scrolledUnderElevation: 0,
      backgroundColor: AppColors.bgApp,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.actionPrimaryBg,
        foregroundColor: AppColors.actionPrimaryFg,
        disabledBackgroundColor: AppColors.bgSurface,
        disabledForegroundColor: AppColors.textSecondary,
        minimumSize: buttonSize,
        padding: buttonPadding,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        side: const BorderSide(color: AppColors.textSecondary),
        minimumSize: buttonSize,
        padding: buttonPadding,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        disabledForegroundColor: AppColors.textSecondary,
        minimumSize: buttonSize,
        padding: buttonPadding,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      contentPadding: const EdgeInsets.all(AppSpacing.list),
      hintStyle: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
      enabledBorder: fieldBorder(AppColors.textSecondary, 1),
      focusedBorder: fieldBorder(AppColors.textPrimary, 2),
    ),
    cardTheme: CardThemeData(
      color: AppColors.bgSurface,
      elevation: AppElevation.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.bgApp,
      barrierColor: AppColors.textPrimary.withValues(alpha: 0.48),
      elevation: AppElevation.modal,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.dialog),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.bgApp,
      modalBarrierColor: AppColors.textPrimary.withValues(alpha: 0.48),
      modalElevation: AppElevation.modal,
      constraints: const BoxConstraints(maxWidth: AppSize.maxContent),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      elevation: AppElevation.bar,
      backgroundColor: AppColors.bgApp,
      surfaceTintColor: Colors.transparent,
      shadowColor: AppColors.textPrimary,
      indicatorColor: AppColors.bgSelected,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(color: _tabColor(states)),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => AppTextStyles.label.copyWith(color: _tabColor(states)),
      ),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? _switchColor(states)
            : AppColors.bgApp,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.bgApp
            : _switchColor(states),
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(_switchColor),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.textPrimary,
      contentTextStyle: AppTextStyles.supporting.copyWith(
        color: AppColors.bgApp,
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

Color _switchColor(Set<WidgetState> states) {
  final color = states.contains(WidgetState.selected)
      ? AppColors.textPrimary
      : AppColors.textSecondary;
  return states.contains(WidgetState.disabled)
      ? color.withValues(alpha: 0.4)
      : color;
}

Color _tabColor(Set<WidgetState> states) =>
    states.contains(WidgetState.selected)
    ? AppColors.textPrimary
    : AppColors.textSecondary;
