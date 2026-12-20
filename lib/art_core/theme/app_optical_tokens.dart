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

  /// How far a single-line label must move down so its cap-height centre
  /// lands on the row centre. Zero for Arabic (Tajawal's ink is already
  /// centred in the box); `0.1735 em` for Latin and digits.
  static double capCentreOffset(String label, double fontSize) =>
      containsArabic(label) ? 0 : capCentreOffsetRatio * fontSize;

  /// Distance from the top of a line box down to its cap-height centre.
  static double capCentreFromBoxTop(double fontSize) =>
      capCentreFromBoxTopRatio * fontSize;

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

  // The TTF ratios above are not interchangeable with rendered line metrics.
  static final _metrics = <double, ({double centre, double offset})>{};
  static ({double centre, double offset}) _measure(double size) {
    final cached = _metrics[size];
    if (cached != null) return cached;
    final painter = TextPainter(
      text: TextSpan(
        text: 'H',
        style: TextStyle(
          fontFamily: AppTypographyTokens.uiFontFamily,
          fontSize: size,
        ),
      ),
      textDirection: TextDirection.ltr,
      textHeightBehavior: const TextHeightBehavior(
        applyHeightToFirstAscent: false,
        applyHeightToLastDescent: false,
      ),
    )..layout();
    final centre =
        painter.computeDistanceToActualBaseline(TextBaseline.alphabetic) -
        size * capHeightRatio / 2;
    final result = (centre: centre, offset: painter.height / 2 - centre);
    painter.dispose();
    if (_metrics.length >= 64) _metrics.clear();
    return _metrics[size] = result;
  }

  static double renderedCapCentre(double size) => _measure(size).centre;
  static EdgeInsets labelPadding(
    BuildContext context,
    String label,
    double size,
  ) {
    final dy = containsArabic(label)
        ? 0.0
        : _measure(MediaQuery.textScalerOf(context).scale(size)).offset;
    return dy < 0
        ? EdgeInsets.only(bottom: -2 * dy)
        : EdgeInsets.only(top: 2 * dy);
  }
}
