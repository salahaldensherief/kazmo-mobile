import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

class KazmoCountdownBanner extends StatelessWidget {
  final String label;
  final String timerText;
  final String? note;
  final bool expired;

  const KazmoCountdownBanner({
    super.key,
    required this.label,
    required this.timerText,
    this.note,
    this.expired = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final tone = expired ? tokens.danger : tokens.warning;
    final soft = expired ? tokens.dangerSoft : tokens.warningSoft;

    return Container(
      padding: const EdgeInsets.all(AppSpacingTokens.s12),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: AppRadiusTokens.cardBorderRadius,
        border: Border.all(
          color: tone.withValues(alpha: expired ? 0.30 : 0.24),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                expired ? Icons.warning_amber_rounded : Icons.schedule_rounded,
                color: tone,
                size: 18,
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              Expanded(
                child: AppText(
                  text: label,
                  variant: AppTextVariant.overline,
                  fontWeight: FontWeight.w700,
                  color: tone,
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              Directionality(
                textDirection: TextDirection.ltr,
                child: AppText(
                  text: timerText,
                  variant: AppTextVariant.label,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                  style: const TextStyle(
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          if (note case final message? when message.isNotEmpty) ...[
            const SizedBox(height: AppSpacingTokens.s4),
            AppText(
              text: message,
              variant: AppTextVariant.caption,
              color: tokens.ink2,
            ),
          ],
        ],
      ),
    );
  }
}
