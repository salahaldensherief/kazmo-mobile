import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/play_spot_icons.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/svg_icon/play_spot_svg_icon.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class KazmoRewardOption extends StatelessWidget {
  final String title;
  final String valueLabel;
  final String description;
  final int pointsCost;
  final int currentBalance;
  final bool isFreeHour;
  final VoidCallback? onRedeem;

  const KazmoRewardOption({
    super.key,
    required this.title,
    required this.valueLabel,
    required this.description,
    required this.pointsCost,
    required this.currentBalance,
    this.isFreeHour = false,
    this.onRedeem,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final canAfford = currentBalance >= pointsCost;
    final missingPoints = pointsCost - currentBalance;
    final rewardSvg = isFreeHour
        ? PlaySpotIcons.liveTimer
        : PlaySpotIcons.voucherStub;
    final formattedCost = NumberFormat.decimalPattern('en').format(pointsCost);
    final formattedMissing = NumberFormat.decimalPattern(
      'en',
    ).format(missingPoints > 0 ? missingPoints : 0);

    return Opacity(
      opacity: canAfford ? 1.0 : 0.65,
      child: PlaySpotSurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isFreeHour ? tokens.accentSoft : tokens.warningSoft,
                    borderRadius: AppRadiusTokens.controlBorderRadius,
                  ),
                  child: Center(child: PlaySpotSvgIcon(rewardSvg, size: 22)),
                ),
                const SizedBox(width: AppSpacingTokens.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: title,
                        variant: AppTextVariant.subheading,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacingTokens.s4),
                      AppText(
                        text: valueLabel,
                        variant: AppTextVariant.caption,
                        fontWeight: FontWeight.w600,
                        color: tokens.accentText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacingTokens.s8),
                PlaySpotStatusPill(
                  label: '$formattedCost ${AppStrings.points.tr()}',
                  tone: canAfford
                      ? PlaySpotStatusTone.accent
                      : PlaySpotStatusTone.neutral,
                ),
              ],
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: AppSpacingTokens.s12),
              AppText(
                text: description,
                variant: AppTextVariant.caption,
                color: tokens.ink2,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: AppSpacingTokens.s16),
            AppButton(
              block: true,
              size: AppButtonSize.compact,
              variant: canAfford
                  ? AppButtonVariant.soft
                  : AppButtonVariant.secondary,
              content: ButtonContent(
                label: canAfford
                    ? AppStrings.redeem.tr()
                    : '$formattedMissing ${AppStrings.pointsRemaining.tr()}',
              ),
              behavior: ButtonBehavior.tap(
                isEnabled: canAfford && onRedeem != null,
                onTap: onRedeem,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
