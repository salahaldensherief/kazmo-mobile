import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

import '../../domain/entities/tournament_entity.dart';
import 'bracket_match_node.dart';
import 'bracket_round_header.dart';

/// Clean horizontal Knockout Bracket Tree matching the PlaySpot Design Board.
///
/// Renders round columns (`Quarter-Finals` -> `Semi-Finals` -> `Grand Final`)
/// with readable 2-row match cards, winner highlights, live indicators,
/// connector lines, and optional Third-Place match card below.
class TournamentBracketView extends StatelessWidget {
  final List<TournamentMatchEntity> matches;
  final Function(TournamentMatchEntity match)? onMatchTap;

  const TournamentBracketView({
    super.key,
    required this.matches,
    this.onMatchTap,
  });

  @override
  Widget build(BuildContext context) {
    if (matches.isEmpty) return const BracketEmptyState();

    final colors = AppColorTokens.of(context);
    final roundsMap = <int, List<TournamentMatchEntity>>{};
    TournamentMatchEntity? bronze;
    for (final match in matches) {
      if (match.isThirdPlace) {
        bronze = match;
        continue;
      }
      roundsMap.putIfAbsent(match.roundNumber, () => []).add(match);
    }

    final sortedRoundNumbers = roundsMap.keys.toList()..sort();
    final rounds = sortedRoundNumbers
        .map((rn) {
          final list = List<TournamentMatchEntity>.from(
            roundsMap[rn] ?? const [],
          );
          list.sort((a, b) => a.matchOrder.compareTo(b.matchOrder));
          return list;
        })
        .where((r) => r.isNotEmpty)
        .toList();

    if (rounds.isEmpty) return const BracketEmptyState();

    final hasLiveMatch = matches.any((m) => m.status == MatchStatus.inProgress);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Bracket Section Header matching Design Board Screen 02
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacingTokens.s16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppText(
                text: AppStrings.knockoutBracket.tr(),
                variant: AppTextVariant.subheading,
                fontWeight: FontWeight.w700,
                color: colors.ink,
              ),
              if (hasLiveMatch)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacingTokens.s12,
                    vertical: AppSpacingTokens.s4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: AppComponentTokens.extent6,
                        height: AppComponentTokens.extent6,
                        decoration: BoxDecoration(
                          color: colors.isDark
                              ? colors.secondaryAccent
                              : colors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacingTokens.s4),
                      AppText(
                        text: AppStrings.liveNow.tr(),
                        variant: AppTextVariant.overline,
                        fontWeight: FontWeight.w700,
                        color: colors.isDark
                            ? colors.secondaryAccent
                            : colors.accent,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacingTokens.s12),

        // Horizontal Scrollable Knockout Bracket Columns
        LayoutBuilder(
          builder: (context, constraints) {
            final columnWidth = rounds.length == 1
                ? (constraints.maxWidth - AppComponentTokens.extent32).clamp(
                    AppComponentTokens.extent200,
                    AppComponentTokens.extent380,
                  )
                : AppComponentTokens.extent196;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpacingTokens.s16,
                0,
                AppSpacingTokens.s16,
                AppSpacingTokens.s8,
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var rIdx = 0; rIdx < rounds.length; rIdx++) ...[
                      if (rIdx > 0)
                        SizedBox(
                          width: AppSpacingTokens.s24,
                          child: Center(
                            child: Container(
                              height: AppComponentTokens.hairlineWidth,
                              color: colors.borderStrong,
                            ),
                          ),
                        ),
                      _buildRoundColumn(
                        context: context,
                        colors: colors,
                        width: columnWidth,
                        roundMatches: rounds[rIdx],
                        isFinalRound:
                            rIdx == rounds.length - 1 &&
                            rounds[rIdx].length == 1,
                        roundTitle: _roundLabel(
                          roundIndex: rIdx,
                          totalRounds: rounds.length,
                          matchCount: rounds[rIdx].length,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),

        if (bronze != null) ...[
          const SizedBox(height: AppSpacingTokens.s16),
          AppText(
            text: AppStrings.thirdPlace.tr(),
            variant: AppTextVariant.caption,
            fontWeight: FontWeight.w700,
            color: colors.warning,
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          Builder(
            builder: (_) {
              final bronzeMatch = bronze;
              if (bronzeMatch == null) return const SizedBox.shrink();
              return SizedBox(
                width: AppComponentTokens.extent196,
                child: BracketMatchNode(
                  match: bronzeMatch,
                  onTap: () => onMatchTap?.call(bronzeMatch),
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildRoundColumn({
    required BuildContext context,
    required AppColorTokens colors,
    required double width,
    required List<TournamentMatchEntity> roundMatches,
    required bool isFinalRound,
    required String roundTitle,
  }) {
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              vertical: AppSpacingTokens.s8,
              horizontal: AppSpacingTokens.s8,
            ),
            margin: EdgeInsets.only(bottom: AppSpacingTokens.s8),
            decoration: BoxDecoration(
              color: isFinalRound ? colors.goldSoft : colors.surfaceSubtle,
              borderRadius: BorderRadius.circular(AppRadiusTokens.control),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isFinalRound) ...[
                  Icon(
                    Icons.emoji_events_rounded,
                    size: AppComponentTokens.extent13,
                    color: colors.gold,
                  ),
                  const SizedBox(width: AppSpacingTokens.s4),
                ],
                Flexible(
                  child: OpticalRowLabel(
                    child: AppText(
                      text: roundTitle,
                      variant: AppTextVariant.overline,
                      fontWeight: FontWeight.w700,
                      color: isFinalRound ? colors.gold : colors.ink2,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (var i = 0; i < roundMatches.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacingTokens.s12),
                  BracketMatchNode(
                    match: roundMatches[i],
                    isGrandFinal: isFinalRound,
                    onTap: () => onMatchTap?.call(roundMatches[i]),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _roundLabel({
    required int roundIndex,
    required int totalRounds,
    required int matchCount,
  }) {
    if (roundIndex == totalRounds - 1 && matchCount == 1) {
      return AppStrings.grandFinal.tr();
    }
    if (matchCount == 2) {
      return AppStrings.tournamentSemiFinal.tr();
    }
    if (matchCount == 4) {
      return AppStrings.tournamentQuarterFinal.tr();
    }
    return '${AppStrings.round.tr()} ${roundIndex + 1}';
  }
}
