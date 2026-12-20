import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_optical_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

export 'app_baseline_row.dart';

/// Optically aligned graphic + label row implementing Rules A, C, and D.
///
/// - **Rule A (`maxLines == 1`):** keeps the row centre-aligned and nudges the
///   label using the active font metrics and system scale so the
///   cap-height centre lands on the leading graphic's centre.
/// - **Rule C (`maxLines > 1`):** aligns to `CrossAxisAlignment.start` and
///   offsets the graphic or label to align the first line with the graphic.
/// - **Rule D:** constrains the leading graphic with `IconTheme(size: ...)` and
///   a fixed square box using raw logical doubles (never ScreenUtil).
class AppIconLabel extends StatelessWidget {
  final Widget leading;
  final double leadingExtent;
  final String label;
  final AppTextVariant variant;
  final double? fontSize;
  final FontWeight? fontWeight;
  final Color? color;
  final double gap;
  final int maxLines;
  final TextOverflow overflow;
  final bool expandLabel;
  final MainAxisSize mainAxisSize;
  final MainAxisAlignment mainAxisAlignment;

  const AppIconLabel({
    super.key,
    required this.leading,
    required this.leadingExtent,
    required this.label,
    this.variant = AppTextVariant.label,
    this.fontSize,
    this.fontWeight,
    this.color,
    this.gap = AppSpacingTokens.s8,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
    this.expandLabel = false,
    this.mainAxisSize = MainAxisSize.min,
    this.mainAxisAlignment = MainAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveFontSize = fontSize ?? variant.fontSize;
    final text = AppText(
      text: label,
      variant: variant,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      maxLines: maxLines,
      overflow: overflow,
    );

    final themedLeading = IconTheme.merge(
      data: IconThemeData(size: leadingExtent),
      child: SizedBox.square(
        dimension: leadingExtent,
        child: Center(child: leading),
      ),
    );

    if (maxLines > 1) {
      final delta =
          AppOpticalTokens.renderedCapCentre(
            MediaQuery.textScalerOf(context).scale(effectiveFontSize),
          ) -
          leadingExtent / 2;
      final topOffset = math.max(0.0, delta);
      final aligned = Padding(
        padding: EdgeInsets.only(top: math.max(0.0, -delta)),
        child: text,
      );
      final labelWidget = expandLabel ? Flexible(child: aligned) : aligned;
      return Row(
        mainAxisSize: mainAxisSize,
        mainAxisAlignment: mainAxisAlignment,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: topOffset),
            child: themedLeading,
          ),
          SizedBox(width: gap),
          labelWidget,
        ],
      );
    }

    final nudgedText = Padding(
      padding: AppOpticalTokens.labelPadding(context, label, effectiveFontSize),
      child: text,
    );
    final labelWidget = expandLabel ? Flexible(child: nudgedText) : nudgedText;

    return Row(
      mainAxisSize: mainAxisSize,
      mainAxisAlignment: mainAxisAlignment,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        themedLeading,
        SizedBox(width: gap),
        labelWidget,
      ],
    );
  }
}
