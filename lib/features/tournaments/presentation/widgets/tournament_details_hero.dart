import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/badges/play_spot_status_pill.dart';
import '../../../../art_core/widgets/cards/kazmo_stat_tile.dart';
import '../../../../art_core/widgets/navigation/kazmo_hero_overlay_button.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../domain/entities/tournament_entity.dart';

/// Dark live-surface hero header for [TournamentDetailsScreen].
class TournamentDetailsHero extends StatelessWidget {
  final TournamentEntity tournament;
  final double totalPrize;
  final VoidCallback onBack;
  final VoidCallback onShare;

  const TournamentDetailsHero({
    super.key,
    required this.tournament,
    required this.totalPrize,
    required this.onBack,
    required this.onShare,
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

  String _formatAmount(double value) {
    return '${NumberFormat('#,##0.##', 'en').format(value)} ${AppStrings.egp.tr()}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final effectivePrize = totalPrize > 0
        ? totalPrize
        : (tournament.totalPrizePool ?? 0);
    final prizeLabel = effectivePrize > 0 ? _formatAmount(effectivePrize) : '—';
    final feeLabel = tournament.entryFee > 0
        ? _formatAmount(tournament.entryFee)
        : AppStrings.freeEntry.tr();
    final bracketSize = tournament.bracketSize > 0
        ? tournament.bracketSize
        : tournament.maxParticipants;
    final slotsLabel =
        '${tournament.registeredParticipantsCount} / $bracketSize';

    final metaParts = <String>[];
    final loungeName = tournament.loungeName?.trim();
    if (loungeName != null && loungeName.isNotEmpty) {
      metaParts.add(loungeName);
    }
    final startDate = tournament.startDate;
    if (startDate != null) {
      metaParts.add(
        DateFormat.MMMd(context.locale.toString()).add_jm().format(startDate),
      );
    }

    final photoUrl =
        (tournament.bannerUrl ?? tournament.imageUrl ?? tournament.thumbnailUrl)
            ?.trim();
    const bottomRadius = BorderRadius.vertical(
      bottom: Radius.circular(AppRadiusTokens.heroBottom),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ClipRRect(
        borderRadius: bottomRadius,
        child: DecoratedBox(
        decoration: BoxDecoration(color: tokens.live),
        child: Stack(
          children: [
            if (photoUrl != null && photoUrl.isNotEmpty) ...[
              Positioned.fill(
                child: CachedNetworkImage(
                  imageUrl: photoUrl,
                  fit: BoxFit.cover,
                  memCacheWidth: 1080,
                  fadeInDuration: const Duration(milliseconds: 120),
                  placeholder: (context, url) => const SizedBox.shrink(),
                  errorWidget: (context, url, error) => const SizedBox.shrink(),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        tokens.live.withValues(alpha: 0.62),
                        tokens.live.withValues(alpha: 0.92),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsetsDirectional.all(AppSpacingTokens.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        KazmoHeroOverlayButton(
                          icon: Icons.arrow_back_rounded,
                          semanticLabel: MaterialLocalizations.of(
                            context,
                          ).backButtonTooltip,
                          onTap: onBack,
                        ),
                        const Spacer(),
                        Flexible(
                          child: PlaySpotStatusPill(
                            label: _statusLabel(),
                            tone: PlaySpotStatusTone.darkSoft,
                            showDot: true,
                          ),
                        ),
                        const SizedBox(width: AppSpacingTokens.s8),
                        KazmoHeroOverlayButton(
                          icon: Icons.share_rounded,
                          semanticLabel: AppStrings.shareLink.tr(),
                          onTap: onShare,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacingTokens.s12),
                    AppText(
                      text:
                          '${tournament.game} · ${AppStrings.singleElimination.tr()}',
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
                    if (metaParts.isNotEmpty) ...[
                      const SizedBox(height: AppSpacingTokens.s4),
                      AppText(
                        text: metaParts.join(' · '),
                        variant: AppTextVariant.caption,
                        color: Colors.white.withValues(alpha: 0.78),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: AppSpacingTokens.s16),
                    Row(
                      children: [
                        Expanded(
                          child: Directionality(
                            textDirection: ui.TextDirection.ltr,
                            child: KazmoStatTile(
                              value: prizeLabel,
                              label: AppStrings.prize.tr(),
                              tone: KazmoStatTileTone.darkTranslucent,
                              accent: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacingTokens.s8),
                        Expanded(
                          child: Directionality(
                            textDirection: ui.TextDirection.ltr,
                            child: KazmoStatTile(
                              value: feeLabel,
                              label: AppStrings.entryFee.tr(),
                              tone: KazmoStatTileTone.darkTranslucent,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacingTokens.s8),
                        Expanded(
                          child: Directionality(
                            textDirection: ui.TextDirection.ltr,
                            child: KazmoStatTile(
                              value: slotsLabel,
                              label: AppStrings.tournamentSlots.tr(),
                              tone: KazmoStatTileTone.darkTranslucent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
