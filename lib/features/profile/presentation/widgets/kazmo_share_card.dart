import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/layout/kazmo_dashed_border.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

/// Profile referral share card: gift icon, invite title + count pill, dashed
/// referral code plate with copy action, and primary Share CTA.
class KazmoShareCard extends StatelessWidget {
  final String referralCode;
  final int invitedCount;
  final VoidCallback onCopyCode;
  final VoidCallback onShare;

  const KazmoShareCard({
    super.key,
    required this.referralCode,
    required this.invitedCount,
    required this.onCopyCode,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return PlaySpotSurfaceCard(
      padding: const EdgeInsets.all(AppSpacingTokens.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tokens.accentSoft,
                  borderRadius: AppRadiusTokens.controlBorderRadius,
                ),
                child: Icon(
                  Icons.card_giftcard_rounded,
                  color: tokens.accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: AppStrings.inviteFriends.tr(),
                      variant: AppTextVariant.subheading,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacingTokens.s4),
                    AppText(
                      text: AppStrings.referralSubtitle.tr(),
                      variant: AppTextVariant.caption,
                      color: tokens.ink2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              PlaySpotStatusPill(
                label: '$invitedCount ${AppStrings.invitedUsers.tr()}',
                tone: PlaySpotStatusTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onCopyCode,
              borderRadius: AppRadiusTokens.controlBorderRadius,
              child: KazmoDashedBorder(
                color: tokens.borderStrong,
                strokeWidth: 1.2,
                radius: AppRadiusTokens.control,
                backgroundColor: tokens.surfaceSubtle,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppComponentTokens.minHitTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacingTokens.s12,
                      vertical: AppSpacingTokens.s8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Directionality(
                              textDirection: ui.TextDirection.ltr,
                              child: AppText(
                                text: referralCode,
                                variant: AppTextVariant.subheading,
                                fontWeight: FontWeight.w700,
                                color: tokens.accentText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacingTokens.s8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              TablerIcons.copy,
                              color: tokens.inkMuted,
                              size: 14,
                            ),
                            const SizedBox(width: AppSpacingTokens.s4),
                            OpticalRowLabel(
                              child: AppText(
                                text: AppStrings.transferCopy.tr(),
                                variant: AppTextVariant.caption,
                                fontWeight: FontWeight.w600,
                                color: tokens.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          AppButton(
            variant: AppButtonVariant.primary,
            block: true,
            content: ButtonContent(
              label: AppStrings.shareLink.tr(),
              icon: Icon(TablerIcons.share, color: tokens.onAccent, size: 16),
            ),
            behavior: ButtonBehavior.tap(onTap: onShare),
          ),
        ],
      ),
    );
  }
}
