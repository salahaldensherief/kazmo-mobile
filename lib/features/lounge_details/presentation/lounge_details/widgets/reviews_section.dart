import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_elevation_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_style_config.dart';
import 'package:playspot/art_core/widgets/rating/rating_display_widget.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/features/lounge_details/data/models/review_model.dart';
import '../lounge_details_cubit.dart';
import '../lounge_details_state.dart';

class ReviewsSection extends StatelessWidget {
  final List<ReviewModel>? reviews;
  final bool isLimitApplied;

  const ReviewsSection({super.key, this.reviews, this.isLimitApplied = false});

  @override
  Widget build(BuildContext context) {
    final currentReviews = reviews;
    if (currentReviews != null) {
      return currentReviews.isEmpty
          ? _buildEmptyState()
          : _buildList(context, currentReviews, limit: isLimitApplied);
    }
    return BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
      buildWhen: (previous, current) => previous.reviews != current.reviews,
      builder: (context, state) {
        if (state.reviews.isEmpty) return _buildEmptyState();
        return _buildList(context, state.reviews, limit: true);
      },
    );
  }

  Widget _buildEmptyState() {
    return const SliverToBoxAdapter(child: SizedBox.shrink());
  }

  Widget _buildList(
    BuildContext context,
    List<ReviewModel> reviewsList, {
    bool limit = false,
  }) {
    final double avgRating = reviewsList.isNotEmpty
        ? (reviewsList.fold(0.0, (sum, item) => sum + item.rating) /
              reviewsList.length)
        : 0.0;

    final bool shouldLimit = limit && reviewsList.length > 2;
    final int displayCount = shouldLimit ? 4 : (reviewsList.length + 1);

    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacingTokens.s16),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          if (index == 0) {
            return _buildRatingSummaryHeader(
              context,
              avgRating,
              reviewsList.length,
            );
          }

          final reviewIndex = index - 1;
          final review = reviewsList[reviewIndex];

          // If we are at index 3 (the 3rd comment) and limiting, apply the gradient shadow fade
          if (shouldLimit && index == 3) {
            return _buildFadedReviewCard(context, review, reviewsList.length);
          }

          return _buildReviewCard(context, review);
        }, childCount: displayCount),
      ),
    );
  }

  Widget _buildReviewCard(BuildContext context, ReviewModel review) {
    final colors = AppColorTokens.of(context);
    final avatar = (review.userAvatar ?? '').trim();
    final comment = review.comment ?? '';
    return Container(
      margin: EdgeInsets.only(bottom: AppSpacingTokens.s12),
      padding: EdgeInsets.all(AppSpacingTokens.s16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
        border: Border.all(color: colors.border),
        boxShadow: AppElevationTokens.shadowCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: AppComponentTokens.extent16,
                backgroundColor: colors.accentSoft,
                backgroundImage: avatar.isNotEmpty
                    ? CachedNetworkImageProvider(
                        avatar,
                        maxHeight: 64,
                        maxWidth: 64,
                      )
                    : null,
                child: avatar.isEmpty
                    ? Icon(Icons.person, size: 16, color: colors.accent)
                    : null,
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: review.userName,
                      variant: AppTextVariant.label,
                      fontWeight: FontWeight.bold,
                      color: colors.ink,
                    ),
                    const SizedBox(height: AppSpacingTokens.s4),
                    RatingDisplayWidget(
                      rating: review.rating,
                      starSize: AppComponentTokens.extent12,
                      spacing: AppSpacingTokens.s4,
                    ),
                  ],
                ),
              ),
              AppText(
                text: DateFormat('dd/MM/yyyy').format(review.createdAt),
                variant: AppTextVariant.overline,
                color: colors.ink2,
              ),
            ],
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: AppSpacingTokens.s8),
            AppText(
              text: comment,
              variant: AppTextVariant.caption,
              color: colors.ink2,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFadedReviewCard(
    BuildContext context,
    ReviewModel review,
    int totalCount,
  ) {
    final colors = AppColorTokens.of(context);
    return Container(
      margin: EdgeInsets.only(bottom: AppSpacingTokens.s12),
      child: Stack(
        children: [
          _buildReviewCard(context, review),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    colors.canvas.withValues(alpha: 0.1),
                    colors.canvas.withValues(alpha: 0.85),
                    colors.canvas,
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
              child: Center(
                child: Padding(
                  padding: EdgeInsets.only(top: AppSpacingTokens.s16),
                  child: AppButton(
                    content: ButtonContent(
                      label: "${AppStrings.seeReviews.tr()} ($totalCount)",
                    ),
                    buttonConfig: ButtonConfig(
                      backgroundColor: colors.surface,
                      borderColor: colors.accent,
                      borderRadius: 999,
                      width: AppComponentTokens.extent200,
                      height: AppComponentTokens.extent42,
                      textStyle: AppTypographyTokens.label().copyWith(
                        color: colors.accentText,

                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    behavior: ButtonBehavior.tap(
                      isEnabled: true,
                      onTap: () {
                        final cubit = context.read<LoungeDetailsCubit>();
                        final loungeName = cubit.state.lounge?.name ?? "";
                        context.pushNamed(
                          RouterKeys.allReviews,
                          extra: {
                            'reviews': cubit.state.reviews,
                            'loungeName': loungeName,
                          },
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingSummaryHeader(
    BuildContext context,
    double avgRating,
    int totalCount,
  ) {
    final colors = AppColorTokens.of(context);
    return Container(
      margin: EdgeInsets.only(
        bottom: AppSpacingTokens.s16,
        top: AppSpacingTokens.s12,
      ),
      padding: EdgeInsets.all(AppSpacingTokens.s16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
        border: Border.all(color: colors.warning.withValues(alpha: 0.25)),
        boxShadow: AppElevationTokens.shadowCard,
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacingTokens.s16,
              vertical: AppSpacingTokens.s12,
            ),
            decoration: BoxDecoration(
              color: colors.warning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadiusTokens.card),
              border: Border.all(color: colors.warning.withValues(alpha: 0.3)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText(
                  text: avgRating.toStringAsFixed(1),
                  variant: AppTextVariant.heading,
                  fontWeight: FontWeight.bold,
                  color: colors.warning,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                RatingDisplayWidget(
                  rating: avgRating,
                  starSize: AppComponentTokens.extent10,
                  spacing: AppSpacingTokens.s4,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: AppStrings.reviews.tr(),
                  variant: AppTextVariant.subheading,
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                AppText(
                  text: AppStrings.basedOnUserReviews.tr(
                    args: [totalCount.toString()],
                  ),
                  variant: AppTextVariant.caption,
                  color: colors.ink2,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
