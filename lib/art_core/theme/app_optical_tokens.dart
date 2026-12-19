import 'package:flutter/widgets.dart';
import 'app_typography_tokens.dart';

/// Flutter can select hhea or OS/2 metrics for the same Tajawal file.
/// Measure the active engine instead of choosing a platform by name.
abstract final class AppOpticalTokens {
  static const double capHeightRatio = .633;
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

  /// Whether [rune] belongs to an Arabic Unicode block.
  static bool isArabicRune(int rune) =>
      (rune >= 0x0600 && rune <= 0x06FF) ||
      (rune >= 0xFB50 && rune <= 0xFDFF) ||
      (rune >= 0xFE70 && rune <= 0xFEFF);

  /// Whether [text] contains at least one Arabic character.
  static bool containsArabic(String text) => text.runes.any(isArabicRune);

  /// Signed vertical nudge for a single-line label so its cap-height centre
  /// lands on the row centre. Zero for Arabic (Tajawal's ink is already
  /// centred in the box).
  static double capCentreOffset(String label, double fontSize) =>
      containsArabic(label) ? 0 : _measure(fontSize).offset;

  /// Distance from the top of a single line box to its cap-height centre.
  static double capCentreFromBoxTop(double fontSize) =>
      _measure(fontSize).centre;
  static EdgeInsets labelPadding(
    BuildContext context,
    String label,
    double size,
  ) {
    final dy = capCentreOffset(
      label,
      MediaQuery.textScalerOf(context).scale(size),
    );
    return dy < 0
        ? EdgeInsets.only(bottom: -2 * dy)
        : EdgeInsets.only(top: 2 * dy);
  }
}
