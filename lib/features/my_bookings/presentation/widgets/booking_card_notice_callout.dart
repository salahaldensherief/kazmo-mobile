import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:playspot/core/constants/booking_status.dart';

import '../../data/models/booking_model.dart';

/// Single concise warning alert combining approval status (when pending),
/// late-arrival grace period, and total due figure — no stacked second notice.
class BookingCardNoticeCallout extends StatelessWidget {
  final BookingModel booking;

  const BookingCardNoticeCallout({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    final isPending = booking.status == BookingStatus.pending;
    final totalFormatted =
        booking.totalPrice == booking.totalPrice.roundToDouble()
        ? booking.totalPrice.toStringAsFixed(0)
        : booking.totalPrice.toStringAsFixed(2);
    final parts = <String>[
      if (isPending) AppStrings.bookingStatusPendingDesc.tr(),
      '${AppStrings.lateArrivalPolicyTitle.tr()}: ${AppStrings.lateArrivalPolicyDesc.tr()}',
      if (booking.totalPrice > 0)
        '${AppStrings.total.tr()}: $totalFormatted ${AppStrings.egp.tr()}',
    ];

    return KazmoAlert(
      tone: KazmoAlertTone.warning,
      icon: isPending
          ? Icons.hourglass_top_rounded
          : Icons.info_outline_rounded,
      body: parts.join(' · '),
    );
  }
}
