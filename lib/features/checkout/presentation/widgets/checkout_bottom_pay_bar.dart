import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_elevation_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/layout/sticky_bottom_bar.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/art_core/widgets/text/price_widget.dart';
import 'package:kazmo/features/booking/data/models/booking_params.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';

import '../checkout_cubit.dart';
import '../checkout_state.dart';
import 'vodafone_cash_bottom_sheet.dart';

/// Sticky checkout footer: server total and hold countdown on the top line, one
/// full-width primary action below. Disabled while the hold has expired.
///
/// Set [overlay] when the bar is composed inside a `Stack` (the checkout screen).
/// Without it the same surface is embedded in normal layout flow, which keeps
/// the footer usable on hosts that are not a `Stack`.
class CheckoutBottomPayBar extends StatelessWidget {
  final CheckoutParams params;
  final bool overlay;

  const CheckoutBottomPayBar({
    super.key,
    required this.params,
    this.overlay = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CheckoutCubit, CheckoutState>(
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.discountAmount != current.discountAmount ||
          previous.serverQuote != current.serverQuote ||
          previous.selectedMethod != current.selectedMethod ||
          previous.isHoldExpired != current.isHoldExpired ||
          previous.isSlotTaken != current.isSlotTaken,
      builder: (context, state) {
        final content = _PayBarContent(params: params, state: state);
        return overlay
            ? StickyBottomBar(child: content)
            : _EmbeddedFooter(child: content);
      },
    );
  }
}

class _PayBarContent extends StatelessWidget {
  final CheckoutParams params;
  final CheckoutState state;

  const _PayBarContent({required this.params, required this.state});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final finalPrice =
        state.serverPayableAfterCredit ??
        state.serverFinalTotal ??
        params.calculateFinalPrice(state.discountAmount);
    final transferAmount = state.serverTransferAmount;
    final isCashOrPostPay = state.selectedMethod == PaymentMethod.cash;
    final quoteFailed =
        (state.serverFinalTotal != null && transferAmount == null ||
            state.status == CheckoutStatus.failure &&
                (state.serverFinalTotal == null ||
                    state.priceChangedFailure != null)) &&
        !state.isHoldExpired;
    final expired = state.isHoldExpired;
    final hasTransferDraft =
        (state.senderWalletNumber?.trim().isNotEmpty ?? false) ||
        (state.transactionReference?.trim().isNotEmpty ?? false) ||
        state.pendingReceiptFile != null;
    final blockedByExpiry = expired && !hasTransferDraft;
    final isLoading = state.status == CheckoutStatus.loading;

