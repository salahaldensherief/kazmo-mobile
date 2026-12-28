import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/animations/play_spot_pressable.dart';
import '../../../../art_core/widgets/badges/play_spot_status_pill.dart';
import '../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../art_core/widgets/buttons/res/button_content.dart';
import '../../../../art_core/widgets/feedback/kazmo_progress_bar.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../../../art_core/widgets/text/price_widget.dart';
import '../../domain/entities/tournament_entity.dart';

/// KAZMO v2 tournament card for active and past tournaments on the feed.
class KazmoTournamentCard extends StatelessWidget {
  final TournamentEntity tournament;
  final VoidCallback onTap;
  final bool isPast;

  const KazmoTournamentCard({
    super.key,
    required this.tournament,
    required this.onTap,
    this.isPast = false,
  });

  String _statusLabel() {
    return switch (tournament.status) {
      TournamentStatus.draft => AppStrings.draft.tr(),
      TournamentStatus.published ||
      TournamentStatus.registrationOpen => AppStrings.registrationOpen.tr(),
      TournamentStatus.registrationClosed => AppStrings.registrationClosed.tr(),
      TournamentStatus.checkInOpen => AppStrings.checkInOpen.tr(),
      TournamentStatus.checkInClosed => AppStrings.checkInClosed.tr(),
      TournamentStatus.drawCompleted ||
      TournamentStatus.inProgress => AppStrings.tournamentInProgress.tr(),
      TournamentStatus.completed => AppStrings.tournamentCompleted.tr(),
      TournamentStatus.cancelled => AppStrings.tournamentCancelled.tr(),
    };
  }

  String _ctaLabel() {
    return switch (tournament.status) {
      TournamentStatus.registrationOpen ||
      TournamentStatus.published => AppStrings.registerNow.tr(),
      TournamentStatus.checkInOpen => AppStrings.checkIn.tr(),
      TournamentStatus.inProgress ||
      TournamentStatus.drawCompleted => AppStrings.tournamentBracket.tr(),
      _ => AppStrings.tournamentDetails.tr(),
    };
  }

  String _venueAndDate(BuildContext context) {
    final parts = <String>[];
    final lounge = tournament.loungeName?.trim();
    if (lounge != null && lounge.isNotEmpty) {
      parts.add(lounge);
    }
    final startDate = tournament.startDate;
    if (startDate != null) {
      parts.add(DateFormat.MMMd(context.locale.toString()).format(startDate));
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final photoUrl =
        tournament.bannerUrl ?? tournament.imageUrl ?? tournament.thumbnailUrl;
    final area = tournament.cityName?.trim();
    final venueDate = _venueAndDate(context);
    final pool = tournament.totalPrizePool;
    final hasPrize = pool != null && pool > 0;
    final bracketSize = tournament.bracketSize > 0
        ? tournament.bracketSize
        : tournament.maxParticipants;
    final progress = bracketSize > 0
        ? (tournament.registeredParticipantsCount / bracketSize).clamp(0.0, 1.0)
        : 0.0;
    final spotsLeft = (bracketSize - tournament.registeredParticipantsCount)
        .clamp(0, bracketSize);

    final card = PlaySpotPressable(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadiusTokens.cardBorderRadius,
          child: ClipRRect(
            borderRadius: AppRadiusTokens.cardBorderRadius,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tokens.live,
                borderRadius: AppRadiusTokens.cardBorderRadius,
              ),
              child: Stack(
                children: [
                  if (photoUrl != null && photoUrl.trim().isNotEmpty)
                    Positioned.fill(
                      child: Opacity(
                        opacity: 0.45,
                        child: CachedNetworkImage(
                          imageUrl: photoUrl.trim(),
                          fit: BoxFit.cover,
                          memCacheWidth: 960,
                          fadeInDuration: const Duration(milliseconds: 120),
                          placeholder: (context, url) =>
                              const SizedBox.shrink(),
                          errorWidget: (context, url, error) =>
                              const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.32),
                            Colors.black.withValues(alpha: 0.72),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacingTokens.s16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            PlaySpotStatusPill(
                              label: _statusLabel(),
                              tone: isPast
                                  ? PlaySpotStatusTone.neutral
                                  : PlaySpotStatusTone.darkSoft,
                              showDot: !isPast,
                            ),
                            if (area != null && area.isNotEmpty) ...[
                              const SizedBox(width: AppSpacingTokens.s8),
                              Flexible(
                                child: PlaySpotStatusPill(
                                  label: area,
                                  tone: PlaySpotStatusTone.darkSoft,
                                  icon: Icons.location_on_outlined,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: AppSpacingTokens.s12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(
                                    text: tournament.game,
                                    variant: AppTextVariant.overline,
                                    color: Colors.white.withValues(alpha: 0.72),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: AppSpacingTokens.s4),
                                  AppText(
                                    text: tournament.title,
                                    variant: AppTextVariant.heading,
                                    color: Colors.white,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (venueDate.isNotEmpty) ...[
                                    const SizedBox(height: AppSpacingTokens.s4),
                                    AppText(
                                      text: venueDate,
                                      variant: AppTextVariant.caption,
                                      color: Colors.white.withValues(
                                        alpha: 0.75,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (hasPrize) ...[
                              const SizedBox(width: AppSpacingTokens.s12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  PriceWidget(
                                    price: pool,
                                    size: KazmoMoneySize.price,
                                    color: tokens.warning,
                                  ),
                                  const SizedBox(height: AppSpacingTokens.s4),
                                  AppText(
                                    text: AppStrings.prize.tr(),
                                    variant: AppTextVariant.overline,
                                    color: Colors.white.withValues(alpha: 0.65),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: AppSpacingTokens.s16),
                        SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            spacing: AppSpacingTokens.s12,
                            runSpacing: AppSpacingTokens.s8,
                            children: [
                              AppText(
                                text:
                                    '${AppStrings.tournamentSlotsPrefix.tr()} ${tournament.registeredParticipantsCount} / $bracketSize',
                                variant: AppTextVariant.caption,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                style: const TextStyle(
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              AppText(
                                text:
                                    '$spotsLeft ${AppStrings.remainingSeats.tr()}',
                                variant: AppTextVariant.caption,
                                color: Colors.white.withValues(alpha: 0.72),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacingTokens.s8),
                        KazmoProgressBar(value: progress, onDarkSurface: true),
                        const SizedBox(height: AppSpacingTokens.s16),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(
                                    text: AppStrings.entryFee.tr(),
                                    variant: AppTextVariant.overline,
                                    color: Colors.white.withValues(alpha: 0.65),
                                  ),
                                  const SizedBox(height: AppSpacingTokens.s4),
                                  if (tournament.entryFee > 0)
                                    PriceWidget(
                                      price: tournament.entryFee,
                                      size: KazmoMoneySize.price,
                                      color: Colors.white,
                                    )
                                  else
                                    AppText(
                                      text: AppStrings.freeEntry.tr(),
                                      variant: AppTextVariant.subheading,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacingTokens.s12),
                            AppButton(
                              variant: AppButtonVariant.primary,
                              size: AppButtonSize.compact,
                              content: ButtonContent(
                                label: _ctaLabel(),
                                trailingIcon: Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 15,
                                  color: tokens.onAccent,
                                ),
                              ),
                              behavior: ButtonBehavior.tap(onTap: onTap),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (isPast) {
      return Opacity(opacity: 0.62, child: card);
    }
    return card;
  }
}
