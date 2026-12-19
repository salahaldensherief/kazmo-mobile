import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_progress_bar.dart';
import 'package:playspot/art_core/widgets/rating/rating_display_widget.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/features/lounge_details/data/models/review_model.dart';

/// Rating summary for the reviews surface: score, stars, verified pill and the
/// five-to-one star distribution bars.
class ReviewsSummaryCard extends StatelessWidget {
  final List<ReviewModel> reviews;

  const ReviewsSummaryCard({super.key, required this.reviews});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final total = reviews.length;
    final average = total == 0
        ? 0.0
        : reviews.fold<double>(0, (sum, review) => sum + review.rating) / total;
    final counts = <int, int>{
      for (var star = 5; star >= 1; star--)
        star: reviews.where((review) => review.rating.round() == star).length,
    };

    return PlaySpotSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(
            text: AppStrings.reviewsVenueRating.tr(),
            variant: AppTextVariant.overline,
            color: tokens.inkMuted,
          ),
          const SizedBox(height: AppSpacingTokens.s4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Directionality(
                textDirection: TextDirection.ltr,
                child: AppText(
                  text: average.toStringAsFixed(1),
                  variant: AppTextVariant.display,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                  style: const TextStyle(
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RatingDisplayWidget(rating: average, starSize: 15),
                    const SizedBox(height: AppSpacingTokens.s4),
                    AppText(
                      text: AppStrings.basedOnUserReviews.tr(args: ['$total']),
                      variant: AppTextVariant.caption,
                      color: tokens.ink2,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              PlaySpotStatusPill(
                label: AppStrings.reviewVerified.tr(),
                tone: PlaySpotStatusTone.success,
                icon: Icons.verified_rounded,
              ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          Divider(height: 1, color: tokens.border),
          const SizedBox(height: AppSpacingTokens.s12),
          for (var star = 5; star >= 1; star--) ...[
            _StarBarRow(
              star: star,
              count: counts[star] ?? 0,
              fraction: total == 0 ? 0 : (counts[star] ?? 0) / total,
            ),
            if (star > 1) const SizedBox(height: AppSpacingTokens.s8),
          ],
        ],
      ),
    );
  }
}

class _StarBarRow extends StatelessWidget {
  final int star;
  final int count;
  final double fraction;

  const _StarBarRow({
    required this.star,
    required this.count,
    required this.fraction,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Row(
      children: [
        SizedBox(
          width: AppSpacingTokens.s16,
          child: AppText(
            text: '$star',
            variant: AppTextVariant.overline,
            fontWeight: FontWeight.w600,
            color: tokens.ink2,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(width: AppSpacingTokens.s8),
        Expanded(child: KazmoProgressBar(value: fraction)),
        const SizedBox(width: AppSpacingTokens.s8),
        SizedBox(
          width: AppSpacingTokens.s32,
          child: AppText(
            text: '$count',
            variant: AppTextVariant.caption,
            color: tokens.ink2,
            textAlign: TextAlign.end,
            textDirection: TextDirection.ltr,
            style: const TextStyle(
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
