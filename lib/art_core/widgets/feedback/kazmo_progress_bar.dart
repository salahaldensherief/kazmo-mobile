import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_radius_tokens.dart';

class KazmoProgressBar extends StatelessWidget {
  final double value;
  final Color? color;
  final bool onDarkSurface;

  const KazmoProgressBar({
    super.key,
    required this.value,
    this.color,
    this.onDarkSurface = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final fill = color ?? tokens.accent;
    final track = onDarkSurface
        ? Colors.white.withValues(alpha: 0.18)
        : tokens.surfaceSubtle;
    return ClipRRect(
      borderRadius: AppRadiusTokens.pillBorderRadius,
      child: SizedBox(
        height: AppSpacingTokens.s8,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: track),
            FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: value.clamp(0.0, 1.0),
              child: ColoredBox(color: fill),
            ),
          ],
        ),
      ),
    );
  }
}
