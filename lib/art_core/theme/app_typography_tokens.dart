import 'package:flutter/material.dart';

/// Target typography scale tokens from `ui-handoff/02-tokens.md`.
///
/// Tajawal is the UI font family; Orbitron is reserved for the wordmark only.
/// Arabic line heights add 2 px and use 0 letter spacing.
abstract final class AppTypographyTokens {
  static const String uiFontFamily = 'Tajawal';
  static const String wordmarkFontFamily = 'Orbitron';

  static const double arabicLineHeightDelta = 2.0;
  static const double arabicLetterSpacing = 0.0;

  // ─── Display (30 / 38 / 700 — SHARED) ────────────────────────────────────
  static const double displaySize = 30.0;
  static const double displayLineHeight = 38.0;
  static const FontWeight displayWeight = FontWeight.w700;

  // ─── Heading (22 / 30 / 700 — SHARED) ────────────────────────────────────
  static const double headingSize = 22.0;
  static const double headingLineHeight = 30.0;
  static const FontWeight headingWeight = FontWeight.w700;

  // ─── Title / Card (17.5 / 24 / 600 — SHARED) ─────────────────────────────
  static const double titleSize = 17.5;
  static const double titleLineHeight = 24.0;
  static const FontWeight titleWeight = FontWeight.w600;

  // ─── Subtitle (16 / 22 / 600 — DASHBOARD) ────────────────────────────────
  static const double subtitleSize = 16.0;
  static const double subtitleLineHeight = 22.0;
  static const FontWeight subtitleWeight = FontWeight.w600;

  // ─── Body (15 / 22 / 400 — SHARED) ───────────────────────────────────────
  static const double bodySize = 15.0;
  static const double bodyLineHeight = 22.0;
  static const FontWeight bodyWeight = FontWeight.w400;

  // ─── Body Strong (15 / 22 / 600 — SHARED) ────────────────────────────────
  static const double bodyStrongSize = 15.0;
  static const double bodyStrongLineHeight = 22.0;
  static const FontWeight bodyStrongWeight = FontWeight.w600;

  // ─── Price (19.5 / 26 / 700 — SHARED) ────────────────────────────────────
  static const double priceSize = 19.5;
  static const double priceLineHeight = 26.0;
  static const FontWeight priceWeight = FontWeight.w700;

  // ─── Label (14 / 18 / 600 — SHARED) ──────────────────────────────────────
  static const double labelSize = 14.0;
  static const double labelLineHeight = 18.0;
  static const FontWeight labelWeight = FontWeight.w600;

  // ─── Caption (13 / 20 / 400 — SHARED) ────────────────────────────────────
  static const double captionSize = 13.0;
  static const double captionLineHeight = 20.0;
  static const FontWeight captionWeight = FontWeight.w400;

  // ─── Overline (12 / 16 / 600 — SHARED) ───────────────────────────────────
  static const double overlineSize = 12.0;
  static const double overlineLineHeight = 16.0;
  static const FontWeight overlineWeight = FontWeight.w600;

  // ─── Timer / Points Display (29 / 37 / 700 — MOBILE) ─────────────────────
  static const double timerDisplaySize = 29.0;
  static const double timerDisplayLineHeight = 37.0;
  static const FontWeight timerDisplayWeight = FontWeight.w700;

  // ─── Wordmark (Orbitron 30; large 34 — SHARED) ───────────────────────────
  // Compact section headings, onboarding titles and the live session clock.
  static const double sectionHeadingSize = 19.5;
  static const double featureTitleSize = 25;
  static const double liveClockSize = 33;

  static const double wordmarkSize = 30.0;
  static const double wordmarkLargeSize = 34.0;
  static const FontWeight wordmarkWeight = FontWeight.w700;

  /// Converts a pixel line height into Flutter's [TextStyle.height] multiplier,
  /// applying the +2 px Arabic line-height rule when [isArabic] is true.
  static double lineHeightMultiplier(
    double fontSize,
    double lineHeightPx, {
    bool isArabic = false,
  }) {
    final effectivePx = isArabic
        ? lineHeightPx + arabicLineHeightDelta
        : lineHeightPx;
    return effectivePx / fontSize;
  }

  static TextStyle display({bool isArabic = false, Color? color}) =>
      _uiStyle(displaySize, displayLineHeight, displayWeight, isArabic, color);

  static TextStyle heading({bool isArabic = false, Color? color}) =>
      _uiStyle(headingSize, headingLineHeight, headingWeight, isArabic, color);

  static TextStyle title({bool isArabic = false, Color? color}) =>
      _uiStyle(titleSize, titleLineHeight, titleWeight, isArabic, color);

  /// Scope: DASHBOARD
  static TextStyle subtitle({bool isArabic = false, Color? color}) => _uiStyle(
    subtitleSize,
    subtitleLineHeight,
    subtitleWeight,
    isArabic,
    color,
  );

  static TextStyle body({bool isArabic = false, Color? color}) =>
      _uiStyle(bodySize, bodyLineHeight, bodyWeight, isArabic, color);

  static TextStyle bodyStrong({bool isArabic = false, Color? color}) =>
      _uiStyle(
        bodyStrongSize,
        bodyStrongLineHeight,
        bodyStrongWeight,
        isArabic,
        color,
      );

  static TextStyle price({bool isArabic = false, Color? color}) =>
      _uiStyle(priceSize, priceLineHeight, priceWeight, isArabic, color);

  static TextStyle label({bool isArabic = false, Color? color}) =>
      _uiStyle(labelSize, labelLineHeight, labelWeight, isArabic, color);

  static TextStyle caption({bool isArabic = false, Color? color}) =>
      _uiStyle(captionSize, captionLineHeight, captionWeight, isArabic, color);

  static TextStyle overline({bool isArabic = false, Color? color}) => _uiStyle(
    overlineSize,
    overlineLineHeight,
    overlineWeight,
    isArabic,
    color,
  );

  /// Scope: MOBILE
  static TextStyle timerDisplay({bool isArabic = false, Color? color}) =>
      _uiStyle(
        timerDisplaySize,
        timerDisplayLineHeight,
        timerDisplayWeight,
        isArabic,
        color,
      );

  /// Scope: MOBILE — onboarding / auth hero title (24 / 32 / 700)
  static TextStyle featureTitle({bool isArabic = false, Color? color}) =>
      _uiStyle(featureTitleSize, 32.0, FontWeight.w700, isArabic, color);

  /// Scope: MOBILE — active session live countdown clock (32 / 40 / 700, tabular)
  static TextStyle liveClock({bool isArabic = false, Color? color}) => _uiStyle(
    liveClockSize,
    40.0,
    FontWeight.w700,
    isArabic,
    color,
  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static TextStyle wordmark({Color? color}) => TextStyle(
    fontFamily: wordmarkFontFamily,
    fontSize: wordmarkSize,
    fontWeight: wordmarkWeight,
    color: color,
  );

  static TextStyle wordmarkLarge({Color? color}) => TextStyle(
    fontFamily: wordmarkFontFamily,
    fontSize: wordmarkLargeSize,
    fontWeight: wordmarkWeight,
    color: color,
  );

  static TextStyle _uiStyle(
    double fontSize,
    double lineHeightPx,
    FontWeight fontWeight,
    bool isArabic,
    Color? color,
  ) {
    return TextStyle(
      fontFamily: uiFontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: lineHeightMultiplier(fontSize, lineHeightPx, isArabic: isArabic),
      letterSpacing: isArabic ? arabicLetterSpacing : null,
      color: color,
    );
  }
}
