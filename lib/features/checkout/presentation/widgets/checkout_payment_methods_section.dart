import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:playspot/core/utils/booking_error_formatter.dart';
import 'package:playspot/features/home/data/models/lounge_model.dart';

import '../checkout_cubit.dart';
import '../checkout_state.dart';
import 'checkout_payment_method_card.dart';

/// Payment method choices. Availability, disabled cash rules and the selected
/// method all come from `CheckoutCubit`; this widget only renders them.
class CheckoutPaymentMethodsSection extends StatelessWidget {
  final LoungeModel? lounge;

  const CheckoutPaymentMethodsSection({super.key, this.lounge});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CheckoutCubit, CheckoutState>(
      buildWhen: (previous, current) =>
          previous.selectedMethod != current.selectedMethod ||
          previous.allowCashPayment != current.allowCashPayment ||
          previous.isCashEnabled != current.isCashEnabled ||
          previous.hasVodafoneCash != current.hasVodafoneCash ||
          previous.hasInstaPay != current.hasInstaPay ||
          previous.remainingBookingsForCash !=
              current.remainingBookingsForCash ||
          previous.cashDisabledReason != current.cashDisabledReason,
      builder: (context, state) {
        final disabledReason = state.cashDisabledReason;
        final configuredLounge = lounge;
        final hasVodafoneCash = configuredLounge != null
            ? LoungeModel.hasTransferWallet(configuredLounge)
            : state.hasVodafoneCash;
        final hasInstaPay = configuredLounge != null
            ? LoungeModel.hasTransferInstaPay(configuredLounge)
            : state.hasInstaPay;
        final cards = <Widget>[];

        void addCard(Widget card) {
          if (cards.isNotEmpty) {
            cards.add(const SizedBox(height: AppSpacingTokens.s8));
          }
          cards.add(card);
        }

        void select(PaymentMethod method) =>
            context.read<CheckoutCubit>().selectPaymentMethod(method);

        if (hasVodafoneCash) {
          addCard(
            CheckoutPaymentMethodCard(
              title: AppStrings.vodafoneCashOnly.tr(),
              subtitle: AppStrings.vodafoneCashOnlySubtitle.tr(),
              badge: CheckoutMethodBadge.vodafoneCash,
              selected: state.selectedMethod == PaymentMethod.vodafoneCash,
              onTap: () => select(PaymentMethod.vodafoneCash),
            ),
          );
        }

        if (hasInstaPay) {
          addCard(
            CheckoutPaymentMethodCard(
              title: AppStrings.instaPay.tr(),
              subtitle: AppStrings.instaPaySubtitle.tr(),
              badge: CheckoutMethodBadge.instaPay,
              selected: state.selectedMethod == PaymentMethod.instaPay,
              onTap: () => select(PaymentMethod.instaPay),
            ),
          );
        }

        if (!hasVodafoneCash && !hasInstaPay) {
          addCard(
            CheckoutPaymentMethodCard(
              title: AppStrings.vodafoneCash.tr(),
              subtitle: AppStrings.vodafoneCashSubtitle.tr(),
              badge: CheckoutMethodBadge.vodafoneCash,
              selected:
                  state.selectedMethod == PaymentMethod.vodafoneCash ||
                  state.selectedMethod == PaymentMethod.instaPay,
              onTap: () => select(PaymentMethod.vodafoneCash),
            ),
          );
        }

        if (state.allowCashPayment) {
          final reason = disabledReason == null || disabledReason.isEmpty
              ? formatCashRemainingBookingsMessage(
                  state.remainingBookingsForCash,
                )
              : (disabledReason == AppStrings.activityDepositTransferReason ||
                    disabledReason == AppStrings.cashDisabledByLounge ||
                    disabledReason == AppStrings.loungeRequiresPrepayment)
              ? disabledReason.tr()
              : disabledReason;
          addCard(
            CheckoutPaymentMethodCard(
              title: AppStrings.cashAtLounge.tr(),
              subtitle: state.isCashEnabled
                  ? AppStrings.cashAtLoungeSubtitle.tr()
                  : reason,
              badge: CheckoutMethodBadge.cash,
              selected: state.selectedMethod == PaymentMethod.cash,
              enabled: state.isCashEnabled,
              onTap: () {
                if (state.isCashEnabled) {
                  select(PaymentMethod.cash);
                  return;
                }
                HapticFeedback.vibrate();
                GameHudToast.show(context, reason, type: ToastType.warning);
              },
            ),
          );
        }

        return Column(children: cards);
      },
    );
  }
}
