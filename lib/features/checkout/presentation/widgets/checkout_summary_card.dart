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
        final roomDiscount =
            (quote?['promo_discount_total'] as num?)?.toDouble() ??
            params.discountAmount;
        final voucherDiscount =
            (quote?['voucher_discount'] as num?)?.toDouble() ??
            state.discountAmount;
        final tax = _suppliedTax(quote);
        final total =
            (quote?['final_total'] as num?)?.toDouble() ??
            params.calculateFinalPrice(voucherDiscount);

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
                    KazmoSummaryRow(
                      label: params.roomActivityIds.isNotEmpty
                          ? AppStrings.originalActivityPrice.tr()
                          : AppStrings.checkoutBasePriceLabel.tr(),
                      valueWidget: PriceWidget(
                        price: baseAmount,
                        size: KazmoMoneySize.compact,
                        color: tokens.ink,
                      ),
                    ),
                    if (roomDiscount > 0)
                      KazmoSummaryRow(
                        label:
                            params.discountLabel ??
                            AppStrings.offerDiscount.tr(),
                        variant: KazmoSummaryRowVariant.discount,
                        valueWidget: PriceWidget(
                          price: -roomDiscount,
                          size: KazmoMoneySize.compact,
                          color: tokens.success,
                        ),
                      ),
                    if (voucherDiscount > 0)
                      KazmoSummaryRow(
                        label: AppStrings.voucherDiscount.tr(),
                        variant: KazmoSummaryRowVariant.discount,
                        valueWidget: PriceWidget(
                          price: -voucherDiscount,
                          size: KazmoMoneySize.compact,
                          color: tokens.success,
                        ),
                      ),
                    if (tax > 0)
                      KazmoSummaryRow(
                        label: AppStrings.checkoutTaxesAndFees.tr(),
                        valueWidget: PriceWidget(
                          price: tax,
                          size: KazmoMoneySize.compact,
                          color: tokens.ink,
                        ),
                      ),
                    KazmoSummaryRow(
                      label: AppStrings.checkoutTotalLabel.tr(),
                      variant: KazmoSummaryRowVariant.total,
                      valueWidget: PriceWidget(
                        price: total,
                        size: KazmoMoneySize.price,
                        color: tokens.accent,
                      ),
                    ),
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
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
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
            ),
            const SizedBox(width: AppSpacingTokens.s8),
            PlaySpotStatusPill(
              label: AppStrings.checkoutAwaitingConfirmation.tr(),
              tone: PlaySpotStatusTone.warning,
            ),
          ],
        ),
        const SizedBox(height: AppSpacingTokens.s8),
        Wrap(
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

/// Server-supplied tax figure. Zero means the row is not rendered at all.
double _suppliedTax(Map<String, dynamic>? quote) {
  if (quote == null) return 0;
  for (final key in ['tax_total', 'tax_amount', 'vat_total', 'vat_amount']) {
    final value = (quote[key] as num?)?.toDouble();
    if (value != null && value > 0) return value;
  }
  return 0;
}
