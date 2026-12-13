import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/features/lounge_details/presentation/lounge_details/lounge_details_cubit.dart';
import 'package:playspot/features/lounge_details/presentation/lounge_details/lounge_details_state.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/kazmo_review_card.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/lounge_section_heading.dart';

/// Compact reviews preview with a `See all` entry point to the reviews screen.
class LoungeReviewsPreview extends StatelessWidget {
  static const int maxPreviewReviews = 2;

  const LoungeReviewsPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
      buildWhen: (previous, current) =>
          previous.reviews != current.reviews ||
          previous.lounge?.name != current.lounge?.name,
      builder: (context, state) {
        final reviews = state.reviews;
        if (reviews.isEmpty) return const SizedBox.shrink();
        final loungeName = state.lounge?.name ?? '';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LoungeSectionHeading(
              title: AppStrings.reviews.tr(),
              trailing: AppButton(
                variant: AppButtonVariant.ghost,
                size: AppButtonSize.compact,
                content: ButtonContent(label: AppStrings.seeAll.tr()),
                behavior: ButtonBehavior.tap(
                  onTap: () => context.pushNamed(
                    RouterKeys.allReviews,
                    extra: {'reviews': reviews, 'loungeName': loungeName},
                  ),
                ),
              ),
            ),
            for (final review in reviews.take(maxPreviewReviews))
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
          ],
        );
      },
    );
  }
}
