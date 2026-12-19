import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/layout/app_state_view.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/features/booking/data/models/booking_params.dart';

import '../checkout_cubit.dart';
import '../checkout_state.dart';
import 'checkout_bottom_pay_bar.dart';
import 'checkout_countdown_timer_widget.dart';
import 'checkout_late_arrival_banner.dart';
import 'checkout_payment_methods_section.dart';
import 'checkout_realtime_banner.dart';
import 'checkout_skeleton.dart';
import 'checkout_summary_card.dart';
import 'checkout_voucher_section.dart';

enum _CheckoutPhase { loading, quoteError, ready }

/// Checkout body composition. Each section owns its own targeted `BlocBuilder`;
/// this widget only decides between the shaped skeleton, the quote error state
/// and the checkout content with its sticky footer.
class CheckoutBody extends StatelessWidget {
  final CheckoutParams params;
  final TextEditingController voucherController;

  const CheckoutBody({
    super.key,
    required this.params,
    required this.voucherController,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CheckoutCubit, CheckoutState>(
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.serverQuote != current.serverQuote ||
          previous.holdToken != current.holdToken ||
          previous.isHoldExpired != current.isHoldExpired ||
          previous.createdBookingId != current.createdBookingId,
      builder: (context, state) {
        switch (_phase(state)) {
          case _CheckoutPhase.loading:
            return const SingleChildScrollView(child: CheckoutSkeleton());
          case _CheckoutPhase.quoteError:
            return AppStateView.error(
              title: AppStrings.checkoutErrorTitle.tr(),
              subtitle: AppStrings.checkoutErrorBody.tr(),
              onRetry: () => context.read<CheckoutCubit>().retryServerQuote(),
            );
          case _CheckoutPhase.ready:
            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AppSpacingTokens.s16,
                      AppSpacingTokens.s12,
                      AppSpacingTokens.s16,
                      AppSpacingTokens.s16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const CheckoutRealtimeBanner(),
                        const CheckoutCountdownTimerWidget(),
                        const SizedBox(height: AppSpacingTokens.s12),
                        CheckoutSummaryCard(params: params),
                        const SizedBox(height: AppSpacingTokens.s12),
                        CheckoutVoucherSection(
                          voucherController: voucherController,
                        ),
                        const SizedBox(height: AppSpacingTokens.s16),
                        const _PaymentMethodHeader(),
                        const SizedBox(height: AppSpacingTokens.s8),
                        CheckoutPaymentMethodsSection(lounge: params.lounge),
                        const SizedBox(height: AppSpacingTokens.s12),
                        CheckoutLateArrivalBanner(lounge: params.lounge),
                        const SizedBox(height: AppSpacingTokens.s16),
                        const _EncryptionCaption(),
                      ],
                    ),
                  ),
                ),
                CheckoutBottomPayBar(params: params),
              ],
            );
        }
      },
    );
  }

  _CheckoutPhase _phase(CheckoutState state) {
    final hasQuote = state.serverQuote != null;
    if (!hasQuote && state.status == CheckoutStatus.initial) {
      return _CheckoutPhase.loading;
    }
    if (!hasQuote && state.status == CheckoutStatus.loading) {
      return _CheckoutPhase.loading;
    }
    if (!hasQuote &&
        state.status == CheckoutStatus.failure &&
        !state.isHoldExpired &&
        state.createdBookingId == null) {
      return _CheckoutPhase.quoteError;
    }
    return _CheckoutPhase.ready;
  }
}

class _PaymentMethodHeader extends StatelessWidget {
  const _PaymentMethodHeader();

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return AppBaselineRow(
      mainAxisSize: MainAxisSize.max,
      children: [
        Expanded(
          child: AppText(
            text: AppStrings.paymentMethod.tr(),
            variant: AppTextVariant.subheading,
            fontWeight: FontWeight.w700,
            color: tokens.ink,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacingTokens.s8),
        AppText(
          text: AppStrings.checkoutEncrypted.tr(),
          variant: AppTextVariant.caption,
          color: tokens.ink2,
        ),
      ],
    );
  }
}

class _EncryptionCaption extends StatelessWidget {
  const _EncryptionCaption();

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.lock_outline_rounded, size: 13, color: tokens.inkMuted),
        const SizedBox(width: AppSpacingTokens.s8),
        Flexible(
          child: OpticalRowLabel(
            child: AppText(
              text: AppStrings.checkoutEncryptionCaption.tr(),
              variant: AppTextVariant.caption,
              color: tokens.ink2,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
}
