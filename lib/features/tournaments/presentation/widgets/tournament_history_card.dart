import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/badges/play_spot_status_pill.dart';
import '../../../../art_core/widgets/cards/play_spot_surface_card.dart';
import '../../../../art_core/widgets/layout/dashed_divider.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../domain/entities/tournament_entity.dart';
import '../../domain/entities/user_tournament_participation_entity.dart';

/// Tournament history card for [TournamentHistoryScreen].
class TournamentHistoryCard extends StatelessWidget {
  final UserTournamentParticipationEntity item;
  final VoidCallback? onTap;

  const TournamentHistoryCard({super.key, required this.item, this.onTap});

  PlaySpotStatusTone _statusTone(bool isChampion, ParticipantStatus status) {
    if (isChampion) return PlaySpotStatusTone.warning;
    return switch (status) {
      ParticipantStatus.confirmed ||
      ParticipantStatus.checkedIn => PlaySpotStatusTone.success,
      ParticipantStatus.eliminated ||
      ParticipantStatus.withdrawn ||
      ParticipantStatus.cancelled ||
      ParticipantStatus.expired ||
      ParticipantStatus.noShow => PlaySpotStatusTone.neutral,
      ParticipantStatus.pendingPayment ||
      ParticipantStatus.waitlist => PlaySpotStatusTone.warning,
    };
  }

  PlaySpotStatusTone _paymentTone(PaymentStatus status) {
    return switch (status) {
      PaymentStatus.approved => PlaySpotStatusTone.success,
      PaymentStatus.pending => PlaySpotStatusTone.warning,
      PaymentStatus.rejected => PlaySpotStatusTone.danger,
      PaymentStatus.unpaid ||
      PaymentStatus.refunded => PlaySpotStatusTone.neutral,
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final participant = item.participant;
    final tournament = item.tournament;
    final tournamentTitle = tournament?.title ?? AppStrings.tournaments.tr();
    final loungeName = tournament?.loungeName?.trim() ?? '';
    final gameName = tournament?.game.trim() ?? '';
    final date = participant.createdAt ?? tournament?.startDate;
    final formattedDate = date != null
        ? DateFormat.yMMMd(context.locale.toString()).format(date)
        : '—';
    final meta = [
      if (loungeName.isNotEmpty) loungeName,
      if (gameName.isNotEmpty) gameName,
    ].join(' · ');

    final isChampion =
        tournament?.championParticipantId != null &&
        tournament?.championParticipantId == participant.id;
    final isEnded =
        tournament?.status == TournamentStatus.completed ||
        tournament?.status == TournamentStatus.cancelled;

    final card = PlaySpotSurfaceCard(
      tone: PlaySpotCardTone.padded,
      borderColor: isChampion ? tokens.warning.withValues(alpha: 0.45) : null,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              PlaySpotStatusPill(
                label: isChampion
                    ? AppStrings.championBadge.tr()
                    : participant.status.toLocalizedName(),
                icon: isChampion ? Icons.emoji_events_rounded : null,
                tone: _statusTone(isChampion, participant.status),
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              Flexible(
                child: AppText(
                  text: formattedDate,
                  variant: AppTextVariant.caption,
                  color: tokens.inkMuted,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tokens.warningSoft,
                  borderRadius: AppRadiusTokens.controlBorderRadius,
                ),
                child: Icon(
                  Icons.emoji_events_rounded,
                  size: 20,
                  color: tokens.warning,
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: tournamentTitle,
                      variant: AppTextVariant.subheading,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: AppSpacingTokens.s4),
                      AppText(
                        text: meta,
                        variant: AppTextVariant.caption,
                        color: tokens.ink2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          DashedDivider(color: tokens.borderStrong),
          const SizedBox(height: AppSpacingTokens.s12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              PlaySpotStatusPill(
                label: participant.paymentStatus.toLocalizedName(),
                tone: _paymentTone(participant.paymentStatus),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OpticalRowLabel(
                    child: AppText(
                      text: AppStrings.viewBracket.tr(),
                      variant: AppTextVariant.label,
                      fontWeight: FontWeight.w700,
                      color: tokens.accentText,
                    ),
                  ),
                  const SizedBox(width: AppSpacingTokens.s4),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: tokens.accent,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    if (isEnded) {
      return Opacity(opacity: 0.60, child: card);
    }
    return card;
  }
}
