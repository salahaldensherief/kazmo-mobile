import 'package:flutter/material.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';

class HomeBackground extends StatelessWidget {
  const HomeBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    if (!colors.isDark) {
      return ColoredBox(color: colors.canvas);
    }
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(-0.8, -0.8),
          radius: 1.5,
          colors: [colors.accent.withValues(alpha: 0.04), colors.canvas],
        ),
      ),
    );
  }
}
