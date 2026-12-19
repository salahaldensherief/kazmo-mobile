import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_elevation_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/play_spot_icons.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/widgets/animations/play_spot_pressable.dart';
import '../../../../art_core/widgets/badges/play_spot_status_pill.dart';
import '../../../../art_core/widgets/cards/play_spot_surface_card.dart';
import '../../../../art_core/widgets/svg_icon/play_spot_svg_icon.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../domain/entities/tournament_entity.dart';
import 'tournament_status_badge.dart';

class TournamentCard extends StatelessWidget {
  final TournamentEntity tournament;
  final VoidCallback onTap;
  final bool isFeatured;

  const TournamentCard({
    super.key,
    required this.tournament,
    required this.onTap,
    this.isFeatured = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    if (isFeatured) {
      return _buildFeaturedMetallicCard(context, colors);
    }
    return _buildStandardEditorialCard(context, colors);
  }

  String _subtitle(BuildContext context) {
    final parts = <String>[];
    final lounge = tournament.loungeName?.trim();
    if (lounge != null && lounge.isNotEmpty) {
      parts.add(lounge);
    }
    final city = tournament.cityName?.trim();
    if (city != null && city.isNotEmpty) {
      parts.add(city);
    }
    if (tournament.startDate case final startDate?) {
      parts.add(DateFormat.MMMd(context.locale.toString()).format(startDate));
    }
    return parts.join(' · ');
  }

  String _ctaLabel() {
    switch (tournament.status) {
      case TournamentStatus.registrationOpen:
      case TournamentStatus.published:
        return AppStrings.registerNow.tr();
      case TournamentStatus.checkInOpen:
        return AppStrings.checkIn.tr();
      case TournamentStatus.inProgress:
      case TournamentStatus.drawCompleted:
        return AppStrings.tournamentBracket.tr();
      default:
        return AppStrings.tournamentDetails.tr();
    }
  }

  /// Screen 01 Featured Championship Metallic Card — 1:1 with Design Board 51885
  Widget _buildFeaturedMetallicCard(
    BuildContext context,
    AppColorTokens colors,
  ) {
    final double capacityProgress = tournament.bracketSize > 0
        ? (tournament.registeredParticipantsCount / tournament.bracketSize)
              .clamp(0.0, 1.0)
        : 0.0;
    final spotsLeft =
        (tournament.bracketSize - tournament.registeredParticipantsCount).clamp(
          0,
          tournament.bracketSize,
        );
    final feeText = tournament.entryFee > 0
        ? '${tournament.entryFee.toStringAsFixed(0)} ${AppStrings.egp.tr()}'
        : AppStrings.freeEntry.tr();
    final sub = _subtitle(context);
    final pool = tournament.totalPrizePool;
    final hasPrizePool = pool != null && pool > 0;
    final prizeText = hasPrizePool
        ? '${pool.toStringAsFixed(0)} ${AppStrings.egp.tr()}'
        : tournament.game;

    return Padding(
      padding: EdgeInsets.only(bottom: AppSpacingTokens.s12),
      child: PlaySpotPressable(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
            child: Container(
              padding: EdgeInsets.all(AppSpacingTokens.s16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: [
                    AppArtworkColors.mediaBlack,
                    AppArtworkColors.slate800,
                    AppArtworkColors.midnight,
                  ],
                ),
                borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
                border: Border.all(color: AppArtworkColors.navy),
                boxShadow: AppElevationTokens.shadowCard,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top pills: Status + Game/Trophy
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TournamentStatusBadge(
                        status: tournament.status,
                        compact: true,
                        onDarkMedia: true,
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacingTokens.s12,
                          vertical: AppSpacingTokens.s4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(
                            AppRadiusTokens.pill,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PlaySpotSvgIcon(
                              PlaySpotIcons.trophy,
                              size: AppComponentTokens.extent14,
                              color: AppArtworkColors.amber400,
                            ),
                            const SizedBox(width: AppSpacingTokens.s4),
                            OpticalRowLabel(
                              child: AppText(
                                text: prizeText,
                                color: AppArtworkColors.amber400,
                                variant: AppTextVariant.overline,
                                fontWeight: FontWeight.w700,
                                maxLines: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacingTokens.s12),

                  // Title & Venue/Game/Date
                  AppText(
                    text: tournament.title,
                    color: colors.onDarkSurface,
                    variant: AppTextVariant.subheading,
                    fontWeight: FontWeight.w700,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (sub.isNotEmpty || hasPrizePool) ...[
                    const SizedBox(height: AppSpacingTokens.s4),
                    AppText(
                      text: [
                        if (hasPrizePool) tournament.game,
                        if (sub.isNotEmpty) sub,
                      ].join(' · '),
                      color: colors.onDarkMuted,
                      variant: AppTextVariant.caption,
                      fontWeight: FontWeight.w600,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: AppSpacingTokens.s16),

                  // Capacity + Progress Track
                  AppBaselineRow(
                    mainAxisSize: MainAxisSize.max,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(
                        text: AppStrings.participantsCapacity.tr(
                          args: [
                            '${tournament.registeredParticipantsCount}',
                            '${tournament.bracketSize}',
                          ],
                        ),
                        color: colors.onDarkMuted,
                        variant: AppTextVariant.overline,
                        fontWeight: FontWeight.w600,
                      ),
                      AppText(
                        text: '$spotsLeft ${AppStrings.remainingSeats.tr()}',
                        color: colors.onDarkSurface,
                        variant: AppTextVariant.overline,
                        fontWeight: FontWeight.w700,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacingTokens.s4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
                    child: Stack(
                      children: [
                        Container(
                          height: AppComponentTokens.extent6,
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                        FractionallySizedBox(
                          widthFactor: capacityProgress,
                          child: Container(
                            height: AppComponentTokens.extent6,
                            decoration: BoxDecoration(
                              color: colors.isDark
                                  ? colors.secondaryAccent
                                  : colors.accent,
                              borderRadius: BorderRadius.circular(
                                AppRadiusTokens.pill,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacingTokens.s16),

                  // Bottom row: Entry Fee + Royal Cobalt Pill CTA
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: AppStrings.entryFee.tr().toUpperCase(),
                            color: colors.onDarkMuted,
                            variant: AppTextVariant.overline,
                            fontWeight: FontWeight.w700,
                          ),
                          const SizedBox(height: AppSpacingTokens.s4),
                          AppText(
                            text: feeText,
                            color: colors.onDarkSurface,
                            variant: AppTextVariant.subheading,
                            fontWeight: FontWeight.w700,
                          ),
                        ],
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacingTokens.s16,
                          vertical: AppSpacingTokens.s8,
                        ),
                        decoration: BoxDecoration(
                          color: colors.accent,
                          borderRadius: BorderRadius.circular(
                            AppRadiusTokens.pill,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            OpticalRowLabel(
                              child: AppText(
                                text: _ctaLabel(),
                                color: Colors.white,
                                variant: AppTextVariant.caption,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: AppSpacingTokens.s4),
                            Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: AppComponentTokens.extent14,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Screen 01 Clean Editorial Card — 1:1 with Design Board 51885
  Widget _buildStandardEditorialCard(
    BuildContext context,
    AppColorTokens colors,
  ) {
    final feeText = tournament.entryFee > 0
        ? '${tournament.entryFee.toStringAsFixed(0)} ${AppStrings.egp.tr()}'
        : AppStrings.freeEntry.tr();
    final sub = _subtitle(context);
    final pool = tournament.totalPrizePool;
    final hasPrizePool = pool != null && pool > 0;
    final prizeText = hasPrizePool
        ? '${pool.toStringAsFixed(0)} ${AppStrings.egp.tr()}'
        : tournament.game;

    final topRightText = hasPrizePool ? prizeText : feeText;

    return Padding(
      padding: EdgeInsets.only(bottom: AppSpacingTokens.s12),
      child: PlaySpotSurfaceCard(
        borderRadius: 18,
        padding: EdgeInsets.all(AppSpacingTokens.s16),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Pills Row
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      TournamentStatusBadge(
                        status: tournament.status,
                        compact: true,
                      ),
                      const SizedBox(width: AppSpacingTokens.s4),
                      Flexible(
                        child: PlaySpotStatusPill(
                          label: tournament.game,
                          foregroundColor: colors.ink2,
                          backgroundColor: colors.surfaceSubtle,
                          borderColor: colors.border,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacingTokens.s8),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacingTokens.s8,
                    vertical: AppSpacingTokens.s4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.warningSoft,
                    borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PlaySpotSvgIcon(
                        PlaySpotIcons.trophy,
                        size: AppComponentTokens.extent12,
                        color: colors.warning,
                      ),
                      const SizedBox(width: AppSpacingTokens.s4),
                      OpticalRowLabel(
                        child: AppText(
                          text: topRightText,
                          color: colors.warning,
                          variant: AppTextVariant.overline,
                          fontWeight: FontWeight.w700,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacingTokens.s8),

            // Title & Venue Subtitle
            AppText(
              text: tournament.title,
              color: colors.ink,
              variant: AppTextVariant.subheading,
              fontWeight: FontWeight.w700,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (sub.isNotEmpty) ...[
              const SizedBox(height: AppSpacingTokens.s4),
              AppText(
                text: sub,
                color: colors.ink2,
                variant: AppTextVariant.caption,
                fontWeight: FontWeight.w600,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: AppSpacingTokens.s12),

            // Bottom Entry Fee + Capacity + Action Pill
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: AppText(
                    text:
                        '${AppStrings.entryFee.tr()}: $feeText · ${AppStrings.participantsCapacity.tr(args: ['${tournament.registeredParticipantsCount}', '${tournament.bracketSize}'])}',
                    color: colors.inkMuted,
                    variant: AppTextVariant.caption,
                    fontWeight: FontWeight.w600,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacingTokens.s8),
                PlaySpotStatusPill(
                  label: _ctaLabel(),
                  trailingIcon: Icons.arrow_forward_rounded,
                  foregroundColor: colors.isDark
                      ? colors.secondaryAccent
                      : colors.accent,
                  backgroundColor: colors.accentSoft,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
