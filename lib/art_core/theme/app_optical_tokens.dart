import 'package:flutter/widgets.dart';

/// Vertical-alignment constants for the UI font family (Tajawal).
///
/// The raw TTF `hhea` tables say `ascender = 643`, `descender = -357` and
/// `OS/2.sCapHeight = 633` per 1000 units (with a 200 unit line gap). Flutter's
/// text engine does not use those values for line boxes: because Tajawal does
/// not set `USE_TYPO_METRICS`, Skia lays out single lines with the OS/2 win
/// metrics (`usWinAscent = 1016`, `usWinDescent = 375` for Regular/Medium;
/// `1065 / 411` for Bold/ExtraBold). Those are the metrics measured from the
/// rendered `RenderParagraph` in `test/features/auth/social_row_alignment_test.dart`.
///
/// `AppText` disables `applyHeightToFirstAscent` / `applyHeightToLastDescent`,
/// so a single line's box height is the font's win-metric line height and its
/// baseline sits at [ascentRatio] * fontSize from the top of the box.
///
/// Re-measure these if the UI font family, font files or Flutter's text layout
/// change.
abstract final class AppOpticalTokens {
  /// Raw `hhea` ratios from the TTFs (not used for Flutter line boxes).
  static const double hheaAscentRatio = 0.643;
  static const double hheaDescentRatio = 0.357;

  /// OS/2 win-metric line-box ratios used by Flutter's Skia text layout for
  /// the regular/medium faces (body, label, caption, overline, button text).
  static const double ascentRatio = 1.016;
  static const double descentRatio = 0.375;

  /// `OS/2.sCapHeight` ratio (633 / 1000).
  static const double capHeightRatio = 0.633;

  /// Signed distance from a single line box's centre up to its cap-height
  /// centre, as a multiple of fontSize:
  /// `capHeight/2 - (ascent - descent)/2 = 0.3165 - 0.3205 = -0.004`.
  ///
  /// Positive means the cap centre sits above the box centre (the label must
  /// move down); negative means it sits below (the label must move up).
  static const double capCentreOffsetRatio =
      capHeightRatio / 2 - (ascentRatio - descentRatio) / 2;

  /// Distance from the top of a line box down to its cap-height centre:
  /// `ascent - capHeight/2 = 1.016 - 0.3165 = 0.6995`.
  static const double capCentreFromBoxTopRatio =
      ascentRatio - capHeightRatio / 2;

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
      containsArabic(label) ? 0 : capCentreOffsetRatio * fontSize;

  /// Distance from the top of a single line box to its cap-height centre.
  static double capCentreFromBoxTop(double fontSize) =>
      capCentreFromBoxTopRatio * fontSize;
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