    final label = blockedByExpiry
        ? AppStrings.checkoutHoldExpiredCta.tr()
        : isLoading
        ? AppStrings.processing.tr()
        : quoteFailed
        ? AppStrings.retryPriceCalculation.tr()
        : isCashOrPostPay
        ? AppStrings.sendBookingRequest.tr()
        : AppStrings.checkoutPayNowWithAmount.tr(
            args: [(transferAmount ?? 0).toStringAsFixed(2)],
          );
    final buttonLabel = state.isSlotTaken
        ? AppStrings.holdExpiredLabel.tr()
        : label;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    text:
                        (!isCashOrPostPay &&
                                    state.serverDepositRequired &&
                                    transferAmount != null
                                ? AppStrings.reservationDeposit
                                : state.serverFinalTotal == null
                                ? AppStrings.bookingEstimatedTotal
                                : AppStrings.checkoutTotalLabel)
                            .tr(),
                    variant: AppTextVariant.overline,
                    color: tokens.ink2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacingTokens.s4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: PriceWidget(
                      price:
                          !isCashOrPostPay &&
                              state.serverDepositRequired &&
                              transferAmount != null
                          ? transferAmount
                          : finalPrice,
                      size: KazmoMoneySize.price,
                      color: tokens.accentText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacingTokens.s12),
            Flexible(child: _HoldCountdown(expired: expired)),
          ],
        ),
        const SizedBox(height: AppSpacingTokens.s12),
        AppButton(
          variant: AppButtonVariant.primary,
          block: true,
          loading: isLoading,
          content: ButtonContent(label: buttonLabel),
          behavior: ButtonBehavior.tap(
            isEnabled:
                !isLoading &&
                !blockedByExpiry &&
                !state.isSlotTaken &&
                (state.serverFinalTotal != null || quoteFailed),
            onTap: () => _pay(
              context,
              quoteFailed: quoteFailed,
              isCashOrPostPay: isCashOrPostPay,
              transferAmount: transferAmount,
              blockedByExpiry: blockedByExpiry,
            ),
          ),
        ),
      ],
    );
  }

  void _pay(
    BuildContext context, {
    required bool quoteFailed,
    required bool isCashOrPostPay,
    required double? transferAmount,
    required bool blockedByExpiry,
  }) {
    final cubit = context.read<CheckoutCubit>();
    if (state.isSlotTaken || blockedByExpiry) return;

    if (quoteFailed) {
      cubit.retryServerQuote();
      return;
    }

    final isArabic = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    if (isCashOrPostPay) {
      cubit.processPayment(params, isArabic: isArabic, paymentMethod: 'cash');
      return;
    }

    final hasVodafoneCash = LoungeModel.hasTransferWallet(params.lounge);
    final hasInstaPay = LoungeModel.hasTransferInstaPay(params.lounge);
    final String initialMethod;
    if (state.selectedMethod == PaymentMethod.instaPay && hasInstaPay) {
      initialMethod = 'InstaPay';
    } else if (state.selectedMethod == PaymentMethod.vodafoneCash &&
        hasVodafoneCash) {
      initialMethod = 'Vodafone Cash';
    } else if (hasInstaPay && !hasVodafoneCash) {
      initialMethod = 'InstaPay';
    } else {
      initialMethod = 'Vodafone Cash';
    }

    VodafoneCashBottomSheet.show(
      context: context,
      amount: transferAmount ?? 0,
      loungeName: params.lounge.name,
      walletNumber: params.lounge.effectiveWalletNumber ?? '',
      instaPayAccount: params.lounge.effectiveInstapayHandle,
      initialMethod: initialMethod,
      checkoutParams: params,
      onConfirm: (method, receiptFile, senderAccount, transactionRef) {
        cubit.processPayment(
          params,
          isArabic: isArabic,
          receiptFile: receiptFile,
          paymentMethod: 'manual_transfer',
          senderAccount: senderAccount,
          senderWalletPhone: senderAccount,
          transactionReference: transactionRef,
        );
      },
    );
  }
}

class _HoldCountdown extends StatelessWidget {
  final bool expired;

  const _HoldCountdown({required this.expired});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return BlocSelector<CheckoutCubit, CheckoutState, String>(
      selector: (state) =>
          state.isHoldExpired ? '00:00' : state.formattedRemainingTime,
      builder: (context, remaining) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          AppText(
            text: AppStrings.checkoutTimeLeft.tr(),
            variant: AppTextVariant.overline,
            color: tokens.ink2,
            textAlign: TextAlign.end,
          ),
          const SizedBox(height: AppSpacingTokens.s4),
          AppText(
            text: remaining,
            textDirection: ui.TextDirection.ltr,
            variant: AppTextVariant.bodyStrong,
            color: expired ? tokens.danger : tokens.warning,
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

/// Same surface treatment as the shared sticky bar, rendered in normal flow so
/// embedded hosts do not need a `Stack` ancestor.
class _EmbeddedFooter extends StatelessWidget {
  final Widget child;

  const _EmbeddedFooter({required this.child});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(top: BorderSide(color: tokens.border)),
        boxShadow: isDark
            ? AppElevationTokens.shadowBarDark
            : AppElevationTokens.shadowBarLight,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacingTokens.s16,
            AppSpacingTokens.s12,
            AppSpacingTokens.s16,
            AppSpacingTokens.s16,
          ),
          child: child,
        ),
      ),
    );
  }
}
