import 'package:flutter/widgets.dart';

import 'app_typography_tokens.dart';

/// Vertical-alignment constants measured from the Tajawal TTFs
/// (`unitsPerEm = 1000`, `hhea.ascender = 643`, `hhea.descender = -357`,
/// `OS/2.sCapHeight = 633`).
///
/// Re-measure these if the UI font family or the font files change.
abstract final class AppOpticalTokens {
  static const double ascentRatio = 0.643;
  static const double descentRatio = 0.357;
  static const double capHeightRatio = 0.633;

  /// Distance from a single line box's centre up to its cap-height centre,
  /// as a multiple of `fontSize`.
  ///
  /// `0.633 / 2 - (0.643 - 0.357) / 2 = 0.1735`.
  static const double capCentreOffsetRatio =
      capHeightRatio / 2 - (ascentRatio - descentRatio) / 2;

  /// Distance from the top of a line box down to its cap-height centre,
  /// as a multiple of `fontSize`.
  ///
  /// `0.643 - 0.633 / 2 = 0.3265`.
  static const double capCentreFromBoxTopRatio =
      ascentRatio - capHeightRatio / 2;

  /// Theoretical TTF offset (`0.1735 em` on `hhea` platforms like Android/iOS).
  static double capCentreOffset(String label, double fontSize) =>
      containsArabic(label) ? 0 : capCentreOffsetRatio * fontSize;

  /// Distance from the top of a line box down to its cap-height centre.
  static double capCentreFromBoxTop(double fontSize) =>
      capCentreFromBoxTopRatio * fontSize;

  static final Map<(double, FontWeight, double?), double> _runtimeCache = {};

  /// Measures the actual runtime vertical offset between the active platform's
  /// rendered `Tajawal` line-box centre and its Latin cap-height centre.
  ///
  /// Because Android/iOS use `hhea` metrics (`+643 / -357`, shifting Latin ~2.2 px
  /// upward) while Windows DirectWrite uses `OS/2.usWinAscent` (`+1016 / -375`),
  /// measuring the live `TextPainter` yields exact visual centring on every
  /// platform without overshooting.
  static double renderedCapCentreOffset({
    required BuildContext context,
    required String label,
    required double fontSize,
    FontWeight fontWeight = FontWeight.w400,
    double? height,
  }) {
    if (label.isEmpty || containsArabic(label)) return 0.0;
    final scaledSize = MediaQuery.textScalerOf(context).scale(fontSize);
    final key = (scaledSize, fontWeight, height);
    final cached = _runtimeCache[key];
    if (cached != null) return cached;

    final painter = TextPainter(
      text: TextSpan(
        text: 'H',
        style: TextStyle(
          fontFamily: AppTypographyTokens.uiFontFamily,
          fontSize: scaledSize,
          fontWeight: fontWeight,
          height: height,
          leadingDistribution: TextLeadingDistribution.even,
        ),
      ),
      textDirection: TextDirection.ltr,
      textHeightBehavior: const TextHeightBehavior(
        applyHeightToFirstAscent: false,
        applyHeightToLastDescent: false,
        leadingDistribution: TextLeadingDistribution.even,
      ),
    )..layout();

    final baseline = painter.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    final capCentre = baseline - scaledSize * capHeightRatio / 2;
    final boxCentre = painter.height / 2;
    final delta = boxCentre - capCentre;
    painter.dispose();

    // Clamp tiny sub-pixel noise to 0 and never shift upward.
    final result = delta > 0.25 ? delta : 0.0;
    if (_runtimeCache.length >= 128) _runtimeCache.clear();
    return _runtimeCache[key] = result;
  }

  /// Convenience wrapper that extracts font size, weight, and line height
  /// directly from a role-based [TextStyle].
  static double renderedCapCentreOffsetForStyle({
    required BuildContext context,
    required String label,
    required TextStyle style,
  }) => renderedCapCentreOffset(
    context: context,
    label: label,
    fontSize: style.fontSize ?? AppTypographyTokens.bodySize,
    fontWeight: style.fontWeight ?? FontWeight.w400,
    height: style.height,
  );

  /// Returns `true` if [text] contains any Arabic character within the first
  /// three letter runes (`0x0600-0x06FF`, `0xFB50-0xFDFF`, `0xFE70-0xFEFF`).
  ///
  /// Shared by [AppOpticalTokens.capCentreOffset] and `AppText`.
  static bool containsArabic(String text) {
    if (text.isEmpty) return false;
    var checkedLetters = 0;
    var arabicCount = 0;
    for (final rune in text.runes) {
      final isLatin =
          (rune >= 0x0041 && rune <= 0x005A) ||
          (rune >= 0x0061 && rune <= 0x007A);
      final isArabic =
          (rune >= 0x0600 && rune <= 0x06FF) ||
          (rune >= 0xFB50 && rune <= 0xFDFF) ||
          (rune >= 0xFE70 && rune <= 0xFEFF);
      if (isLatin || isArabic) {
        checkedLetters++;
        if (isArabic) arabicCount++;
        if (checkedLetters == 3) break;
      }
    }
    return arabicCount > 0;
  }
}
