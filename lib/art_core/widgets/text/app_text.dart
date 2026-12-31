import 'package:flutter/material.dart';
import 'package:kazmo/art_core/app_strings.dart';

import '../../extension/global_extensions.dart';
import '../../theme/app_optical_tokens.dart';
import '../../theme/app_typography_tokens.dart';
import '../../theme/play_spot_theme.dart';
import 'font_manager.dart';

/// KAZMO typographic roles shared by Arabic and English.
enum AppTextVariant {
  caption(
    AppTypographyTokens.captionSize,
    AppTypographyTokens.captionWeight,
    AppTypographyTokens.captionLineHeight,
  ),
  label(
    AppTypographyTokens.labelSize,
    AppTypographyTokens.labelWeight,
    AppTypographyTokens.labelLineHeight,
  ),
  body(
    AppTypographyTokens.bodySize,
    AppTypographyTokens.bodyWeight,
    AppTypographyTokens.bodyLineHeight,
  ),
  bodyStrong(
    AppTypographyTokens.bodyStrongSize,
    AppTypographyTokens.bodyStrongWeight,
    AppTypographyTokens.bodyStrongLineHeight,
  ),
  subheading(
    AppTypographyTokens.titleSize,
    AppTypographyTokens.titleWeight,
    AppTypographyTokens.titleLineHeight,
  ),
  heading(
    AppTypographyTokens.headingSize,
    AppTypographyTokens.headingWeight,
    AppTypographyTokens.headingLineHeight,
  ),
  display(
    AppTypographyTokens.displaySize,
    AppTypographyTokens.displayWeight,
    AppTypographyTokens.displayLineHeight,
  ),
  price(
    AppTypographyTokens.priceSize,
    AppTypographyTokens.priceWeight,
    AppTypographyTokens.priceLineHeight,
  ),
  overline(
    AppTypographyTokens.overlineSize,
    AppTypographyTokens.overlineWeight,
    AppTypographyTokens.overlineLineHeight,
  ),
  timer(
    AppTypographyTokens.timerDisplaySize,
    AppTypographyTokens.timerDisplayWeight,
    AppTypographyTokens.timerDisplayLineHeight,
  );

  final double fontSize;
  final FontWeight fontWeight;
  final double lineHeightPx;

  const AppTextVariant(this.fontSize, this.fontWeight, this.lineHeightPx);

  double get height => lineHeightPx / fontSize;
}

class AppText extends StatefulWidget {
  final String text;
  final String? fontFamily;
  final double? fontSize;
  final double? height;
  final Color? color;
  final FontWeight? fontWeight;
  final int? maxLines;
  final TextAlign? textAlign;
  final TextDecoration? textDecoration;
  final TextOverflow? overflow;
  final double? textSizeFactor;
  final double? textSizePercentage;
  final TextStyle? style;
  final void Function()? onTap;
  final List<Shadow> shadows;
  final bool showAllTextOnTap;
  final TextDirection? textDirection;
  final String? showMoreText;
  final String? showLessText;
  final TextStyle? showMoreStyle;
  final double? letterSpacing;
  final AppTextVariant? variant;

  const AppText({
    super.key,
    required this.text,
    this.onTap,
    this.fontSize,
    this.height,
    this.color,
    this.fontWeight,
    this.maxLines,
    this.textAlign,
    this.textDecoration,
    this.fontFamily,
    this.overflow,
    this.textSizeFactor,
    this.textSizePercentage,
    this.style,
    this.shadows = const [],
    this.showAllTextOnTap = false,
    this.textDirection,
    this.showMoreText,
    this.showLessText,
    this.showMoreStyle,
    this.letterSpacing,
    this.variant,
  });

