import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

import '../../data/models/booking_model.dart';

/// Agreed booking facts, never the room's current configurable rate.
class BookingActivitySummary extends StatelessWidget {
  final BookingModel booking;

  const BookingActivitySummary({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    final name = booking.selectedActivityName;
    final rate = booking.agreedActivityHourlyRate;
    if (name == null) return const SizedBox.shrink();
    final tokens = AppColorTokens.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacingTokens.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: '${AppStrings.selectedActivity.tr()}: $name',
            variant: AppTextVariant.bodyStrong,
            color: tokens.ink,
          ),
          if (rate != null)
            AppText(
              text:
                  '${AppStrings.agreedHourlyRate.tr()}: '
                  '${rate.toStringAsFixed(2)} '
                  '${AppStrings.egp.tr()}/${AppStrings.hourUnit.tr()}',
              variant: AppTextVariant.caption,
              color: tokens.ink2,
            ),
        ],
      ),
    );
  }
}
