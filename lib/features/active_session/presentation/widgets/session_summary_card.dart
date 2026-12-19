import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/router/router_keys.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../art_core/widgets/buttons/res/button_content.dart';
import '../../../../art_core/widgets/cards/play_spot_surface_card.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../domain/entities/active_session.dart';
import 'billing_breakdown.dart';

/// Terminal `completed` state: session recap, billing and review entry point.
class SessionSummaryCard extends StatelessWidget {
  final ActiveSession session;
  final VoidCallback onRateExperience;

  const SessionSummaryCard({
    super.key,
    required this.session,
    required this.onRateExperience,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s24,
        AppSpacingTokens.s16,
        AppSpacingTokens.s32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: tokens.successSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.sports_esports_rounded,
                size: 30,
                color: tokens.success,
              ),
            ),
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          AppText(
            text: AppStrings.sessionEndedTitle.tr(),
            variant: AppTextVariant.heading,
            fontWeight: FontWeight.w700,
            color: tokens.ink,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacingTokens.s4),
          AppText(
            text: AppStrings.sessionEndedSubtitle.tr(),
            variant: AppTextVariant.caption,
            color: tokens.ink2,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacingTokens.s16),
          PlaySpotSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppBaselineRow(
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Expanded(
                      child: AppText(
                        text: AppStrings.sessionDetails.tr(),
                        variant: AppTextVariant.bodyStrong,
                        fontWeight: FontWeight.w700,
                        color: tokens.accentText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacingTokens.s8),
                    AppText(
                      text: AppStrings.completed.tr(),
                      variant: AppTextVariant.overline,
                      fontWeight: FontWeight.w700,
                      color: tokens.success,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacingTokens.s8),
                Divider(color: tokens.border, height: 1),
                _DetailRow(
                  icon: Icons.storefront_rounded,
                  label: session.loungeName.isNotEmpty
                      ? session.loungeName
                      : AppStrings.playSpot.tr(),
                ),
                _DetailRow(
                  icon: Icons.videogame_asset_rounded,
                  label: '${session.roomName} \u00b7 ${session.deviceName}',
                ),
                _DetailRow(
                  icon: Icons.access_time_filled_rounded,
                  label: AppStrings.totalPlayTime.tr(),
                  value: session.formattedPlayDuration,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          BillingBreakdownWidget(session: session),
          const SizedBox(height: AppSpacingTokens.s16),
          AppButton(
            block: true,
            variant: AppButtonVariant.primary,
            content: ButtonContent(
              label: AppStrings.rateExperience.tr(),
              icon: const Icon(Icons.star_rounded, size: 18),
            ),
            behavior: ButtonBehavior.tap(
              onTap: () {
                HapticFeedback.mediumImpact();
                onRateExperience();
              },
            ),
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          AppButton(
            block: true,
            variant: AppButtonVariant.secondary,
            content: ButtonContent(label: AppStrings.backToHome.tr()),
            behavior: ButtonBehavior.tap(
              onTap: () => context.goNamed(RouterKeys.home),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;

  const _DetailRow({required this.icon, required this.label, this.value});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final trailing = value;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 36),
      child: Row(
        children: [
          Icon(icon, size: 16, color: tokens.inkMuted),
          const SizedBox(width: AppSpacingTokens.s8),
          Expanded(
            child: AppText(
              text: label,
              variant: AppTextVariant.caption,
              color: tokens.ink2,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacingTokens.s8),
            AppText(
              text: trailing,
              variant: AppTextVariant.bodyStrong,
              color: tokens.accentText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}
