import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../theme/app_typography_tokens.dart';
import '../../theme/app_color_tokens.dart';

class FontsManager {
  /// KAZMO uses Tajawal for both Arabic and English UI text.
  static const String arabicFontFamily = AppTypographyTokens.uiFontFamily;

  static bool isArabic(BuildContext context) {
    try {
      return context.locale.languageCode == 'ar';
    } on Object catch (_) {
      return false;
    }
  }

  /// Resolves the active font family from the ambient [ThemeData].
  static String? getFontFamily(BuildContext context) {
    return Theme.of(context).textTheme.bodyMedium?.fontFamily ??
        AppTypographyTokens.uiFontFamily;
  }

  /// Kept for call-site compatibility. KAZMO no longer applies an Arabic
  /// size multiplier; both scripts use the same size.
  static double getScaledFontSize(BuildContext context, double baseSize) {
    return baseSize;
  }

  /// Kept for call-site compatibility. The Arabic +2 px line-height rule is
  /// applied in [getStyle] from the resolved pixel line height.
  static double getLineHeight(BuildContext context, {double? height}) {
    return height ?? 1.4;
  }

  /// No Arabic weight bump: both scripts keep the supplied weight.
  static FontWeight getFontWeight(BuildContext context, FontWeight? weight) {
    return weight ?? FontWeight.w400;
  }

  /// Arabic uses 0 tracking; English keeps the supplied tracking.
  static double? getLetterSpacing(BuildContext context, double? spacing) {
    return isArabic(context) ? 0.0 : spacing;
  }

  static double? _resolvedHeight(
    BuildContext context,
    double fontSize,
    double? rawMultiplier,
  ) {
    if (rawMultiplier == null) return null;
    if (!isArabic(context)) return rawMultiplier;
    final pixelHeight = fontSize * rawMultiplier;
    return (pixelHeight + AppTypographyTokens.arabicLineHeightDelta) / fontSize;
  }

  static TextStyle getStyle({
    required BuildContext context,
    double? fontSize,
    Color? color,
    FontWeight? fontWeight,
    double? height,
    String? fontFamily,
    double? letterSpacing,
    TextDecoration? textDecoration,
    List<Shadow>? shadows,
    TextStyle? baseStyle,
  }) {
    final rawSize =
        fontSize ?? baseStyle?.fontSize ?? AppTypographyTokens.bodySize;
    final finalFamily =
        fontFamily ?? baseStyle?.fontFamily ?? AppTypographyTokens.uiFontFamily;
    final finalWeight = getFontWeight(
      context,
      fontWeight ?? baseStyle?.fontWeight,
    );
    final rawHeight = height ?? baseStyle?.height;
    final finalHeight = _resolvedHeight(context, rawSize, rawHeight);
    final finalLetterSpacing = getLetterSpacing(
      context,
      letterSpacing ?? baseStyle?.letterSpacing,
    );
    final defaultColor =
        color ?? baseStyle?.color ?? AppColorTokens.of(context).ink;

    if (baseStyle != null) {
      return baseStyle.copyWith(
        fontSize: rawSize,
        fontFamily: finalFamily,
        fontFamilyFallback: const [AppTypographyTokens.uiFontFamily],
        fontWeight: finalWeight,
        color: defaultColor,
        height: finalHeight,
        letterSpacing: finalLetterSpacing,
        decoration: textDecoration ?? baseStyle.decoration,
        shadows: shadows ?? baseStyle.shadows,
      );
    }

    return TextStyle(
      fontSize: rawSize,
      color: defaultColor,
      fontWeight: finalWeight,
      height: finalHeight,
      fontFamily: finalFamily,
      fontFamilyFallback: const [AppTypographyTokens.uiFontFamily],
      letterSpacing: finalLetterSpacing,
      decoration: textDecoration,
      decorationColor: defaultColor,
      shadows: shadows,
    );
  }
}
