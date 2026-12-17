import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

import '../../../../../art_core/app_strings.dart';
import '../../../../../art_core/theme/play_spot_icons.dart';
import '../../../../../art_core/theme/play_spot_theme.dart';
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
    final colors = PlaySpotColors.of(context);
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
    PlaySpotColors colors,
    List<TournamentPrizeEntity> prizes,
  ) {
    final totalAmount = prizes.fold(0.0, (sum, p) => sum + p.amount);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppSpacingTokens.s16),
      decoration: BoxDecoration(
        gradient: colors.metallicHeaderGradient,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: colors.gold.withValues(alpha: 0.4)),
        boxShadow: colors.cardShadow,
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
            child: PlaySpotSvgIcon(PlaySpotIcons.trophy, size: 32.sp),
          ),
          const SizedBox(width: AppSpacingTokens.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: AppStrings.tournamentPrizes.tr(),
                  color: colors.onDarkMuted,
                  fontSize: AppTypographyTokens.captionSize,
                  fontWeight: FontWeight.w600,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                AppText(
                  text:
                      '${totalAmount.toStringAsFixed(0)} ${AppStrings.egp.tr()}',
                  color: const Color(0xFFFBBF24),
                  fontSize: AppTypographyTokens.headingSize,
                  fontWeight: FontWeight.w900,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExtraPrizeRow(
    PlaySpotColors colors,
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
          PlaySpotSvgIcon(PlaySpotIcons.trophy, size: 22.sp),
          const SizedBox(width: AppSpacingTokens.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: '#${prize.placement}',
                  color: colors.ink,
                  fontSize: AppTypographyTokens.bodySize,
                  fontWeight: FontWeight.w700,
                ),
                if (desc != null && desc.isNotEmpty)
                  AppText(
                    text: desc,
                    color: colors.inkSecondary,
                    fontSize: AppTypographyTokens.captionSize,
                  ),
              ],
            ),
          ),
          AppText(
            text: '${prize.amount.toStringAsFixed(0)} ${AppStrings.egp.tr()}',
            color: colors.accentText,
            fontSize: AppTypographyTokens.bodySize,
            fontWeight: FontWeight.w800,
          ),
        ],
      ),
    );
  }
}
