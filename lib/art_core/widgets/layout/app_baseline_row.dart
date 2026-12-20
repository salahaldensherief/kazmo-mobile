import 'package:flutter/material.dart';

import '../../theme/app_spacing_tokens.dart';

/// Baseline-aligned row for Rule B (two or more text widgets on one line,
/// such as price + unit, value + suffix, or label + trailing count).
///
/// Inside a fixed-height container (button, chip, pill), wrap this widget in
/// `Center`/`Align` so the group stays vertically centred while the texts
/// share an alphabetic baseline.
class AppBaselineRow extends StatelessWidget {
  final List<Widget> children;
  final double gap;
  final MainAxisAlignment mainAxisAlignment;
  final MainAxisSize mainAxisSize;
  final TextBaseline textBaseline;

  const AppBaselineRow({
    super.key,
    required this.children,
    this.gap = AppSpacingTokens.s4,
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.mainAxisSize = MainAxisSize.min,
    this.textBaseline = TextBaseline.alphabetic,
  });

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
      textBaseline: textBaseline,
      children: spaced,
    );
  }
}