  const AppText.caption({
    super.key,
    required this.text,
    this.onTap,
    this.height,
    this.color,
    this.fontWeight,
    this.maxLines,
    this.textAlign,
    this.textDecoration,
    this.fontFamily,
    this.overflow,
    this.textSizeFactor,
    this.textSizePercentage,
    this.style,
    this.shadows = const [],
    this.showAllTextOnTap = false,
    this.textDirection,
    this.showMoreText,
    this.showLessText,
    this.showMoreStyle,
    this.letterSpacing,
  }) : variant = AppTextVariant.caption,
       fontSize = AppTypographyTokens.captionSize;

  const AppText.label({
    super.key,
    required this.text,
    this.onTap,
    this.height,
    this.color,
    this.fontWeight,
    this.maxLines,
    this.textAlign,
    this.textDecoration,
    this.fontFamily,
    this.overflow,
    this.textSizeFactor,
    this.textSizePercentage,
    this.style,
    this.shadows = const [],
    this.showAllTextOnTap = false,
    this.textDirection,
    this.showMoreText,
    this.showLessText,
    this.showMoreStyle,
    this.letterSpacing,
  }) : variant = AppTextVariant.label,
       fontSize = AppTypographyTokens.labelSize;

  const AppText.body({
    super.key,
    required this.text,
    this.onTap,
    this.height,
    this.color,
    this.fontWeight,
    this.maxLines,
    this.textAlign,
    this.textDecoration,
    this.fontFamily,
    this.overflow,
    this.textSizeFactor,
    this.textSizePercentage,
    this.style,
    this.shadows = const [],
    this.showAllTextOnTap = false,
    this.textDirection,
    this.showMoreText,
    this.showLessText,
    this.showMoreStyle,
    this.letterSpacing,
  }) : variant = AppTextVariant.body,
       fontSize = AppTypographyTokens.bodySize;

  const AppText.bodyStrong({
    super.key,
    required this.text,
    this.onTap,
    this.height,
    this.color,
    this.fontWeight,
    this.maxLines,
    this.textAlign,
    this.textDecoration,
    this.fontFamily,
    this.overflow,
    this.textSizeFactor,
    this.textSizePercentage,
    this.style,
    this.shadows = const [],
    this.showAllTextOnTap = false,
    this.textDirection,
    this.showMoreText,
    this.showLessText,
    this.showMoreStyle,
    this.letterSpacing,
  }) : variant = AppTextVariant.bodyStrong,
       fontSize = AppTypographyTokens.bodyStrongSize;

  const AppText.subheading({
    super.key,
    required this.text,
    this.onTap,
    this.height,
    this.color,
    this.fontWeight,
    this.maxLines,
    this.textAlign,
    this.textDecoration,
    this.fontFamily,
    this.overflow,
    this.textSizeFactor,
    this.textSizePercentage,
    this.style,
    this.shadows = const [],
    this.showAllTextOnTap = false,
    this.textDirection,
    this.showMoreText,
    this.showLessText,
    this.showMoreStyle,
    this.letterSpacing,
  }) : variant = AppTextVariant.subheading,
       fontSize = AppTypographyTokens.titleSize;

  const AppText.heading({
    super.key,
    required this.text,
    this.onTap,
    this.height,
    this.color,
    this.fontWeight,
    this.maxLines,
    this.textAlign,
    this.textDecoration,
    this.fontFamily,
    this.overflow,
    this.textSizeFactor,
    this.textSizePercentage,
    this.style,
    this.shadows = const [],
    this.showAllTextOnTap = false,
    this.textDirection,
    this.showMoreText,
    this.showLessText,
    this.showMoreStyle,
    this.letterSpacing,
  }) : variant = AppTextVariant.heading,
       fontSize = AppTypographyTokens.headingSize;

  const AppText.display({
    super.key,
    required this.text,
    this.onTap,
    this.height,
    this.color,
    this.fontWeight,
    this.maxLines,
    this.textAlign,
    this.textDecoration,
    this.fontFamily,
    this.overflow,
    this.textSizeFactor,
    this.textSizePercentage,
    this.style,
    this.shadows = const [],
    this.showAllTextOnTap = false,
    this.textDirection,
    this.showMoreText,
    this.showLessText,
    this.showMoreStyle,
    this.letterSpacing,
  }) : variant = AppTextVariant.display,
       fontSize = AppTypographyTokens.displaySize;

