import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/widgets/feedback/kazmo_progress_bar.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';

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
          previous.serverQuote != current.serverQuote ||
          previous.cashUnlockThreshold != current.cashUnlockThreshold ||
          previous.completedBookingsCount != current.completedBookingsCount ||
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

        if (state.selectedMethod != PaymentMethod.cash &&
            (hasVodafoneCash || hasInstaPay)) {
          addCard(
            AppText(
              text: AppStrings.checkoutProofReview.tr(),
              variant: AppTextVariant.caption,
            ),
          );
        }
        if (state.allowCashPayment ||
            state.serverQuote?['cash_block_reason'] ==
                'CASH_PAYMENT_DISABLED') {
          final grace = state.serverQuote?['no_show_grace_minutes'];
          if (state.isCashEnabled &&
              state.serverQuote?['cash_trust_status'] == 'warned' &&
              state.serverQuote?['require_prepaid_first_time'] != true) {
            addCard(
              AppText(
                text: AppStrings.cashStrikeWarning.tr(),
                variant: AppTextVariant.body,
                color: AppColorTokens.of(context).warning,
              ),
            );
          }
          final reason = switch (disabledReason) {
            AppStrings.cashRehab => AppStrings.cashRehab.tr(
              args: [state.remainingBookingsForCash.toString()],
            ),
            AppStrings.cashMultiDeposit ||
            AppStrings.cashActiveLimit ||
            AppStrings.activityDepositTransferReason ||
            AppStrings.cashDisabledByLounge ||
            AppStrings.loungeRequiresPrepayment => disabledReason?.tr() ?? '',
            _ => switch (state.remainingBookingsForCash) {
              1 => AppStrings.cashDisabledRemainingOne.tr(),
              2 => AppStrings.cashDisabledRemainingTwo.tr(),
              <= 0 => AppStrings.loungeRequiresPrepayment.tr(),
              final count => AppStrings.cashDisabledRemainingMany.tr(
                args: [count.toString()],
              ),
            },
          };
          addCard(
            CheckoutPaymentMethodCard(
              title: AppStrings.cashAtLounge.tr(),
              subtitle: state.isCashEnabled
                  ? grace is int
                        ? AppStrings.cashGraceNotice.tr(
                            args: [grace.toString()],
                          )
                        : AppStrings.cashAtLoungeSubtitle.tr()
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
          final completed = state.completedBookingsCount;
          final threshold = state.cashUnlockThreshold;
          if (!state.isCashEnabled &&
              (state.serverQuote?['cash_block_reason'] == null ||
                  state.serverQuote?['cash_block_reason'] ==
                      'CASH_REQUIRES_COMPLETED_BOOKINGS') &&
              state.serverQuote?['completed_bookings_at_lounge'] == completed &&
              completed >= 0 &&
              completed < threshold &&
              state.remainingBookingsForCash > 0 &&
              disabledReason != AppStrings.cashDisabledByLounge &&
              disabledReason != AppStrings.activityDepositTransferReason) {
            addCard(
              Row(
                children: [
                  Expanded(
                    child: AppText(
                      text: AppStrings.checkoutCashProgress.tr(),
                      variant: AppTextVariant.caption,
                    ),
                  ),
                  const SizedBox(width: AppSpacingTokens.s8),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: AppText(
                      text: '$completed / $threshold',
                      variant: AppTextVariant.label,
                    ),
                  ),
                ],
              ),
            );
            addCard(KazmoProgressBar(value: completed / threshold));
          }
        }

        return Column(children: cards);
      },
    );
  }
}
