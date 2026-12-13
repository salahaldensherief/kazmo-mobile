import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:playspot/features/home/data/models/lounge_model.dart';

import '../checkout_cubit.dart';
import '../checkout_state.dart';

/// Late-arrival policy note. The grace period is server supplied by the lounge.
class CheckoutLateArrivalBanner extends StatelessWidget {
  final LoungeModel lounge;

  const CheckoutLateArrivalBanner({super.key, required this.lounge});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CheckoutCubit, CheckoutState>(
      buildWhen: (previous, current) =>
          previous.selectedMethod != current.selectedMethod,
      builder: (context, state) {
        final isCash = state.selectedMethod == PaymentMethod.cash;
        final graceMinutes = lounge.cashGracePeriodMinutes > 0
            ? lounge.cashGracePeriodMinutes
            : 10;

        return KazmoAlert(
          tone: KazmoAlertTone.warning,
          icon: Icons.timer_outlined,
          title: isCash
              ? AppStrings.cashLateArrivalTitle.tr()
              : AppStrings.prepaidLateArrivalTitle.tr(),
          body: isCash
              ? AppStrings.cashLatePolicyNotice.tr(
                  args: [graceMinutes.toString()],
                )
              : AppStrings.prepaidLatePolicyNotice.tr(),
        );
      },
    );
  }
}
