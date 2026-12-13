import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/lists/kazmo_timeline.dart';

/// Three-step request timeline: submitted, lounge review (current or rejected)
/// and the still-locked confirmation step.
class BookingReviewTimelineCard extends StatelessWidget {
  final bool rejected;
  final String? submittedLabel;

  const BookingReviewTimelineCard({
    super.key,
    required this.rejected,
    this.submittedLabel,
  });

  @override
  Widget build(BuildContext context) {
    return PlaySpotSurfaceCard(
      child: KazmoTimeline(
        steps: [
          (
            AppStrings.bookingReviewStepSubmitted.tr(),
            submittedLabel ?? '',
            KazmoTimelineState.done,
          ),
          if (rejected)
            (
              AppStrings.bookingReviewStepRejected.tr(),
              AppStrings.bookingReviewStepRejectedHint.tr(),
              KazmoTimelineState.rejected,
            )
          else
            (
              AppStrings.bookingReviewStepLoungeReview.tr(),
              AppStrings.bookingReviewStepWaiting.tr(),
              KazmoTimelineState.current,
            ),
          (
            AppStrings.bookingReviewStepConfirmation.tr(),
            rejected
                ? AppStrings.bookingReviewStepUnavailable.tr()
                : AppStrings.bookingReviewStepLockedHint.tr(),
            KazmoTimelineState.locked,
          ),
        ],
      ),
    );
  }
}
