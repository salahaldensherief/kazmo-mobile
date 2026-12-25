import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/lists/kazmo_summary_row.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/art_core/widgets/text/price_widget.dart';
import 'package:playspot/features/booking/data/models/booking_params.dart';
import 'package:playspot/features/booking/presentation/widgets/booking_date_time_format.dart';

import '../checkout_cubit.dart';
import '../checkout_state.dart';
import 'checkout_labels.dart';
import 'checkout_price_breakdown.dart';

/// Checkout summary: lounge/room identity, four neutral fact pills and the
/// server-supplied price breakdown. Every figure comes from `serverQuote` or the
/// params handed over by the booking screen; nothing is recalculated here.
class CheckoutSummaryCard extends StatelessWidget {
  final CheckoutParams params;

  const CheckoutSummaryCard({super.key, required this.params});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CheckoutCubit, CheckoutState>(
      buildWhen: (previous, current) =>
          previous.discountAmount != current.discountAmount ||
          previous.serverQuote != current.serverQuote,
      builder: (context, state) {
        final tokens = AppColorTokens.of(context);
        final quote = state.serverQuote;
        if (params.roomActivityIds.isNotEmpty && quote == null) {
          return PlaySpotSurfaceCard(
            child: AppText(
              text: AppStrings.activityPriceAtCheckout.tr(),
              variant: AppTextVariant.body,
              color: tokens.ink2,
            ),
          );
        }

        final isArabic =
            Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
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
        final depositDue = state.serverDepositRequired
            ? state.serverDeposit
            : null;
        final breakdown = CheckoutPriceBreakdown.fromAmounts(
          baseLabel: params.roomActivityIds.isNotEmpty
              ? AppStrings.originalActivityPrice.tr()
              : AppStrings.checkoutBasePriceLabel.tr(),
          baseAmount: baseAmount,
          extrasLabel: AppStrings.checkoutExtrasLabel.tr(),
          extrasAmount: extrasAmount,
          promoLabel: params.discountLabel ?? AppStrings.offerDiscount.tr(),
          promoDiscount: roomDiscount,
          voucherLabel: AppStrings.voucherDiscount.tr(),
          voucherDiscount: voucherDiscount,
          adjustmentLabel: AppStrings.checkoutAdjustmentLabel.tr(),
          total: total,
          depositDueNow: depositDue,
        );

        return PlaySpotSurfaceCard(
          tone: PlaySpotCardTone.flush,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacingTokens.s16),
                child: _SummaryHeader(params: params, isArabic: isArabic),
              ),
              Container(height: 1, color: tokens.border),
              Padding(
                padding: const EdgeInsets.all(AppSpacingTokens.s16),
                child: Column(
                  children: [
                    for (final row in breakdown.rows)
                      KazmoSummaryRow(
                        label: row.label,
                        variant: row.isDiscount
                            ? KazmoSummaryRowVariant.discount
                            : KazmoSummaryRowVariant.normal,
                        valueWidget: PriceWidget(
                          price: row.amount,
                          size: KazmoMoneySize.compact,
                          color: row.isDiscount ? tokens.success : tokens.ink,
                        ),
                      ),
                    KazmoSummaryRow(
                      label:
                          (state.serverFinalTotal == null
                                  ? AppStrings.bookingEstimatedTotal
                                  : AppStrings.checkoutTotalLabel)
                              .tr(),
                      variant: KazmoSummaryRowVariant.total,
                      valueWidget: PriceWidget(
                        price: breakdown.total,
                        size: KazmoMoneySize.price,
                        color: tokens.accentText,
                      ),
                    ),
                    if ((quote?['lounge_credit_balance'] as num?) != null &&
                        ((quote?['lounge_credit_balance'] as num) > 0 ||
                            (quote?['credit_applied'] as num? ?? 0) > 0)) ...[
                      KazmoSummaryRow(
                        label: AppStrings.checkoutLoungeCreditBalance.tr(),
                        valueWidget: PriceWidget(
                          price:
                              (quote?['lounge_credit_balance'] as num?)
                                  ?.toDouble() ??
                              0,
                          size: KazmoMoneySize.compact,
                          color: tokens.ink2,
                        ),
                      ),
                      KazmoSummaryRow(
                        label: AppStrings.checkoutCreditAppliedLabel.tr(),
                        variant: KazmoSummaryRowVariant.discount,
                        valueWidget: PriceWidget(
                          price:
                              (quote?['credit_applied'] as num?)?.toDouble() ??
                              0,
                          size: KazmoMoneySize.compact,
                          color: tokens.success,
                        ),
                      ),
                      if (quote?['payable_after_credit'] != null)
                        KazmoSummaryRow(
                          label: AppStrings.checkoutPayableAfterCreditLabel
                              .tr(),
                          variant: KazmoSummaryRowVariant.total,
                          valueWidget: PriceWidget(
                            price:
                                (quote?['payable_after_credit'] as num?)
                                    ?.toDouble() ??
                                0,
                            size: KazmoMoneySize.price,
                            color: tokens.accentText,
                          ),
                        ),
                    ],
                    if (breakdown.depositDueNow != null) ...[
                      KazmoSummaryRow(
                        label: AppStrings.checkoutDepositDueLabel.tr(),
                        valueWidget: PriceWidget(
                          price: breakdown.depositDueNow ?? 0,
                          size: KazmoMoneySize.compact,
                          color: tokens.warning,
                        ),
                      ),
                      KazmoSummaryRow(
                        label: AppStrings.checkoutRemainingAtLoungeLabel.tr(),
                        valueWidget: PriceWidget(
                          price:
                              (quote?['reservation_deposit']?['remaining_at_lounge']
                                      as num?)
                                  ?.toDouble() ??
                              (breakdown.total - (breakdown.depositDueNow ?? 0))
                                  .clamp(0.0, breakdown.total),
                          size: KazmoMoneySize.compact,
                          color: tokens.ink,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SummaryHeader extends StatelessWidget {
  final CheckoutParams params;
  final bool isArabic;

  const _SummaryHeader({required this.params, required this.isArabic});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final facts = <String>[
      BookingDateTimeFormat.dayMonth(context, params.date),
      BookingDateTimeFormat.timeOfDay(context, params.startTime),
      CheckoutLabels.durationLabel(params),
      if (params.playMode != null)
        params.playMode == 'single'
            ? AppStrings.singlePlay.tr()
            : AppStrings.multiPlay.tr(),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: params.lounge.name,
                  variant: AppTextVariant.bodyStrong,
                  color: tokens.ink,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                AppText(
                  text: CheckoutLabels.roomLine(params, isArabic),
                  variant: AppTextVariant.caption,
                  color: tokens.ink2,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
            const SizedBox(height: AppSpacingTokens.s8),
            PlaySpotStatusPill(
              label: AppStrings.checkoutAwaitingConfirmation.tr(),
              tone: PlaySpotStatusTone.warning,
            ),
          ],
        ),
        const SizedBox(height: AppSpacingTokens.s8),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacingTokens.s8,
          runSpacing: AppSpacingTokens.s8,
          children: [
            for (final fact in facts)
              PlaySpotStatusPill(label: fact, tone: PlaySpotStatusTone.neutral),
          ],
        ),
      ],
    );
  }
}
