import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_artwork_palette.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_motion_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/features/onboarding/presentation/onboarding_slide_data.dart';

class OnboardingGlassTeaser extends StatelessWidget {
  final OnboardingTeaserKind kind;
  final int selectedSlotIndex;
  final ValueChanged<int> onSelectSlot;

  static const List<String> _previewSlots = ['20:00', '21:00', '22:00'];

  const OnboardingGlassTeaser({
    super.key,
    required this.kind,
    required this.selectedSlotIndex,
    required this.onSelectSlot,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return ClipRRect(
      borderRadius: AppRadiusTokens.cardBorderRadius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacingTokens.s12,
            vertical: AppSpacingTokens.s12,
          ),
          decoration: BoxDecoration(
            color: AppArtworkPalette.onboardingGlassSurface,
            borderRadius: AppRadiusTokens.cardBorderRadius,
            border: Border.all(color: AppArtworkPalette.onboardingGlassBorder),
          ),
          child: switch (kind) {
            OnboardingTeaserKind.arenaLive => _buildArenaLive(tokens),
            OnboardingTeaserKind.instantSlot => _buildInstantSlots(
              context,
              tokens,
            ),
            OnboardingTeaserKind.vipRewards => _buildVipRewards(tokens),
          },
        ),
      ),
    );
  }

  Widget _buildArenaLive(AppColorTokens tokens) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacingTokens.s8,
      runSpacing: AppSpacingTokens.s8,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: AppArtworkPalette.onboardingLiveEmerald,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppArtworkPalette.onboardingLiveEmerald.withValues(
                      alpha: 0.7,
                    ),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacingTokens.s8),
            AppText(
              text: AppStrings.available.tr(),
              variant: AppTextVariant.label,
              fontWeight: FontWeight.w700,
              color: AppArtworkPalette.onboardingLiveEmerald,
            ),
            const SizedBox(width: AppSpacingTokens.s8),
            AppText(
              text: '•',
              variant: AppTextVariant.label,
              color: tokens.inkMuted,
            ),
            const SizedBox(width: AppSpacingTokens.s8),
            const Directionality(
              textDirection: ui.TextDirection.ltr,
              child: AppText(
                text: 'PS5 VIP',
                variant: AppTextVariant.label,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacingTokens.s8,
            vertical: AppSpacingTokens.s4,
          ),
          decoration: BoxDecoration(
            color: AppArtworkPalette.tierGold.withValues(alpha: 0.16),
            borderRadius: AppRadiusTokens.pillBorderRadius,
            border: Border.all(
              color: AppArtworkPalette.tierGold.withValues(alpha: 0.36),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.star_rounded,
                size: 14,
                color: AppArtworkPalette.tierGold,
              ),
              const SizedBox(width: AppSpacingTokens.s4),
              Directionality(
                textDirection: ui.TextDirection.ltr,
                child: AppText(
                  text: '4.9',
                  variant: AppTextVariant.overline,
                  fontWeight: FontWeight.w700,
                  color: tokens.onAccent,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInstantSlots(BuildContext context, AppColorTokens tokens) {
    final duration = AppMotionTokens.resolveDuration(
      context,
      AppMotionTokens.fast,
    );
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacingTokens.s8,
      runSpacing: AppSpacingTokens.s8,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bolt_rounded, size: 16, color: tokens.accent),
            const SizedBox(width: AppSpacingTokens.s4),
            AppText(
              text: AppStrings.onboardingChipInstant.tr(),
              variant: AppTextVariant.label,
              fontWeight: FontWeight.w700,
              color: tokens.onAccent,
            ),
          ],
        ),
        Directionality(
          textDirection: ui.TextDirection.ltr,
          child: Wrap(
            spacing: AppSpacingTokens.s4,
            runSpacing: AppSpacingTokens.s4,
            children: [
              for (var i = 0; i < _previewSlots.length; i++)
                Semantics(
                  button: true,
                  selected: i == selectedSlotIndex,
                  label: _previewSlots[i],
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onSelectSlot(i);
                    },
                    child: AnimatedContainer(
                      duration: duration,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacingTokens.s8,
                        vertical: AppSpacingTokens.s4,
                      ),
                      decoration: BoxDecoration(
                        color: i == selectedSlotIndex
                            ? tokens.accent
                            : AppArtworkPalette.onboardingObsidian.withValues(
                                alpha: 0.55,
                              ),
                        borderRadius: AppRadiusTokens.pillBorderRadius,
                        border: Border.all(
                          color: i == selectedSlotIndex
                              ? tokens.accent
                              : AppArtworkPalette.onboardingGlassBorder,
                        ),
                      ),
                      child: AppText(
                        text: _previewSlots[i],
                        variant: AppTextVariant.overline,
                        fontWeight: FontWeight.w700,
                        color: i == selectedSlotIndex
                            ? tokens.onAccent
                            : tokens.ink2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVipRewards(AppColorTokens tokens) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacingTokens.s8,
      runSpacing: AppSpacingTokens.s8,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.emoji_events_rounded,
              size: 18,
              color: AppArtworkPalette.tierGold,
            ),
            const SizedBox(width: AppSpacingTokens.s8),
            AppText(
              text: AppStrings.onboardingChipPoints.tr(),
              variant: AppTextVariant.label,
              fontWeight: FontWeight.w700,
              color: tokens.onAccent,
            ),
            const SizedBox(width: AppSpacingTokens.s8),
            AppText(
              text: '•',
              variant: AppTextVariant.label,
              color: tokens.inkMuted,
            ),
            const SizedBox(width: AppSpacingTokens.s8),
            AppText(
              text: AppStrings.onboardingChipSecure.tr(),
              variant: AppTextVariant.caption,
              color: tokens.ink2,
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacingTokens.s8,
            vertical: AppSpacingTokens.s4,
          ),
          decoration: BoxDecoration(
            color: tokens.accent.withValues(alpha: 0.24),
            borderRadius: AppRadiusTokens.pillBorderRadius,
            border: Border.all(color: tokens.accent.withValues(alpha: 0.55)),
          ),
          child: Directionality(
            textDirection: ui.TextDirection.ltr,
            child: AppText(
              text: '+250 PTS',
              variant: AppTextVariant.overline,
              fontWeight: FontWeight.w700,
              color: tokens.onAccent,
            ),
          ),
        ),
      ],
    );
  }
}
