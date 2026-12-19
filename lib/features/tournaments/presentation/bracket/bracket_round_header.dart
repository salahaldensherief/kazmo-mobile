import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/play_spot_icons.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/svg_icon/play_spot_svg_icon.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class BracketRoundHeader extends StatelessWidget {
  final int roundsFromFinal;
  final int matchCountInRound;

  const BracketRoundHeader({
    super.key,
    required this.roundsFromFinal,
    required this.matchCountInRound,
  });

  String _label() {
    if (roundsFromFinal == 0) {
      return AppStrings.tournamentFinal.tr();
    }

    if (roundsFromFinal == 1) {
      return AppStrings.tournamentSemiFinal.tr();
    }

    if (roundsFromFinal == 2) {
      return AppStrings.tournamentQuarterFinal.tr();
    }

    return AppStrings.roundOf.tr(args: ['$matchCountInRound']);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final isFinal = roundsFromFinal == 0;
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacingTokens.s8,
        horizontal: AppSpacingTokens.s8,
      ),
      decoration: BoxDecoration(
        color: isFinal ? colors.goldSoft : colors.accentSoft,
        borderRadius: BorderRadius.circular(AppRadiusTokens.control),
        border: Border.all(
          color: isFinal
              ? colors.gold.withValues(alpha: 0.45)
              : colors.accent.withValues(alpha: 0.35),
        ),
      ),
      child: AppText(
        text: _label(),
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypographyTokens.overline().copyWith(
          color: isFinal ? colors.gold : colors.accent,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class BracketEmptyState extends StatelessWidget {
  const BracketEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const PlaySpotSvgIcon(PlaySpotIcons.bracket, size: 56),
        const SizedBox(height: AppSpacingTokens.s16),
        AppText(
          text: AppStrings.tournamentBracket.tr(),
          style: AppTypographyTokens.title().copyWith(
            color: colors.ink2,

            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
