import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_optical_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

/// A row that pairs a graphic with a text label on the text's cap line.
///
/// Single-line labels use Rule A: the row stays centre-aligned and the label
/// alone receives the optical nudge, so the leading graphic (and any hit
/// target it carries) is never constrained or moved.
///
/// Multi-line labels use Rule C: the row starts at the top and the leading
/// graphic is pushed down to centre on the first line's cap centre.
class AppIconLabel extends StatelessWidget {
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
    this.leadingBoxExtent,
  });

  /// Leading graphic: icon, SVG, toggle, small image, etc.
  final Widget leading;

  /// The visible square extent of [leading].
  final double leadingExtent;

  /// The label text.
  final String label;

  /// Typographic role for the label.
  final AppTextVariant variant;

  /// Overrides the variant's size when supplied.
  final double? fontSize;

  /// Overrides the variant's weight when supplied.
  final FontWeight? fontWeight;

  /// Overrides the theme ink colour when supplied.
  final Color? color;

  /// Gap between the graphic and the label.
  final double gap;

  /// Maximum number of label lines.
  final int maxLines;

  /// Overflow behaviour passed to [AppText].
  final TextOverflow overflow;

  /// When true, wraps the label in a [Flexible] so it can ellipsize.
  final bool expandLabel;

  /// Optional layout box for a graphic that carries its own hit target (for
  /// example a 48 px KazmoToggle around an 18 px visual box). Defaults to
  /// [leadingExtent].
  final double? leadingBoxExtent;

  double get _effectiveFontSize => fontSize ?? variant.fontSize;

  Widget _buildLeading() {
    final graphic = IconTheme.merge(
      data: IconThemeData(size: leadingExtent),
      child: leading,
    );
    return SizedBox.square(
      dimension: leadingBoxExtent ?? leadingExtent,
      child: Center(child: graphic),
    );
  }

  Widget _buildLabel() {
    return AppText(
      text: label,
      variant: variant,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      maxLines: maxLines,
      overflow: overflow,
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.textScalerOf(context).scale(_effectiveFontSize);
    final leadingWidget = _buildLeading();
    final labelWidget = _buildLabel();

    if (maxLines > 1) {
      final layoutExtent = leadingBoxExtent ?? leadingExtent;
      final delta =
          AppOpticalTokens.capCentreFromBoxTop(size) - layoutExtent / 2;
      final top = math.max(0.0, delta);
      final alignedLabel = Padding(
        padding: EdgeInsets.only(top: math.max(0.0, -delta)),
        child: labelWidget,
      );
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: top),
            child: leadingWidget,
          ),
          SizedBox(width: gap),
          if (expandLabel) Flexible(child: alignedLabel) else alignedLabel,
        ],
      );
    }

    final offset = AppOpticalTokens.capCentreOffset(label, size);
    Widget nudgedLabel = labelWidget;
    if (offset > 0) {
      nudgedLabel = Padding(
        padding: EdgeInsets.only(top: 2 * offset),
        child: labelWidget,
      );
    } else if (offset < 0) {
      nudgedLabel = Padding(
        padding: EdgeInsets.only(bottom: -2 * offset),
        child: labelWidget,
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        leadingWidget,
        SizedBox(width: gap),
        if (expandLabel) Flexible(child: nudgedLabel) else nudgedLabel,
      ],
    );
  }
}

/// A [Row] whose children share one alphabetic baseline (Rule B).
///
/// Use for text beside text (price + unit, value + suffix, label + trailing
/// count). Inside a fixed-height container, wrap this row in a [Center] or
/// [Align] so the group keeps its place while the baselines line up.
class AppBaselineRow extends StatelessWidget {
  const AppBaselineRow({
    super.key,
    required this.children,
    this.gap = 0,
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.mainAxisSize = MainAxisSize.min,
  });

  final List<Widget> children;
  final double gap;
  final MainAxisAlignment mainAxisAlignment;
  final MainAxisSize mainAxisSize;

  @override
  Widget build(BuildContext context) {
    final spaced = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0 && gap > 0) {
        spaced.add(SizedBox(width: gap));
      }
      spaced.add(children[i]);
    }
    return Row(
      mainAxisAlignment: mainAxisAlignment,
      mainAxisSize: mainAxisSize,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: spaced,
    );
  }
}

/// Keeps the existing flex and tap wrappers intact in compound rows.
class OpticalRowLabel extends StatelessWidget {
  const OpticalRowLabel({super.key, required this.child});
  final AppText child;
  @override
  Widget build(BuildContext context) {
    final size =
        child.fontSize ??
        child.style?.fontSize ??
        child.variant?.fontSize ??
        AppTextVariant.body.fontSize;
    return Padding(
      padding: AppOpticalTokens.labelPadding(context, child.text, size),
      child: child,
    );
  }
}

class FirstLineIcon extends StatelessWidget {
  const FirstLineIcon({
    super.key,
    required this.child,
    required this.variant,
    required this.extent,
  });
  final Widget child;
  final AppTextVariant variant;
  final double extent;
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.textScalerOf(context).scale(variant.fontSize);
    return Padding(
      padding: EdgeInsets.only(
        top: math.max(
          0,
          AppOpticalTokens.capCentreFromBoxTop(size) - extent / 2,
        ),
      ),
      child: SizedBox.square(dimension: extent, child: child),
    );
  }
}
