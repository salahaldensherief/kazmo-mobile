import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_color_tokens.dart';
import 'app_radius_tokens.dart';
import 'app_typography_tokens.dart';
import 'play_spot_theme.dart';

class AppTheme {
  static ThemeData get darkTheme => buildDark();

  static ThemeData get lightTheme => buildLight();

  static ThemeData buildDark({String? fontFamily}) =>
      _build(Brightness.dark, PlaySpotColors.dark, fontFamily: fontFamily);

  static ThemeData buildLight({String? fontFamily}) =>
      _build(Brightness.light, PlaySpotColors.light, fontFamily: fontFamily);

  static ThemeData _build(
    Brightness brightness,
    PlaySpotColors colors, {
    String? fontFamily,
  }) {
    final isDark = brightness == Brightness.dark;
    final colorTokens = isDark ? AppColorTokens.dark : AppColorTokens.light;
    final effectiveFontFamily = fontFamily ?? AppTypographyTokens.uiFontFamily;
    final scheme = isDark
        ? ColorScheme.dark(
            primary: colorTokens.accent,
            secondary: colors.secondaryAccent,
            tertiary: colors.coral,
            surface: colorTokens.surface,
            error: colorTokens.danger,
            onPrimary: colorTokens.onAccent,
            onSecondary: colorTokens.onAccent,
            onSurface: colorTokens.ink,
            onSurfaceVariant: colorTokens.ink2,
            outline: colorTokens.borderStrong,
            outlineVariant: colorTokens.border,
          )
        : ColorScheme.light(
            primary: colorTokens.accent,
            secondary: colors.secondaryAccent,
            tertiary: colors.coral,
            surface: colorTokens.surface,
            error: colorTokens.danger,
            onPrimary: colorTokens.onAccent,
            onSecondary: colorTokens.onAccent,
            onSurface: colorTokens.ink,
            onSurfaceVariant: colorTokens.ink2,
            outline: colorTokens.borderStrong,
            outlineVariant: colorTokens.border,
          );

    final base = ThemeData(
      useMaterial3: false,
      brightness: brightness,
      primaryColor: colorTokens.accent,
      scaffoldBackgroundColor: colorTokens.canvas,
      cardColor: colorTokens.surface,
      dividerColor: colorTokens.border,
      fontFamily: effectiveFontFamily,
      colorScheme: scheme,
    );

    return base.copyWith(
      extensions: [colors, colorTokens],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      textTheme: base.textTheme.apply(
        fontFamily: effectiveFontFamily,
        bodyColor: colorTokens.ink,
        displayColor: colorTokens.ink,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colorTokens.canvas,
        foregroundColor: colorTokens.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: colorTokens.ink),
        titleTextStyle: AppTypographyTokens.heading(
          color: colorTokens.ink,
        ).copyWith(fontFamily: effectiveFontFamily),
        systemOverlayStyle: isDark
            ? const SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.light,
                statusBarBrightness: Brightness.dark,
              )
            : const SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.dark,
                statusBarBrightness: Brightness.light,
              ),
      ),
      cardTheme: CardThemeData(
        color: colorTokens.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadiusTokens.cardBorderRadius,
          side: BorderSide(color: colorTokens.border, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorTokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadiusTokens.dialogBorderRadius,
          side: BorderSide(color: colorTokens.border),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorTokens.surface,
        modalBackgroundColor: colorTokens.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadiusTokens.dialog),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(color: colorTokens.border, thickness: 1),
      iconTheme: IconThemeData(color: colorTokens.ink2),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorTokens.surface,
        hintStyle: AppTypographyTokens.body(color: colorTokens.inkMuted),
        labelStyle: AppTypographyTokens.label(color: colorTokens.ink),
        helperStyle: AppTypographyTokens.caption(color: colorTokens.inkMuted),
        errorStyle: AppTypographyTokens.caption(color: colorTokens.danger),
        border: OutlineInputBorder(
          borderRadius: AppRadiusTokens.controlBorderRadius,
          borderSide: BorderSide(color: colorTokens.borderControl),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadiusTokens.controlBorderRadius,
          borderSide: BorderSide(color: colorTokens.borderControl),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadiusTokens.controlBorderRadius,
          borderSide: BorderSide(color: colorTokens.accent),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadiusTokens.controlBorderRadius,
          borderSide: BorderSide(color: colorTokens.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadiusTokens.controlBorderRadius,
          borderSide: BorderSide(color: colorTokens.danger),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: AppRadiusTokens.controlBorderRadius,
          borderSide: BorderSide(color: colorTokens.border),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: colorTokens.surface,
        selectedColor: colorTokens.accent,
        labelStyle: AppTypographyTokens.label(color: colorTokens.ink2),
        secondaryLabelStyle: AppTypographyTokens.label(
          color: colorTokens.onAccent,
        ),
        side: BorderSide(color: colorTokens.borderControl),
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadiusTokens.pillBorderRadius,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: colorTokens.surface,
        selectedItemColor: colors.accentText,
        unselectedItemColor: colorTokens.inkMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }
}
