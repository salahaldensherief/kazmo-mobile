import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../feedback/kazmo_progress_bar.dart';
import '../text/app_text.dart';

enum KazmoTierCardVariant { full, compact }

class KazmoTierCard extends StatelessWidget {
  final String tier;
  final String multiplier;
  final String points;
  final String pointsLabel;
  final String nextTierText;
  final double progress;
  final String? progressLabel;
  final KazmoTierCardVariant variant;
  final VoidCallback? onRedeem;

  const KazmoTierCard({
    super.key,
    required this.tier,
    required this.multiplier,
    required this.points,
    required this.pointsLabel,
    required this.nextTierText,
    required this.progress,
    this.progressLabel,
    this.variant = KazmoTierCardVariant.full,
    this.onRedeem,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isFull = variant == KazmoTierCardVariant.full;
    return Container(
      padding: const EdgeInsets.all(AppSpacingTokens.s16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.live,
        borderRadius: AppRadiusTokens.cardBorderRadius,
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            top: -40,
            end: -40,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    tokens.accent.withValues(alpha: 0.45),
                    tokens.accent.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _Pill(
                    text: tier,
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                  const SizedBox(width: AppSpacingTokens.s8),
                  _Pill(
                    text: multiplier,
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                  const Spacer(),
                  if (isFull && onRedeem != null)
                    Semantics(
                      button: true,
                      child: InkResponse(
                        onTap: onRedeem,
                        radius: 24,
                        child: const SizedBox(
                          width: 48,
                          height: 48,
                          child: Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacingTokens.s12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          text: points,
                          variant: AppTextVariant.timer,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        AppText(
                          text: pointsLabel,
                          variant: AppTextVariant.caption,
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: AppText(
                      text: nextTierText,
                      variant: AppTextVariant.bodyStrong,
                      color: Colors.white,
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacingTokens.s12),
              KazmoProgressBar(
                value: progress,
                color: tokens.accent,
                onDarkSurface: true,
              ),
              if (isFull && progressLabel != null) ...[
                const SizedBox(height: AppSpacingTokens.s8),
                AppText(
                  text: progressLabel ?? '',
                  variant: AppTextVariant.caption,
                  color: Colors.white.withValues(alpha: 0.6),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final Color color;

  const _Pill({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s8,
        vertical: AppSpacingTokens.s4,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: AppRadiusTokens.pillBorderRadius,
      ),
      child: AppText(
        text: text,
        variant: AppTextVariant.overline,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
    );
  }
}
