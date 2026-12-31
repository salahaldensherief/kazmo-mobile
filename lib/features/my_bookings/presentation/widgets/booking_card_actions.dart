import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/directions_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/core/constants/booking_status.dart';

import '../../data/models/booking_model.dart';
import 'booking_receipt_dialog.dart';
import 'quick_rebook_bottom_sheet.dart';

class BookingCardActions extends StatelessWidget {
  final BookingModel booking;
  final bool isUpcoming;
  final bool isCancelling;
  final VoidCallback? onCancel;

  const BookingCardActions({
    super.key,
    required this.booking,
    required this.isUpcoming,
    required this.isCancelling,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isLiveSession = booking.status == BookingStatus.inProgress;
    final showDirections =
        isUpcoming &&
        !isLiveSession &&
        (booking.mapsLink != null || booking.lat != null);
    final directions = DirectionsButton(
      lat: booking.lat,
      lng: booking.lng,
      isFullWidth: true,
      isPrimary: false,
    );
    final action = isLiveSession
        ? AppButton(
            variant: AppButtonVariant.primary,
            size: AppButtonSize.compact,
            block: true,
            content: ButtonContent(
              label: AppStrings.openLiveSessionCta.tr(),
              icon: Icon(
                Icons.play_circle_outline_rounded,
                size: 16,
                color: tokens.onAccent,
              ),
            ),
            behavior: ButtonBehavior.tap(
              onTap: () => context.pushNamed(
                RouterKeys.activeSession,
                extra: booking.id,
              ),
            ),
          )
        : isUpcoming
        ? AppButton(
            variant: AppButtonVariant.dangerOutline,
            size: AppButtonSize.compact,
            block: true,
            loading: isCancelling,
            content: ButtonContent(
              label: AppStrings.cancel.tr(),
              icon: Icon(Icons.close_rounded, size: 16, color: tokens.danger),
            ),
            behavior: ButtonBehavior.tap(
              isEnabled: !isCancelling,
              onTap: onCancel,
            ),
          )
        : AppButton(
            variant: AppButtonVariant.primary,
            size: AppButtonSize.compact,
            block: true,
            content: ButtonContent(
              label: AppStrings.rebook.tr(),
              icon: Icon(
                Icons.refresh_rounded,
                size: 16,
                color: tokens.onAccent,
              ),
            ),
            behavior: ButtonBehavior.tap(
              onTap: () => QuickRebookBottomSheet.show(context, booking),
            ),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            if (constraints.maxWidth < 280 * scale) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showDirections) ...[
                    directions,
                    const SizedBox(height: AppSpacingTokens.s8),
                  ],
                  action,
                ],
              );
            }
            return Row(
              children: [
                if (showDirections) ...[
                  Expanded(child: directions),
                  const SizedBox(width: AppSpacingTokens.s8),
                ],
                Expanded(child: action),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacingTokens.s4),
        Center(
          child: AppButton(
            variant: AppButtonVariant.ghost,
            size: AppButtonSize.compact,
            content: ButtonContent(
              label: AppStrings.bookingDetailsAndReceipt.tr(),
              maxLines: 2,
              trailingIcon: Icon(
                Icons.arrow_forward_rounded,
                size: 16,
                color: tokens.accent,
              ),
            ),
            behavior: ButtonBehavior.tap(
              onTap: () => BookingReceiptDialog.show(context, booking),
            ),
          ),
        ),
      ],
    );
  }
}
