import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

enum KazmoStatTileTone { standard, darkTranslucent }

class KazmoStatTile extends StatelessWidget {
  final String value;
  final String label;
  final KazmoStatTileTone tone;
  final bool accent;

  const KazmoStatTile({
    super.key,
    required this.value,
    required this.label,
    this.tone = KazmoStatTileTone.standard,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final dark = tone == KazmoStatTileTone.darkTranslucent;
    final valueColor = dark
        ? (accent ? tokens.warning : Colors.white)
        : (accent ? tokens.accent : tokens.ink);
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacingTokens.s12,
        horizontal: AppSpacingTokens.s12,
      ),
      decoration: BoxDecoration(
        color: dark ? Colors.white.withValues(alpha: 0.08) : tokens.surface,
        borderRadius: AppRadiusTokens.controlBorderRadius,
        border: Border.all(
          color: dark ? Colors.white.withValues(alpha: 0.12) : tokens.border,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppText(
            text: value,
            variant: dark ? AppTextVariant.price : AppTextVariant.subheading,
            fontWeight: FontWeight.w700,
            color: valueColor,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          AppText(
            text: label,
            variant: AppTextVariant.overline,
            color: dark ? Colors.white.withValues(alpha: 0.6) : tokens.ink2,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
