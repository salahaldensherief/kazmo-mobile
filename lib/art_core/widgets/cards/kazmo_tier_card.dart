import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_optical_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../feedback/kazmo_progress_bar.dart';
import '../layout/app_icon_label.dart';
import '../text/app_text.dart';

enum KazmoTierCardVariant { full, compact }

enum KazmoLoyaltyTier { bronze, silver, gold, platinum }

class KazmoTierCard extends StatelessWidget {
  final String tier;
  final KazmoLoyaltyTier? tierStyle;
  final String multiplier;
  final String points;
  final String pointsLabel;
  final String nextTierText;
  final double progress;
  final String? progressLabel;
  final String? progressTrailingLabel;
  final String? redeemLabel;
  final KazmoTierCardVariant variant;
  final VoidCallback? onRedeem;

  const KazmoTierCard({
    super.key,
    required this.tier,
    this.tierStyle,
    required this.multiplier,
    required this.points,
    required this.pointsLabel,
    required this.nextTierText,
    required this.progress,
    this.progressLabel,
    this.progressTrailingLabel,
    this.redeemLabel,
    this.variant = KazmoTierCardVariant.full,
    this.onRedeem,
  });

  Color? _tierAccentColor() => switch (tierStyle) {
    KazmoLoyaltyTier.bronze => const Color(0xFFCD7F32),
    KazmoLoyaltyTier.silver => const Color(0xFFCBD5E1),
    KazmoLoyaltyTier.gold => const Color(0xFFF59E0B),
    KazmoLoyaltyTier.platinum => const Color(0xFF38BDF8),
    null => null,
  };

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isFull = variant == KazmoTierCardVariant.full;
    final tierAccent = _tierAccentColor();

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.live,
        borderRadius: AppRadiusTokens.cardBorderRadius,
        border: tierAccent == null
            ? null
            : Border.all(color: tierAccent.withValues(alpha: 0.42), width: 1.2),
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            top: -48,
            end: -48,
            child: IgnorePointer(
              child: Container(
                width: 190,
                height: 190,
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
          ),
          if (tierAccent != null)
            PositionedDirectional(
              bottom: -64,
              start: -44,
              child: IgnorePointer(
                child: Container(
                  width: 210,
                  height: 210,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        tierAccent.withValues(alpha: 0.30),
                        tierAccent.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(AppSpacingTokens.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _Pill(
                      text: tier,
                      icon: Icons.workspace_premium_rounded,
                      iconColor: tierAccent ?? Colors.white,
                      color: tierAccent != null
                          ? tierAccent.withValues(alpha: 0.20)
                          : Colors.white.withValues(alpha: 0.13),
                      borderColor: tierAccent != null
                          ? tierAccent.withValues(alpha: 0.48)
                          : Colors.white.withValues(alpha: 0.15),
                    ),
                    const SizedBox(width: AppSpacingTokens.s8),
                    _Pill(
                      text: multiplier,
                      color: Colors.white.withValues(alpha: 0.13),
                    ),
                    const Spacer(),
                    if (isFull && onRedeem != null)
                      Semantics(
                        button: true,
                        label: redeemLabel,
                        child: InkWell(
                          onTap: onRedeem,
                          borderRadius: AppRadiusTokens.pillBorderRadius,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 36,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (redeemLabel != null) ...[
                                  Padding(
                                    padding: EdgeInsets.only(
                                      top:
                                          2 *
                                          AppOpticalTokens.capCentreOffset(
                                            redeemLabel ?? '',
                                            AppTextVariant.caption.fontSize,
                                          ),
                                    ),
                                    child: AppText(
                                      text: redeemLabel ?? '',
                                      variant: AppTextVariant.caption,
                                      color: Colors.white.withValues(
                                        alpha: 0.65,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacingTokens.s4),
                                ],
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: Colors.white.withValues(alpha: 0.7),
                                  size: 16,
                                ),
                              ],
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
                          Directionality(
                            textDirection: ui.TextDirection.ltr,
                            child: AppText(
                              text: points,
                              variant: AppTextVariant.timer,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          AppText(
                            text: pointsLabel,
                            variant: AppTextVariant.caption,
                            color: Colors.white.withValues(alpha: 0.65),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacingTokens.s12),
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
                  color: tierAccent ?? tokens.accent,
                  onDarkSurface: true,
                ),
                if (isFull && progressLabel != null) ...[
                  const SizedBox(height: AppSpacingTokens.s8),
                  Directionality(
                    textDirection: ui.TextDirection.ltr,
                    child: AppBaselineRow(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AppText(
                          text: progressLabel ?? '',
                          variant: AppTextVariant.caption,
                          color: Colors.white.withValues(alpha: 0.55),
                        ),
                        if (progressTrailingLabel != null)
                          AppText(
                            text: progressTrailingLabel ?? '',
                            variant: AppTextVariant.caption,
                            color: Colors.white.withValues(alpha: 0.55),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color? iconColor;
  final Color color;
  final Color? borderColor;

  const _Pill({
    required this.text,
    required this.color,
    this.icon,
    this.iconColor,
    this.borderColor,
  });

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
        border: Border.all(
          color: borderColor ?? Colors.white.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: iconColor ?? Colors.white),
            const SizedBox(width: AppSpacingTokens.s4),
          ],
          Padding(
            padding: EdgeInsets.only(
              top:
                  2 *
                  AppOpticalTokens.capCentreOffset(
                    text,
                    AppTextVariant.overline.fontSize,
                  ),
            ),
            child: AppText(
              text: text,
              variant: AppTextVariant.overline,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
