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
                width: AppComponentTokens.iconButtonLarge,
                height: AppComponentTokens.iconButtonLarge,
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
                child: AppText(
                  text: AppStrings.inviteFriends.tr(),
                  variant: AppTextVariant.subheading,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              PlaySpotStatusPill(
                label: '$invitedCount ${AppStrings.invitedUsers.tr()}',
                tone: PlaySpotStatusTone.accent,
              ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          AppText(
            text: AppStrings.referralSubtitle.tr(),
            variant: AppTextVariant.caption,
            color: tokens.ink2,
            maxLines: 3,
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          KazmoDashedBorder(
            color: tokens.accentBorder,
            strokeWidth: 1.5,
            radius: AppRadiusTokens.control,
            backgroundColor: tokens.surfaceSubtle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppComponentTokens.minHitTarget,
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacingTokens.s12,
                  AppSpacingTokens.s4,
                  AppSpacingTokens.s4,
                  AppSpacingTokens.s4,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Directionality(
                        textDirection: ui.TextDirection.ltr,
                        child: AppText(
                          text: referralCode,
                          variant: AppTextVariant.bodyStrong,
                          fontWeight: FontWeight.w700,
                          color: tokens.accentText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: onCopyCode,
                      tooltip: AppStrings.copyCode.tr(),
                      constraints: const BoxConstraints(
                        minWidth: AppComponentTokens.minHitTarget,
                        minHeight: AppComponentTokens.minHitTarget,
                      ),
                      icon: Icon(
                        TablerIcons.copy,
                        color: tokens.accent,
                        size: 18,
                      ),
                    ),
                  ],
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
              icon: Icon(TablerIcons.share, color: tokens.onAccent, size: 18),
            ),
            behavior: ButtonBehavior.tap(onTap: onShare),
          ),
        ],
      ),
    );
  }
}
