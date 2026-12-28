import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/layout/app_state_view.dart';
import 'package:kazmo/art_core/widgets/navigation/booking_flow_stepper.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/core/utils/booking_error_formatter.dart';
import 'package:kazmo/features/booking/data/models/booking_params.dart';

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
    return BlocSelector<
      CheckoutCubit,
      CheckoutState,
      ({_CheckoutPhase phase, String? errorMessage})
    >(
      selector: (state) =>
          (phase: _phase(state), errorMessage: state.errorMessage),
      builder: (context, view) {
        switch (view.phase) {
          case _CheckoutPhase.loading:
            return const SingleChildScrollView(child: CheckoutSkeleton());
          case _CheckoutPhase.quoteError:
            final isEnglish =
                Localizations.maybeLocaleOf(context)?.languageCode == 'en';
            final rawError = view.errorMessage;
            final formatted = rawError != null && rawError.isNotEmpty
                ? getBookingErrorMessage(rawError, isEnglish)
                : null;
            final genericFallback = isEnglish
                ? 'Unable to complete the operation.'
                : 'تعذر إتمام العملية.';
            final subtitle = formatted != null && formatted != genericFallback
                ? formatted
                : AppStrings.checkoutErrorBody.tr();
            return AppStateView.error(
              title: AppStrings.checkoutErrorTitle.tr(),
              subtitle: subtitle,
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
                        const BookingFlowStepper(currentStep: 3),
                        const SizedBox(height: AppSpacingTokens.s16),
                        const CheckoutRealtimeBanner(),
                        const CheckoutCountdownTimerWidget(),
                        CheckoutSummaryCard(params: params),
                        const SizedBox(height: AppSpacingTokens.s12),
                        CheckoutLateArrivalBanner(lounge: params.lounge),
                        const SizedBox(height: AppSpacingTokens.s24),
                        CheckoutVoucherSection(
                          voucherController: voucherController,
                        ),
                        const SizedBox(height: AppSpacingTokens.s24),
                        const _PaymentMethodHeader(),
                        const SizedBox(height: AppSpacingTokens.s8),
                        CheckoutPaymentMethodsSection(lounge: params.lounge),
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
  Widget build(BuildContext context) => AppText(
    text: AppStrings.paymentMethod.tr(),
    variant: AppTextVariant.subheading,
    fontWeight: FontWeight.w700,
    color: AppColorTokens.of(context).ink,
  );
}