  const AppText.price({
    super.key,
    required this.text,
    this.onTap,
    this.height,
    this.color,
    this.fontWeight,
    this.maxLines,
    this.textAlign,
    this.textDecoration,
    this.fontFamily,
    this.overflow,
    this.textSizeFactor,
    this.textSizePercentage,
    this.style,
    this.shadows = const [],
    this.showAllTextOnTap = false,
    this.textDirection,
    this.showMoreText,
    this.showLessText,
    this.showMoreStyle,
    this.letterSpacing,
  }) : variant = AppTextVariant.price,
       fontSize = AppTypographyTokens.priceSize;

  const AppText.overline({
    super.key,
    required this.text,
    this.onTap,
    this.height,
    this.color,
    this.fontWeight,
    this.maxLines,
    this.textAlign,
    this.textDecoration,
    this.fontFamily,
    this.overflow,
    this.textSizeFactor,
    this.textSizePercentage,
    this.style,
    this.shadows = const [],
    this.showAllTextOnTap = false,
    this.textDirection,
    this.showMoreText,
    this.showLessText,
    this.showMoreStyle,
    this.letterSpacing,
  }) : variant = AppTextVariant.overline,
       fontSize = AppTypographyTokens.overlineSize;

  const AppText.timer({
    super.key,
    required this.text,
    this.onTap,
    this.height,
    this.color,
    this.fontWeight,
    this.maxLines,
    this.textAlign,
    this.textDecoration,
    this.fontFamily,
    this.overflow,
    this.textSizeFactor,
    this.textSizePercentage,
    this.style,
    this.shadows = const [],
    this.showAllTextOnTap = false,
    this.textDirection,
    this.showMoreText,
    this.showLessText,
    this.showMoreStyle,
    this.letterSpacing,
  }) : variant = AppTextVariant.timer,
       fontSize = AppTypographyTokens.timerDisplaySize;

  /// Resolves the effective [TextStyle] for [context] via [FontsManager].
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
    return FontsManager.getStyle(
      context: context,
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
      height: height,
      fontFamily: fontFamily,
      letterSpacing: letterSpacing,
      textDecoration: textDecoration,
      shadows: shadows,
      baseStyle: baseStyle,
    );
  }

  @override
  State<AppText> createState() => _AppTextState();
}

class _AppTextState extends State<AppText> {
  bool _showAll = false;

  void _handleTap() {
    if (widget.showAllTextOnTap) {
      setState(() {
        _showAll = !_showAll;
      });
    }
    widget.onTap?.call();
  }

  TextStyle _getTextStyle() {
    final activeVariant = widget.variant;
    if (activeVariant != null) {
      return _variantStyle(activeVariant);
    }
    return AppText.getStyle(
      context: context,
      fontSize: widget.fontSize,
      color: widget.color,
      fontWeight: widget.fontWeight,
      height: widget.height,
      fontFamily: widget.fontFamily,
      letterSpacing: widget.letterSpacing,
      textDecoration: widget.textDecoration,
      shadows: widget.shadows,
      baseStyle: widget.style,
    );
  }

