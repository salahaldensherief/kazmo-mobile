import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_alert.dart';

import '../checkout_cubit.dart';
import '../checkout_state.dart';

/// Soft warning shown when the booking-status socket drops after the booking was
/// created. It never replaces the success state and only offers a manual retry.
class CheckoutRealtimeBanner extends StatelessWidget {
  const CheckoutRealtimeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CheckoutCubit, CheckoutState>(
      buildWhen: (previous, current) =>
          previous.isRealtimeDisconnected != current.isRealtimeDisconnected ||
          previous.createdBookingId != current.createdBookingId,
      builder: (context, state) {
        if (!state.isRealtimeDisconnected || state.createdBookingId == null) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsetsDirectional.only(
            bottom: AppSpacingTokens.s12,
          ),
          child: KazmoAlert(
            key: const Key('checkout_realtime_disconnected_banner'),
            tone: KazmoAlertTone.warning,
            icon: Icons.wifi_off_rounded,
            body: AppStrings.realtimeConnectionLost.tr(),
            action: AppButton(
              variant: AppButtonVariant.ghost,
              size: AppButtonSize.compact,
              content: ButtonContent(label: AppStrings.retry.tr()),
              behavior: ButtonBehavior.tap(
                onTap: () =>
                    context.read<CheckoutCubit>().refreshBookingStatus(),
              ),
            ),
          ),
        );
      },
    );
  }
}
