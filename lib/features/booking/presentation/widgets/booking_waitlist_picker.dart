import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/layout/app_bottom_sheet.dart';
import 'package:playspot/art_core/widgets/lists/kazmo_list_row.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

import 'booking_date_time_format.dart';

/// Picks one booked start time so the existing per-slot waitlist flow can run.
class BookingWaitlistPicker extends StatelessWidget {
  final List<TimeOfDay> slots;

  const BookingWaitlistPicker({super.key, required this.slots});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return KazmoSheet(
      title: AppStrings.bookingWaitlistPickerTitle.tr(),
      onClose: () => Navigator.of(context).maybePop(),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              text: AppStrings.bookingWaitlistPickerBody.tr(),
              variant: AppTextVariant.caption,
              color: tokens.ink2,
            ),
            const SizedBox(height: AppSpacingTokens.s8),
            for (var index = 0; index < slots.length; index++)
              KazmoListRow(
                label: BookingDateTimeFormat.timeOfDay(context, slots[index]),
                icon: Icons.notifications_none_rounded,
                tone: KazmoListRowTone.warning,
                chevron: false,
                isLast: index == slots.length - 1,
                onTap: () => Navigator.of(context).pop(slots[index]),
              ),
          ],
        ),
      ),
    );
  }
}
