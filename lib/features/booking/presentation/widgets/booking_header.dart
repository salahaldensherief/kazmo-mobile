import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

import 'booking_date_time_format.dart';

/// Step overline, page heading and the localized selected-date pill.
class BookingHeader extends StatelessWidget {
  final DateTime selectedDate;

  const BookingHeader({super.key, required this.selectedDate});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          text: AppStrings.bookingStepOneOfTwo.tr(),
          variant: AppTextVariant.overline,
          fontWeight: FontWeight.w700,
          color: tokens.ink2,
        ),
        const SizedBox(height: AppSpacingTokens.s4),
        AppText(
          text: AppStrings.bookingPickDurationTitle.tr(),
          variant: AppTextVariant.heading,
          fontWeight: FontWeight.w700,
          color: tokens.ink,
        ),
      ],
    );
    final datePill = PlaySpotStatusPill(
      label: BookingDateTimeFormat.dayMonth(context, selectedDate),
      tone: PlaySpotStatusTone.accent,
      icon: Icons.calendar_today_rounded,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 340) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading,
              const SizedBox(height: AppSpacingTokens.s8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: datePill,
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: heading),
            const SizedBox(width: AppSpacingTokens.s8),
            datePill,
          ],
        );
      },
    );
  }
}
