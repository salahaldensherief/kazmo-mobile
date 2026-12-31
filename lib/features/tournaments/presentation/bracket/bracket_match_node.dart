import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/play_spot_theme.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';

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
    final colors = PlaySpotColors.of(context);
    final winnerId = match.winnerId;
    final hasWinner = winnerId != null && winnerId.isNotEmpty;
    final p1IsWinner = hasWinner && winnerId == match.player1Id;
    final p2IsWinner = hasWinner && winnerId == match.player2Id;
    final isLive = match.status == MatchStatus.inProgress;
    final isPendingConfirm = match.status == MatchStatus.pendingConfirmation;
    final isDisputed = match.status == MatchStatus.disputed;

    final borderColor = isDisputed
        ? colors.danger
        : isPendingConfirm
        ? colors.warning
        : isGrandFinal
        ? colors.gold
        : isLive
        ? colors.accent
        : colors.borderStrong;
    final showBanner = isLive || isGrandFinal || isPendingConfirm || isDisputed;
    final bannerBg = isDisputed
        ? colors.danger.withValues(alpha: 0.14)
        : isPendingConfirm
        ? colors.warning.withValues(alpha: 0.14)
        : isGrandFinal
        ? colors.goldSoft
        : colors.accentSoft;
    final bannerFg = isDisputed
        ? colors.danger
        : isPendingConfirm
        ? colors.warning
        : isGrandFinal
        ? colors.gold
        : (colors.isDark ? colors.secondaryAccent : colors.accent);
    final bannerIcon = isDisputed
        ? Icons.gavel_rounded
        : isPendingConfirm
        ? Icons.hourglass_top_rounded
        : isGrandFinal
        ? Icons.emoji_events_rounded
        : Icons.fiber_manual_record_rounded;
    final bannerText = isDisputed
        ? AppStrings.matchDisputed.tr()
        : isPendingConfirm
        ? AppStrings.pendingConfirmation.tr()
        : isGrandFinal
        ? AppStrings.grandFinal.tr()
        : AppStrings.liveNow.tr();

    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: borderColor,
              width: showBanner ? 1.5 : 1.0,
            ),
            boxShadow: colors.cardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showBanner)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacingTokens.s8,
                    vertical: AppSpacingTokens.s4,
                  ),
                  color: bannerBg,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(bannerIcon, size: 11, color: bannerFg),
                            const SizedBox(width: AppSpacingTokens.s4),
                            Flexible(
                              child: AppText(
                                text: bannerText,
                                variant: AppTextVariant.overline,
                                fontWeight: FontWeight.w700,
                                color: bannerFg,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isLive && isGrandFinal)
                        AppText(
                          text: AppStrings.liveNow.tr(),
                          variant: AppTextVariant.overline,
                          fontWeight: FontWeight.w700,
                          color: colors.coral,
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
    required PlaySpotColors colors,
    required String? name,
    required int? score,
    required bool isWinner,
    required bool isGrandFinal,
  }) {
    final trimmed = name?.trim();
    final displayName = (trimmed != null && trimmed.isNotEmpty)
        ? trimmed
        : (match.isBye ? AppStrings.bye.tr() : AppStrings.tbdSlot.tr());

    final rowBg = isWinner
        ? (isGrandFinal ? colors.goldSoft : colors.successSoft)
        : Colors.transparent;
    final scoreColor = isWinner
        ? (isGrandFinal ? colors.gold : colors.success)
        : colors.inkSecondary;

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
              size: 13,
              color: scoreColor,
            ),
            const SizedBox(width: AppSpacingTokens.s4),
          ],
          Expanded(
            child: AppText(
              text: displayName,
              variant: AppTextVariant.caption,
              fontWeight: isWinner ? FontWeight.w700 : FontWeight.w600,
              color: isWinner ? colors.ink : colors.inkSecondary,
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
