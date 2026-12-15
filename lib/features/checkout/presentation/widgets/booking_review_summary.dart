import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/features/booking/data/models/booking_params.dart';
import 'package:playspot/features/booking/presentation/widgets/booking_date_time_format.dart';

import '../checkout_state.dart';
import 'checkout_labels.dart';
import 'checkout_price_breakdown.dart';

/// Read-only snapshot shown by the booking status reviews. Every amount is the
/// server-supplied figure from `serverQuote` (with the booking params preview as
/// fallback); nothing is recalculated here.
@immutable
class BookingReviewSummary {
  final String loungeName;
  final String roomLine;
  final String dateLabel;
  final String timeLabel;
  final String durationLabel;
  final List<(String label, double amount)> amountRows;
  final double total;
  final String? proofTimestampLabel;

  const BookingReviewSummary({
    required this.loungeName,
    required this.roomLine,
    required this.dateLabel,
    required this.timeLabel,
    required this.durationLabel,
    required this.amountRows,
    required this.total,
    this.proofTimestampLabel,
  });

  factory BookingReviewSummary.fromCheckout({
    required BuildContext context,
    required CheckoutParams params,
    required CheckoutState state,
  }) {
    final quote = state.serverQuote;
    final isArabic = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final baseAmount =
        (quote?['original_rooms_total'] as num?)?.toDouble() ??
        params.originalRoomSubtotal;
    final extrasAmount =
        (quote?['extras_total'] as num?)?.toDouble() ?? params.addonsTotal;
    final roomDiscount =
        (quote?['promo_discount_total'] as num?)?.toDouble() ??
        params.discountAmount;
    final voucherDiscount =
        (quote?['voucher_discount'] as num?)?.toDouble() ??
        state.discountAmount;
    final total =
        (quote?['final_total'] as num?)?.toDouble() ??
        params.calculateFinalPrice(voucherDiscount);
    final breakdown = CheckoutPriceBreakdown.fromAmounts(
      baseLabel: AppStrings.bookingSessionPrice.tr(),
      baseAmount: baseAmount,
      extrasLabel: AppStrings.checkoutExtrasLabel.tr(),
      extrasAmount: extrasAmount,
      promoLabel: params.discountLabel ?? AppStrings.offerDiscount.tr(),
      promoDiscount: roomDiscount,
      voucherLabel: AppStrings.voucherDiscount.tr(),
      voucherDiscount: voucherDiscount,
      adjustmentLabel: AppStrings.checkoutAdjustmentLabel.tr(),
      total: total,
    );

    return BookingReviewSummary(
      loungeName: params.lounge.name,
      roomLine: CheckoutLabels.roomLine(params, isArabic),
      dateLabel: BookingDateTimeFormat.dayMonth(context, params.date),
      timeLabel: BookingDateTimeFormat.timeOfDay(context, params.startTime),
      durationLabel: CheckoutLabels.durationLabel(params),
      amountRows: [for (final row in breakdown.rows) (row.label, row.amount)],
      total: breakdown.total,
    );
  }
}
