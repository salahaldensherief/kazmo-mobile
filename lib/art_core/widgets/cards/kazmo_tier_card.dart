import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../theme/app_artwork_palette.dart';
import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../logo/impact_painter.dart';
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

  Color _tierAccentColor(AppColorTokens tokens) => switch (tierStyle) {
    KazmoLoyaltyTier.bronze => AppArtworkPalette.tierBronze,
    KazmoLoyaltyTier.silver => AppArtworkPalette.tierSilver,
    KazmoLoyaltyTier.gold => AppArtworkPalette.tierGold,
    KazmoLoyaltyTier.platinum => AppArtworkPalette.tierPlatinum,
    null => tokens.accent,
  };

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFull = variant == KazmoTierCardVariant.full;
    final tierAccent = _tierAccentColor(tokens);
    final brightAccent = Color.lerp(tierAccent, Colors.white, 0.32) ?? tierAccent;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: AppArtworkPalette.tierCardGradient,
          stops: [0.0, 0.55, 1.0],
        ),
        borderRadius: AppRadiusTokens.cardBorderRadius,
        border: Border.all(
          color: tierAccent.withValues(alpha: 0.44),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: tierAccent.withValues(alpha: isDark ? 0.16 : 0.12),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Crisp top metallic sheen tinted by the user's tier color
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: [
                      tierAccent.withValues(alpha: 0.16),
                      Colors.transparent,
                      tokens.accent.withValues(alpha: 0.14),
                    ],
                    stops: const [0.0, 0.48, 1.0],
                  ),
                ),
              ),
            ),
          ),
          // Subtle diagonal top-edge rim light
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 1.5,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      brightAccent.withValues(alpha: 0.65),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Watermarked IMPACT K.O brand emblem in the background
          PositionedDirectional(
            bottom: -14,
            end: -10,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.06,
                child: SizedBox(
                  width: 152,
                  height: 74,
                  child: CustomPaint(
                    painter: ImpactPainter(
                      ink: Colors.white,
                      accent: tierAccent,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacingTokens.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Header: Tier badge + Multiplier pill + Frosted Redeem CTA
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacingTokens.s8,
                  runSpacing: AppSpacingTokens.s8,
                  children: [
                    Wrap(
                      spacing: AppSpacingTokens.s8,
                      runSpacing: AppSpacingTokens.s4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _TierPill(
                          text: tier,
                          icon: Icons.workspace_premium_rounded,
                          iconColor: brightAccent,
                          fillColor: tierAccent.withValues(alpha: 0.18),
                          borderColor: tierAccent.withValues(alpha: 0.55),
                        ),
                        _TierPill(
                          text: multiplier,
                          icon: Icons.bolt_rounded,
                          iconColor: brightAccent,
                          fillColor: Colors.white.withValues(alpha: 0.09),
                          borderColor: Colors.white.withValues(alpha: 0.16),
                        ),
                      ],
                    ),
                    if (isFull && onRedeem != null)
                      Semantics(
                        button: true,
                        label: redeemLabel,
                        child: InkWell(
                          onTap: onRedeem,
                          borderRadius: AppRadiusTokens.pillBorderRadius,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: AppComponentTokens.minHitTarget,
                              minHeight: AppComponentTokens.minHitTarget,
                            ),
                            child: Center(
                              widthFactor: 1,
                              child: Container(
                                padding: const EdgeInsetsDirectional.fromSTEB(
                                  AppSpacingTokens.s12,
                                  6,
                                  AppSpacingTokens.s8,
                                  6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.10),
                                  borderRadius:
                                      AppRadiusTokens.pillBorderRadius,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.18),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (redeemLabel != null) ...[
                                      Flexible(
                                        child: AppText(
                                          text: redeemLabel ?? '',
                                          variant: AppTextVariant.caption,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white.withValues(
                                            alpha: 0.94,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                    ],
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: brightAccent,
                                      size: 18,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacingTokens.s16),

                // 2. Hero Points Balance
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: AppSpacingTokens.s8,
                  runSpacing: AppSpacingTokens.s4,
                  children: [
                    Directionality(
                      textDirection: ui.TextDirection.ltr,
                      child: AppText(
                        text: points,
                        fontSize: isFull ? 36 : 30,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        style: const TextStyle(
                          letterSpacing: -0.8,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: AppText(
                        text: pointsLabel,
                        variant: AppTextVariant.body,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.68),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacingTokens.s16),

                // 3. Frosted Progress Dock
                Container(
                  padding: const EdgeInsets.all(AppSpacingTokens.s12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: AppRadiusTokens.controlBorderRadius,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            progress >= 1.0
                                ? Icons.auto_awesome_rounded
                                : Icons.trending_up_rounded,
                            size: 15,
                            color: brightAccent,
                          ),
                          const SizedBox(width: AppSpacingTokens.s8),
                          Expanded(
                            child: AppText(
                              text: nextTierText,
                              variant: AppTextVariant.label,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.92),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacingTokens.s8),
                      _GlowingTierProgressBar(
                        value: progress,
                        startColor: tierAccent,
                        endColor: brightAccent,
                      ),
                      if (isFull && progressLabel != null) ...[
                        const SizedBox(height: AppSpacingTokens.s8),
                        Directionality(
                          textDirection: ui.TextDirection.ltr,
                          child: SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              alignment: WrapAlignment.spaceBetween,
                              spacing: AppSpacingTokens.s12,
                              runSpacing: AppSpacingTokens.s4,
                              children: [
                                AppText(
                                  text: progressLabel ?? '',
                                  variant: AppTextVariant.caption,
                                  color: Colors.white.withValues(alpha: 0.72),
                                ),
                                if (progressTrailingLabel != null)
                                  AppText(
                                    text: progressTrailingLabel ?? '',
                                    variant: AppTextVariant.caption,
                                    fontWeight: FontWeight.w700,
                                    color: brightAccent,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowingTierProgressBar extends StatelessWidget {
  final double value;
  final Color startColor;
  final Color endColor;

  const _GlowingTierProgressBar({
    required this.value,
    required this.startColor,
    required this.endColor,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: AppRadiusTokens.pillBorderRadius,
      child: SizedBox(
        height: 6,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: Colors.white.withValues(alpha: 0.14)),
            FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: clamped,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [startColor, endColor]),
                  borderRadius: AppRadiusTokens.pillBorderRadius,
                  boxShadow: [
                    BoxShadow(
                      color: startColor.withValues(alpha: 0.55),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TierPill extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color? iconColor;
  final Color fillColor;
  final Color borderColor;

  const _TierPill({
    required this.text,
    required this.fillColor,
    required this.borderColor,
    this.icon,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s12,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: AppRadiusTokens.pillBorderRadius,
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: iconColor ?? Colors.white),
            const SizedBox(width: AppSpacingTokens.s4),
          ],
          AppText(
            text: text,
            variant: AppTextVariant.caption,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ],
      ),
    );
  }
}
