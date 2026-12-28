import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';

import '../checkout_cubit.dart';
import '../checkout_state.dart';

/// The sticky footer owns the only live countdown.
class CheckoutCountdownTimerWidget extends StatelessWidget {
  const CheckoutCountdownTimerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<CheckoutCubit, CheckoutState, bool>(
      selector: (state) => state.isHoldExpired,
      builder: (context, expired) => expired
          ? Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: AppSpacingTokens.s12,
              ),
              child: KazmoAlert(
                tone: KazmoAlertTone.warning,
                icon: Icons.timer_off_outlined,
                title: AppStrings.checkoutHoldExpiredLabel.tr(),
                body: AppStrings.checkoutHoldExpiredNote.tr(),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
