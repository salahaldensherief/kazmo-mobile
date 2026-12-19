import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_elevation_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

import '../../../../../art_core/app_strings.dart';
import '../../../../../art_core/theme/play_spot_icons.dart';
import '../../../../../art_core/theme/app_color_tokens.dart';
import '../../../../../art_core/widgets/cards/play_spot_surface_card.dart';
import '../../../../../art_core/widgets/layout/app_state_view.dart';
import '../../../../../art_core/widgets/svg_icon/play_spot_svg_icon.dart';
import '../../../../../art_core/widgets/text/app_text.dart';
import '../../../domain/entities/tournament_entity.dart';
import 'tournament_prize_podium_card.dart';

class TournamentPrizesTab extends StatelessWidget {
  final List<TournamentPrizeEntity> prizes;

  const TournamentPrizesTab({super.key, required this.prizes});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    if (prizes.isEmpty) {
      return AppStateView.empty(
        title: AppStrings.noResults,
        icon: TablerIcons.trophy_off,
      );
    }

    final sorted = [...prizes]
      ..sort((a, b) => a.placement.compareTo(b.placement));
    final rest = sorted.skip(3).toList();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.all(AppSpacingTokens.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPrizePoolHeader(colors, sorted),
          const SizedBox(height: AppSpacingTokens.s16),

          // 3-Column Prize Podium Card — shared single component
          TournamentPrizePodiumCard(prizes: sorted),

          if (rest.isNotEmpty) ...[
            const SizedBox(height: AppSpacingTokens.s16),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: rest.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: AppSpacingTokens.s8),
              itemBuilder: (context, index) =>
                  _buildExtraPrizeRow(colors, rest[index]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPrizePoolHeader(
    AppColorTokens colors,
    List<TournamentPrizeEntity> prizes,
  ) {
    final totalAmount = prizes.fold(0.0, (sum, p) => sum + p.amount);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppSpacingTokens.s16),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
        border: Border.all(color: colors.gold.withValues(alpha: 0.4)),
        boxShadow: AppElevationTokens.shadowCard,
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(AppSpacingTokens.s12),
            decoration: BoxDecoration(
              color: colors.gold.withValues(alpha: 0.16),
              shape: BoxShape.circle,
              border: Border.all(color: colors.gold.withValues(alpha: 0.45)),
            ),
            child: PlaySpotSvgIcon(
              PlaySpotIcons.trophy,
              size: AppComponentTokens.extent32,
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: AppStrings.tournamentPrizes.tr(),
                  color: colors.onDarkMuted,
                  variant: AppTextVariant.caption,
                  fontWeight: FontWeight.w600,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                AppText(
                  text:
                      '${totalAmount.toStringAsFixed(0)} ${AppStrings.egp.tr()}',
                  color: AppArtworkColors.amber400,
                  variant: AppTextVariant.heading,
                  fontWeight: FontWeight.w700,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExtraPrizeRow(
    AppColorTokens colors,
    TournamentPrizeEntity prize,
  ) {
    final desc = prize.description;
    return PlaySpotSurfaceCard(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s12,
        vertical: AppSpacingTokens.s12,
      ),
      borderRadius: 14,
      child: Row(
        children: [
          PlaySpotSvgIcon(
            PlaySpotIcons.trophy,
            size: AppComponentTokens.extent22,
          ),
          const SizedBox(width: AppSpacingTokens.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: '#${prize.placement}',
                  color: colors.ink,
                  variant: AppTextVariant.body,
                  fontWeight: FontWeight.w700,
                ),
                if (desc != null && desc.isNotEmpty)
                  AppText(
                    text: desc,
                    color: colors.ink2,
                    variant: AppTextVariant.caption,
                  ),
              ],
            ),
          ),
          AppText(
            text: '${prize.amount.toStringAsFixed(0)} ${AppStrings.egp.tr()}',
            color: colors.accentText,
            variant: AppTextVariant.body,
            fontWeight: FontWeight.w700,
          ),
        ],
      ),
    );
  }
}