  TextStyle _variantStyle(AppTextVariant variant) {
    final isArabic =
        Directionality.of(context).name == 'rtl' ||
        FontsManager.isArabic(context);
    final colors = PlaySpotColors.of(context);
    var style = switch (variant) {
      AppTextVariant.caption => AppTypographyTokens.caption(
        isArabic: isArabic,
        color: colors.ink,
      ),
      AppTextVariant.label => AppTypographyTokens.label(
        isArabic: isArabic,
        color: colors.ink,
      ),
      AppTextVariant.body => AppTypographyTokens.body(
        isArabic: isArabic,
        color: colors.ink,
      ),
      AppTextVariant.bodyStrong => AppTypographyTokens.bodyStrong(
        isArabic: isArabic,
        color: colors.ink,
      ),
      AppTextVariant.subheading => AppTypographyTokens.title(
        isArabic: isArabic,
        color: colors.ink,
      ),
      AppTextVariant.heading => AppTypographyTokens.heading(
        isArabic: isArabic,
        color: colors.ink,
      ),
      AppTextVariant.display => AppTypographyTokens.display(
        isArabic: isArabic,
        color: colors.ink,
      ),
      AppTextVariant.price => AppTypographyTokens.price(
        isArabic: isArabic,
        color: colors.ink,
      ),
      AppTextVariant.overline => AppTypographyTokens.overline(
        isArabic: isArabic,
        color: colors.ink,
      ),
      AppTextVariant.timer => AppTypographyTokens.timerDisplay(
        isArabic: isArabic,
        color: colors.ink,
      ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    };

    if (widget.color != null) style = style.copyWith(color: widget.color);
    if (widget.fontFamily != null) {
      style = style.copyWith(fontFamily: widget.fontFamily);
    }
    if (widget.fontSize != null && widget.fontSize != variant.fontSize) {
      style = style.copyWith(
        fontSize: widget.fontSize,
        height: widget.height ?? variant.height,
      );
    } else if (widget.height != null) {
      style = style.copyWith(height: widget.height);
    }
    if (widget.fontWeight != null) {
      style = style.copyWith(fontWeight: widget.fontWeight);
    }
    if (widget.letterSpacing != null) {
      style = style.copyWith(letterSpacing: widget.letterSpacing);
    }
    if (widget.textDecoration != null) {
      style = style.copyWith(
        decoration: widget.textDecoration,
        decorationColor: widget.color ?? colors.ink,
      );
    }
    if (widget.shadows.isNotEmpty) {
      style = style.copyWith(shadows: widget.shadows);
    }
    if (widget.style != null) {
      style = style.merge(widget.style);
    }
    return style;
  }

  bool _isTextOverflowing(
    String text,
    TextStyle style,
    int maxLines,
    double maxWidth,
  ) {
    final textPainter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: maxLines,
      textDirection: widget.textDirection ?? _getTextDirection(),
    );
    textPainter.layout(maxWidth: maxWidth);
    return textPainter.didExceedMaxLines;
  }

