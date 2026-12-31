import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../art_core/app_strings.dart';
import '../../../../../art_core/theme/play_spot_icons.dart';
import '../../../../../art_core/theme/play_spot_theme.dart';
import '../../../../../art_core/widgets/cards/play_spot_surface_card.dart';
import '../../../../../art_core/widgets/svg_icon/play_spot_svg_icon.dart';
import '../../../../../art_core/widgets/text/app_text.dart';
import '../../../domain/entities/tournament_entity.dart';

class TournamentPrizePodiumCard extends StatelessWidget {
  final List<TournamentPrizeEntity> prizes;
  final String? title;

  const TournamentPrizePodiumCard({
    super.key,
    required this.prizes,
    this.title,
  });

  @override
  Widget build(BuildContext context) {
    if (prizes.isEmpty) return const SizedBox.shrink();
    final colors = PlaySpotColors.of(context);
    final sorted = [...prizes]
      ..sort((a, b) => a.placement.compareTo(b.placement));
    final topThree = sorted.take(3).toList();

    return PlaySpotSurfaceCard(
      padding: EdgeInsets.all(AppSpacingTokens.s12),
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: title ?? AppStrings.prizeDistribution.tr(),
            color: colors.ink,
            variant: AppTextVariant.body,
            fontWeight: FontWeight.w700,
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          Row(
            children: [
              for (int i = 0; i < topThree.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacingTokens.s8),
                Expanded(child: _buildPodiumTile(colors, topThree[i])),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPodiumTile(PlaySpotColors colors, TournamentPrizeEntity prize) {
    final isFirst = prize.placement == 1;
    final rankLabel = prize.placement == 1
        ? AppStrings.firstPlace.tr()
        : prize.placement == 2
        ? AppStrings.secondPlace.tr()
        : prize.placement == 3
        ? AppStrings.thirdPlace.tr()
        : '#${prize.placement}';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s8,
        vertical: AppSpacingTokens.s12,
      ),
      decoration: BoxDecoration(
        color: isFirst ? colors.goldSoft : colors.surfaceSunken,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isFirst ? colors.gold.withValues(alpha: 0.45) : colors.border,
        ),
      ),
      child: Column(
        children: [
          PlaySpotSvgIcon(
            isFirst ? PlaySpotIcons.vipCrown : PlaySpotIcons.medalCrown,
            size: 24,
          ),
          const SizedBox(height: AppSpacingTokens.s4),
          AppText(
            text: rankLabel,
            color: isFirst ? colors.warning : colors.inkSecondary,
            variant: AppTextVariant.overline,
            fontWeight: FontWeight.w700,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          if (prize.amount > 0) ...[
            const SizedBox(height: AppSpacingTokens.s4),
            AppText(
              text:
                  '${prize.amount.toStringAsFixed(0)} ${AppStrings.egp.tr()}',
              color: colors.ink,
              variant: AppTextVariant.label,
              fontWeight: FontWeight.w700,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (prize.points > 0) ...[
            const SizedBox(height: AppSpacingTokens.s4),
            AppText(
              text: '+${prize.points} ${AppStrings.points.tr()}',
              color: colors.inkSecondary,
              variant: AppTextVariant.overline,
              fontWeight: FontWeight.w600,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}
