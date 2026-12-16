import 'package:flutter/material.dart';

/// Semantic tokens from `docs/design/bookgo-tokens.json` (light mode only).
/// Widgets use these names, never raw values.
abstract final class AppColors {
  static const actionPrimaryBg = Color(0xFFFFE58F);
  static const actionPrimaryFg = Color(0xFF252A34);

  static const bgApp = Color(0xFFFFFFFF);
  static const bgSurface = Color(0xFFF7F8FA);
  static const bgSelected = Color(0xFFFFF4CC);

  static const textPrimary = Color(0xFF252A34);
  static const textSecondary = Color(0xFF626671);

  static const statusPending = Color(0xFFB45309);
  static const statusProgress = Color(0xFF2563EB);
  static const statusSuccess = Color(0xFF16A34A);
  static const statusError = Color(0xFFDC2626);
}

abstract final class AppSpacing {
  static const tight = 4.0;
  static const icon = 8.0;
  static const list = 12.0;
  static const inset = 16.0;
  static const section = 24.0;
  static const group = 32.0;
}

abstract final class AppRadius {
  static const flat = 0.0;
  static const cover = 4.0;
  static const field = 8.0;
  static const card = 12.0;
  static const dialog = 16.0;
  static const sheet = 24.0;
}

abstract final class AppElevation {
  static const card = 0.0;
  static const bar = 1.0;
  static const menu = 3.0;
  static const modal = 6.0;
}

abstract final class AppSize {
  static const touch = 48.0;

  /// Not a token: widest content, in a browser or on a tablet.
  static const maxContent = 480.0;
}

abstract final class AppTextStyles {
  static const fontFamily = 'Figtree';

  // Letter spacing is set to 0 because Material adds its own otherwise.
  static const headline = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    height: 36 / 28,
    letterSpacing: 0,
    fontWeight: FontWeight.w600,
  );
  static const title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    height: 28 / 20,
    letterSpacing: 0,
    fontWeight: FontWeight.w600,
  );
  static const body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 24 / 16,
    letterSpacing: 0,
    fontWeight: FontWeight.w400,
  );
  static const supporting = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0,
    fontWeight: FontWeight.w400,
  );
  static const label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0,
    fontWeight: FontWeight.w500,
  );
}
