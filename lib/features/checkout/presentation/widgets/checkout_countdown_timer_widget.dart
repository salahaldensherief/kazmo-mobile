import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_countdown_banner.dart';

import '../checkout_cubit.dart';
import '../checkout_state.dart';

/// Hold countdown for the checkout screen. It reads the timer that the hold
/// cubit owns and never starts or extends a hold itself.
class CheckoutCountdownTimerWidget extends StatelessWidget {
  const CheckoutCountdownTimerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CheckoutCubit, CheckoutState>(
      buildWhen: (previous, current) =>
          previous.remainingSeconds != current.remainingSeconds ||
          previous.isHoldExpired != current.isHoldExpired ||
          previous.selectedMethod != current.selectedMethod,
      builder: (context, state) {
        final expired = state.isHoldExpired;
        return KazmoCountdownBanner(
          label: expired
              ? AppStrings.checkoutHoldExpiredLabel.tr()
              : AppStrings.checkoutHoldExpiresIn.tr(),
          timerText: expired ? '00:00' : state.formattedRemainingTime,
          note: expired
              ? AppStrings.checkoutHoldExpiredNote.tr()
              : AppStrings.checkoutHoldTransferNote.tr(),
          expired: expired,
        );
      },
    );
  }
}
