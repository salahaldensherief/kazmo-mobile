import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_elevation_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

import '../../domain/entities/tournament_entity.dart';

/// Design-Board-matched 2-row Knockout Match Card showing both player names,
/// scores, winner highlight, live status badge, and Grand Final gold border.
class BracketMatchNode extends StatelessWidget {
  final TournamentMatchEntity match;
  final VoidCallback onTap;
  final bool isGrandFinal;

  const BracketMatchNode({
    super.key,
    required this.match,
    required this.onTap,
    this.isGrandFinal = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final winnerId = match.winnerId;
    final hasWinner = winnerId != null && winnerId.isNotEmpty;
    final p1IsWinner = hasWinner && winnerId == match.player1Id;
    final p2IsWinner = hasWinner && winnerId == match.player2Id;
    final isLive = match.status == MatchStatus.inProgress;

    final borderColor = isGrandFinal
        ? colors.gold
        : isLive
        ? colors.accent
        : colors.borderStrong;

    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(AppRadiusTokens.card),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadiusTokens.card),
            border: Border.all(
              color: borderColor,
              width: (isLive || isGrandFinal) ? 1.5 : 1.0,
            ),
            boxShadow: isLive
                ? AppElevationTokens.shadowCard
                : AppElevationTokens.shadowCard,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLive || isGrandFinal)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacingTokens.s8,
                    vertical: AppSpacingTokens.s4,
                  ),
                  color: isGrandFinal ? colors.goldSoft : colors.accentSoft,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isGrandFinal
                                ? Icons.emoji_events_rounded
                                : Icons.fiber_manual_record_rounded,
                            size: AppComponentTokens.extent11,
                            color: isGrandFinal
                                ? colors.gold
                                : (colors.isDark
                                      ? colors.secondaryAccent
                                      : colors.accent),
                          ),
                          const SizedBox(width: AppSpacingTokens.s4),
                          OpticalRowLabel(
                            child: AppText(
                              text: isGrandFinal
                                  ? AppStrings.grandFinal.tr()
                                  : AppStrings.liveNow.tr(),
                              variant: AppTextVariant.overline,
                              fontWeight: FontWeight.w700,
                              color: isGrandFinal
                                  ? colors.gold
                                  : (colors.isDark
                                        ? colors.secondaryAccent
                                        : colors.accent),
                            ),
                          ),
                        ],
                      ),
                      if (isLive && isGrandFinal)
                        AppText(
                          text: AppStrings.liveNow.tr(),
                          variant: AppTextVariant.overline,
                          fontWeight: FontWeight.w700,
                          color: colors.danger,
                        ),
                    ],
                  ),
                ),
              _buildPlayerRow(
                colors: colors,
                name: match.player1Name,
                score: match.player1Score,
                isWinner: p1IsWinner,
                isGrandFinal: isGrandFinal,
              ),
              Divider(height: 1, thickness: 1, color: colors.border),
              _buildPlayerRow(
                colors: colors,
                name: match.player2Name,
                score: match.player2Score,
                isWinner: p2IsWinner,
                isGrandFinal: isGrandFinal,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlayerRow({
    required AppColorTokens colors,
    required String? name,
    required int? score,
    required bool isWinner,
    required bool isGrandFinal,
  }) {
    final trimmed = name?.trim();
    final displayName = (trimmed != null && trimmed.isNotEmpty)
        ? trimmed
        : (match.isBye ? AppStrings.bye.tr() : AppStrings.player.tr());

    final rowBg = isWinner
        ? (isGrandFinal ? colors.goldSoft : colors.successSoft)
        : Colors.transparent;
    final scoreColor = isWinner
        ? (isGrandFinal ? colors.gold : colors.success)
        : colors.ink2;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s8,
        vertical: AppSpacingTokens.s8,
      ),
      color: rowBg,
      child: Row(
        children: [
          if (isWinner) ...[
            Icon(
              isGrandFinal
                  ? Icons.emoji_events_rounded
                  : Icons.check_circle_rounded,
              size: AppComponentTokens.extent13,
              color: scoreColor,
            ),
            const SizedBox(width: AppSpacingTokens.s4),
          ],
          Expanded(
            child: AppText(
              text: displayName,
              variant: AppTextVariant.caption,
              fontWeight: isWinner ? FontWeight.w700 : FontWeight.w600,
              color: isWinner ? colors.ink : colors.ink2,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          AppText(
            text: score != null ? score.toString() : '—',
            variant: AppTextVariant.caption,
            fontWeight: FontWeight.w700,
            color: scoreColor,
          ),
        ],
      ),
    );
  }
}
