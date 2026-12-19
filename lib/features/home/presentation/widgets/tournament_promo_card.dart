import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_elevation_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/images/app_images.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/presentation/locale_cubit.dart';
import 'package:playspot/art_core/theme/play_spot_icons.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/utils/extensions/spacing_extensions.dart';
import 'package:playspot/art_core/widgets/layout/app_loader.dart';
import 'package:playspot/art_core/widgets/svg_icon/play_spot_svg_icon.dart';

import '../../../../art_core/widgets/text/app_text.dart';
import '../../../../art_core/widgets/time/app_clock.dart';
import '../../../tournaments/domain/entities/tournament_entity.dart';

class TournamentPromoCard extends StatelessWidget {
  final TournamentEntity tournament;
  final bool isRegistered;
  final TournamentParticipantEntity? participant;
  final VoidCallback? onTap;

  const TournamentPromoCard({
    super.key,
    required this.tournament,
    this.isRegistered = false,
    this.participant,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    context.watch<LocaleCubit>();
    final colors = AppColorTokens.of(context);
    final isArabic = context.locale.languageCode == 'ar';
    final title =
        (isArabic
                ? (tournament.titleAr ?? tournament.title)
                : (tournament.titleEn ?? tournament.title))
            .isNotEmpty
        ? (isArabic
              ? (tournament.titleAr ?? tournament.title)
              : (tournament.titleEn ?? tournament.title))
        : tournament.title;

    final targetDate =
        tournament.registrationClosesAt ??
        tournament.startDate ??
        DateTime.now().add(const Duration(days: 1));
    final imageUrl = tournament.imageUrl;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: 2.horizontalPadding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
          gradient: const LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [
              AppArtworkColors.mediaBlack,
              AppArtworkColors.slate800,
              AppArtworkColors.midnight,
            ],
          ),
          border: Border.all(color: AppArtworkColors.navy),
          boxShadow: AppElevationTokens.shadowCard,
        ),
        child: Stack(
          children: [
            // Background Tournament Image or Metallic Gradient
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
                child: imageUrl != null && imageUrl.isNotEmpty
                    ? AppImage(
                        borderRadius: 0,
                        urlImg: imageUrl,
                        fit: BoxFit.cover,
                        placeholderWidget: Container(
                          color: AppArtworkColors.mediaBlack,
                          child: const Center(
                            child: AppLoader(size: 28, strokeWidth: 2),
                          ),
                        ),
                        errorWidget: const SizedBox.shrink(),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
            if (imageUrl != null && imageUrl.isNotEmpty)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.35),
                        Colors.black.withValues(alpha: 0.80),
                      ],
                    ),
                  ),
                ),
              ),
            PositionedDirectional(
              end: -AppComponentTokens.extent10,
              bottom: -AppComponentTokens.extent10,
              child: PlaySpotSvgIcon(
                PlaySpotIcons.trophy,
                size: AppComponentTokens.extent120,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(AppSpacingTokens.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacingTokens.s8,
                          vertical: AppSpacingTokens.s4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.accent.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(
                            AppRadiusTokens.pill,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PlaySpotSvgIcon(
                              PlaySpotIcons.trophy,
                              size: AppComponentTokens.extent12,
                              color: AppArtworkColors.amber400,
                            ),
                            SizedBox(width: AppSpacingTokens.s4),
                            OpticalRowLabel(
                              child: AppText(
                                text: AppStrings.tournaments.tr(),
                                variant: AppTextVariant.overline,
                                fontWeight: FontWeight.w700,
                                color: AppArtworkColors.amber400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (participant case final p? when isRegistered)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSpacingTokens.s8,
                            vertical: AppSpacingTokens.s4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF10B981,
                            ).withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(
                              AppRadiusTokens.pill,
                            ),
                          ),
                          child: AppText(
                            text: p.status.toLocalizedName(),
                            variant: AppTextVariant.overline,
                            fontWeight: FontWeight.w700,
                            color: AppArtworkColors.mint,
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: AppSpacingTokens.s8),
                  AppText(
                    text: title,
                    variant: AppTextVariant.subheading,
                    fontWeight: FontWeight.w700,
                    color: colors.onDarkSurface,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: AppSpacingTokens.s8),
                  Row(
                    children: [
                      if (isRegistered) ...[
                        Icon(
                          TablerIcons.clock,
                          size: AppComponentTokens.extent14,
                          color: AppArtworkColors.indigo400,
                        ),
                        SizedBox(width: AppSpacingTokens.s4),
                        _TournamentCountdownTimer(targetDate: targetDate),
                        SizedBox(width: AppSpacingTokens.s8),
                      ],
                      Expanded(
                        child: Row(
                          children: [
                            Icon(
                              TablerIcons.device_gamepad_2,
                              size: AppComponentTokens.extent14,
                              color: colors.onDarkMuted,
                            ),
                            SizedBox(width: AppSpacingTokens.s4),
                            Expanded(
                              child: OpticalRowLabel(
                                child: AppText(
                                  text: tournament.game,
                                  variant: AppTextVariant.caption,
                                  fontWeight: FontWeight.w600,
                                  color: colors.onDarkMuted,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TournamentCountdownTimer extends StatelessWidget {
  final DateTime targetDate;

  const _TournamentCountdownTimer({required this.targetDate});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return AppClockBuilder(
      builder: (context, now, child) {
        final difference = targetDate.difference(now);
        final timeLeft = difference.isNegative ? Duration.zero : difference;
        final hours = timeLeft.inHours;
        final minutes = timeLeft.inMinutes.remainder(60);
        final seconds = timeLeft.inSeconds.remainder(60);

        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacingTokens.s8,
            vertical: AppSpacingTokens.s4,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
          ),
          child: AppText(
            text:
                '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}',
            variant: AppTextVariant.overline,
            fontWeight: FontWeight.w700,
            color: colors.onDarkSurface,
          ),
        );
      },
    );
  }
}
