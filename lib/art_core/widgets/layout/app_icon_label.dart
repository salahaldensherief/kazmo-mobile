import 'package:flutter/material.dart';

import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

export 'app_baseline_row.dart';

/// Centres both child boxes on the same horizontal axis, including wrapped labels.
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

    final labelWidget = expandLabel ? Flexible(child: text) : text;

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