  @override
  Widget build(BuildContext context) {
    final textStyle = _getTextStyle().copyWith(
      leadingDistribution: TextLeadingDistribution.even,
    );
    const heightBehavior = TextHeightBehavior(
      applyHeightToFirstAscent: false,
      applyHeightToLastDescent: false,
      leadingDistribution: TextLeadingDistribution.even,
    );
    final displayText = widget.text.isNotNullOrEmptyX ? widget.text : "";

    final maxLines = widget.maxLines;
    if (widget.showAllTextOnTap && maxLines != null) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final isOverflowing = _isTextOverflowing(
            displayText,
            textStyle,
            maxLines,
            constraints.maxWidth,
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: _handleTap,
                child: Text(
                  displayText,
                  style: textStyle,
                  textHeightBehavior: heightBehavior,
                  maxLines: _showAll ? null : widget.maxLines,
                  overflow: _showAll
                      ? TextOverflow.visible
                      : (widget.overflow ?? TextOverflow.ellipsis),
                  textAlign: widget.textAlign ?? TextAlign.start,
                  textDirection: widget.textDirection,
                ),
              ),

              if (isOverflowing) ...[
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: _handleTap,
                  child: Text(
                    _showAll
                        ? (widget.showLessText ?? AppStrings.showLess)
                        : (widget.showMoreText ?? AppStrings.showMore),
                    style:
                        widget.showMoreStyle ??
                        textStyle.copyWith(
                          color: PlaySpotColors.of(context).accent,
                          fontWeight: FontWeight.bold,
                          decoration: TextDecoration.underline,
                          decorationThickness: 0.5,
                        ),
                    textAlign: widget.textAlign ?? TextAlign.start,
                  ),
                ),
              ],
            ],
          );
        },
      );
    }

    final textWidget = Text(
      displayText,
      style: textStyle,
      textHeightBehavior: heightBehavior,
      maxLines: widget.maxLines,
      overflow: widget.maxLines != null
          ? (widget.overflow ?? TextOverflow.ellipsis)
          : widget.overflow,
      textAlign: widget.textAlign ?? TextAlign.start,
      textDirection: widget.textDirection,
    );
    final effectiveFontFamily =
        textStyle.fontFamily ?? AppTypographyTokens.uiFontFamily;
    final effectiveFontSize =
        textStyle.fontSize ?? AppTypographyTokens.bodySize;
    final opticalOffsetY =
        effectiveFontFamily == AppTypographyTokens.uiFontFamily &&
            displayText.isNotEmpty
        ? AppOpticalTokens.renderedCapCentreOffset(
            context: context,
            label: displayText,
            fontSize: effectiveFontSize,
            fontWeight: textStyle.fontWeight ?? FontWeight.w400,
            height: textStyle.height,
          )
        : 0.0;
    final alignedText = opticalOffsetY > 0
        ? Transform.translate(
            offset: Offset(0, opticalOffsetY),
            child: textWidget,
          )
        : textWidget;
    if (widget.onTap == null) return alignedText;
    return InkWell(onTap: widget.onTap, child: alignedText);
  }

  TextDirection _getTextDirection() {
    final explicitDirection = widget.textDirection;
    if (explicitDirection != null) {
      return explicitDirection;
    }

    if (widget.text.isEmpty) {
      return TextDirection.ltr;
    }

    int checkedLetters = 0;
    int arabicCount = 0;

    for (final rune in widget.text.runes) {
      // ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚ÂªÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â¬ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â§ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â¡ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¾ ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â§ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¾ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â¦ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â³ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â§ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€šÃ‚ÂÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â§ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Âª ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€¹Ã¢â‚¬Â ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â§ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¾ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â£ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â±ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â§ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â¦ ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€¹Ã¢â‚¬Â ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â§ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¾ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â±ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â¦ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€¹Ã¢â‚¬Â ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â²
      if ((rune >= 0x0041 && rune <= 0x005A) || // A-Z
          (rune >= 0x0061 && rune <= 0x007A) || // a-z
          (rune >= 0x0600 && rune <= 0x06FF) || // Arabic
          (rune >= 0xFB50 && rune <= 0xFDFF) || // Arabic Presentation Forms-A
          (rune >= 0xFE70 && rune <= 0xFEFF)) {
        // Arabic Presentation Forms-B

        checkedLetters++;

        // ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¾ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€¹Ã¢â‚¬Â  ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â§ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¾ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â­ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â±ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€šÃ‚Â ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â¹ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â±ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â¨ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€¦Ã‚
        if ((rune >= 0x0600 && rune <= 0x06FF) ||
            (rune >= 0xFB50 && rune <= 0xFDFF) ||
            (rune >= 0xFE70 && rune <= 0xFEFF)) {
          arabicCount++;
        }

        // ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€¹Ã¢â‚¬Â ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€šÃ‚Â ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â¨ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â¹ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â¯ 3 ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â­ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â±ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€¹Ã¢â‚¬Â ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€šÃ‚Â
        if (checkedLetters == 3) break;
      }
    }

    // ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¾ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€¹Ã¢â‚¬Â  ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â­ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â±ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€šÃ‚Â ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€¹Ã¢â‚¬Â ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â§ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â­ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â¯ ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â¹ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¾ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â° ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â§ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¾ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â£ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¾ ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â¹ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â±ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â¨ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€¦Ã‚Â  ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â¦ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â  ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â£ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€¹Ã¢â‚¬Â ÃƒÆ’Ã¢â€žÂ¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¾ 3
    return arabicCount > 0 ? TextDirection.rtl : TextDirection.ltr;
  }
}
