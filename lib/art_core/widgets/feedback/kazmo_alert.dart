import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

enum KazmoAlertTone { info, warning, danger, success, neutral }

class KazmoAlert extends StatelessWidget {
  final KazmoAlertTone tone;
  final IconData icon;
  final String? title;
  final String body;
  final Widget? action;

  const KazmoAlert({
    super.key,
    required this.tone,
    required this.icon,
    required this.body,
    this.title,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final trailing = action;
    final (soft, strong) = switch (tone) {
      KazmoAlertTone.info => (tokens.accentSoft, tokens.accent),
      KazmoAlertTone.warning => (tokens.warningSoft, tokens.warning),
      KazmoAlertTone.danger => (tokens.dangerSoft, tokens.danger),
      KazmoAlertTone.success => (tokens.successSoft, tokens.success),
      KazmoAlertTone.neutral => (tokens.surfaceSubtle, tokens.ink2),
    };

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacingTokens.s16,
        vertical: AppSpacingTokens.s12,
      ),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: AppRadiusTokens.controlBorderRadius,
        border: Border.all(color: strong.withValues(alpha: 0.24)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, color: strong, size: 18),
          const SizedBox(width: AppSpacingTokens.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  AppText(
                    text: title ?? '',
                    variant: AppTextVariant.label,
                    fontWeight: FontWeight.w700,
                    color: strong,
                  ),
                  const SizedBox(height: AppSpacingTokens.s8),
                ],
                AppText(
                  text: body,
                  variant: AppTextVariant.caption,
                  color: tokens.ink2,
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacingTokens.s8),
            trailing,
          ],
        ],
      ),
    );
  }
}
