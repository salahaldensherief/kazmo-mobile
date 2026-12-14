import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/layout/app_state_view.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:playspot/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:playspot/features/lounge_details/data/models/review_model.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/kazmo_review_card.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/reviews_summary_card.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/reviews_trust_note.dart';

/// All reviews screen: rating summary, review cards and the trust note, with
/// loading, empty and error surfaces.
class AllReviewsScreen extends StatelessWidget {
  final List<ReviewModel> reviews;
  final String loungeName;
  final bool loading;
  final String? errorMessage;
  final VoidCallback? onRetry;

  const AllReviewsScreen({
    super.key,
    required this.reviews,
    required this.loungeName,
    this.loading = false,
    this.errorMessage,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            KazmoAppBar(
              title: AppStrings.reviews.tr(),
              subline: loungeName.trim().isEmpty ? null : loungeName,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(child: _body(context)),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacingTokens.s16),
        child: KazmoSkeleton(variant: KazmoSkeletonVariant.list, rows: 2),
      );
    }
    final error = errorMessage;
    if (error != null) {
      return KazmoErrorState(
        title: AppStrings.somethingWentWrong,
        subtitle: error,
        onRetry: onRetry,
      );
    }
    if (reviews.isEmpty) {
      return const KazmoEmptyState(title: AppStrings.noReviewsYet);
    }
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        0,
        AppSpacingTokens.s16,
        AppSpacingTokens.s24,
      ),
      children: [
        ReviewsSummaryCard(reviews: reviews),
        const SizedBox(height: AppSpacingTokens.s12),
        for (final review in reviews)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: AppSpacingTokens.s12,
            ),
            child: KazmoReviewCard(
              authorName: review.userName,
              avatarUrl: review.userAvatar,
              createdAt: review.createdAt,
              rating: review.rating,
              comment: review.comment,
            ),
          ),
        const SizedBox(height: AppSpacingTokens.s16),
        const ReviewsTrustNote(),
      ],
    );
  }
}
