import 'package:kazmo/art_core/theme/app_artwork_palette.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/images/app_images.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/presentation/locale_cubit.dart';
import 'package:kazmo/art_core/theme/play_spot_icons.dart';
import 'package:kazmo/art_core/theme/play_spot_theme.dart';
import 'package:kazmo/art_core/utils/extensions/spacing_extensions.dart';
import 'package:kazmo/art_core/widgets/layout/app_loader.dart';
import 'package:kazmo/art_core/widgets/svg_icon/play_spot_svg_icon.dart';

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
    final colors = PlaySpotColors.of(context);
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
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: AppArtworkPalette.tournamentCardGradient,
          ),
          border: Border.all(color: AppArtworkPalette.tournamentCardBorder),
          boxShadow: colors.cardShadow,
        ),
        child: Stack(
          children: [
            // Background Tournament Image or Metallic Gradient
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: imageUrl != null && imageUrl.isNotEmpty
                    ? AppImage(
                        borderRadius: 0,
                        urlImg: imageUrl,
                        fit: BoxFit.cover,
                        placeholderWidget: Container(
                          color: AppColorTokens.light.live,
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
                    borderRadius: BorderRadius.circular(20),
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
              end: -10,
              bottom: -10,
              child: PlaySpotSvgIcon(
                PlaySpotIcons.trophy,
                size: 120,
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
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PlaySpotSvgIcon(
                              PlaySpotIcons.trophy,
                              size: 12,
                              color: AppColorTokens.dark.warning,
                            ),
                            SizedBox(width: 4),
                            AppText(
                              text: AppStrings.tournaments.tr(),
                              variant: AppTextVariant.overline,
                              fontWeight: FontWeight.w700,
                              color: AppColorTokens.dark.warning,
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
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: AppText(
                            text: p.status.toLocalizedName(),
                            variant: AppTextVariant.overline,
                            fontWeight: FontWeight.w700,
                            color: AppColorTokens.dark.success,
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 8),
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
                          size: 14,
                          color: AppColorTokens.dark.accent,
                        ),
                        SizedBox(width: 4),
                        _TournamentCountdownTimer(targetDate: targetDate),
                        SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Row(
                          children: [
                            Icon(
                              TablerIcons.device_gamepad_2,
                              size: 14,
                              color: colors.onDarkMuted,
                            ),
                            SizedBox(width: 4),
                            Expanded(
                              child: AppText(
                                text: tournament.game,
                                variant: AppTextVariant.caption,
                                fontWeight: FontWeight.w600,
                                color: colors.onDarkMuted,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
    final colors = PlaySpotColors.of(context);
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
            borderRadius: BorderRadius.circular(999),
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
