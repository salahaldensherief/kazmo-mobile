import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/layout/sticky_bottom_bar.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/art_core/widgets/text/price_widget.dart';
import 'package:kazmo/features/booking/data/models/booking_offer_info.dart';
import 'package:kazmo/features/booking/data/models/booking_params.dart';

import '../booking_cubit.dart';
import '../booking_state.dart';
import 'booking_slot_availability.dart';

/// Sticky estimated total, the hold note and the Continue action.
class BookingBottomBar extends StatefulWidget {
  final BookingDetailsParams params;

  const BookingBottomBar({super.key, required this.params});

  @override
  State<BookingBottomBar> createState() => _BookingBottomBarState();
}

class _BookingBottomBarState extends State<BookingBottomBar> {
  bool _isVerifying = false;
  bool _checkoutOpen = false;

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);

    return BlocBuilder<BookingCubit, BookingState>(
      buildWhen: (previous, current) =>
          previous.roomActivityIds != current.roomActivityIds ||
          previous.startTime != current.startTime ||
          previous.status != current.status ||
          previous.durationMinutes != current.durationMinutes ||
          previous.isOpenTime != current.isOpenTime ||
          previous.playMode != current.playMode ||
          previous.roomPlayModes != current.roomPlayModes ||
          previous.priceQuote != current.priceQuote ||
          previous.extraControllersCount != current.extraControllersCount ||
          previous.bookedTimeSlots != current.bookedTimeSlots ||
          previous.slotPrices != current.slotPrices ||
          previous.selectedDate != current.selectedDate ||
          previous.holdToken != current.holdToken,
      builder: (context, state) {
        final isArabic = context.locale.languageCode == 'ar';
        final subtotals = state.getCalculatedSubtotals(widget.params, isArabic);
        final offerInfo = state.getOfferInfo(widget.params, isArabic);
        final totalPrice = (subtotals['totalPrice'] as num?)?.toDouble() ?? 0.0;
        final originalTotalPrice =
            (subtotals['originalTotalPrice'] as num?)?.toDouble() ?? totalPrice;
        final hasAvailableSlot = BookingSlotAvailability.hasAvailableSlot(
          state,
          widget.params.lounge,
        );
        final isOpenTime = state.isOpenTime;
        final canProceed = isOpenTime
            ? (state.status != BookingStatus.loading && !_isVerifying)
            : (state.startTime != null &&
                  state.status != BookingStatus.loading &&
                  hasAvailableSlot &&
                  !_isVerifying);
        final isLoading = state.status == BookingStatus.loading || _isVerifying;

        final totalSummary = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              text: isOpenTime
                  ? AppStrings.openTimeDuration.tr()
                  : AppStrings.bookingEstimatedTotal.tr(),
              variant: AppTextVariant.overline,
              color: tokens.ink2,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacingTokens.s8),
            if (isOpenTime)
              AppText(
                text: AppStrings.openTimeNoUpfrontTotal.tr(),
                variant: AppTextVariant.subheading,
                fontWeight: FontWeight.w700,
                color: tokens.accentText,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              )
            else
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: PriceWidget(
                  price: totalPrice,
                  originalAmount: offerInfo.hasOffer
                      ? originalTotalPrice
                      : null,
                  variant: offerInfo.hasOffer
                      ? KazmoMoneyVariant.discountPair
                      : KazmoMoneyVariant.amount,
                  size: KazmoMoneySize.price,
                  color: tokens.accentText,
                ),
              ),
          ],
        );

        final continueButton = AppButton(
          variant: AppButtonVariant.primary,
          block: true,
          loading: isLoading,
          content: ButtonContent(
            label: _isVerifying
                ? AppStrings.checkingAvailability.tr()
                : isOpenTime
                ? AppStrings.startSessionNow.tr()
                : AppStrings.continueText.tr(),
            trailingIcon: _isVerifying
                ? null
                : Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: canProceed ? tokens.onAccent : tokens.inkMuted,
                  ),
          ),
          behavior: ButtonBehavior.tap(
            isEnabled: canProceed,
            onTap: () => isOpenTime
                ? _startOpenTime(context)
                : _continue(
                    context,
                    subtotals,
                    offerInfo,
                    totalPrice,
                    originalTotalPrice,
                  ),
          ),
        );

        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

        return StickyBottomBar(
          overlay: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 340 || textScale > 1.25) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        totalSummary,
                        const SizedBox(height: AppSpacingTokens.s12),
                        continueButton,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: totalSummary),
                      const SizedBox(width: AppSpacingTokens.s12),
                      SizedBox(
                        width: AppComponentTokens.bookingContinueButtonWidth,
                        child: continueButton,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacingTokens.s12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shield_outlined, size: 12, color: tokens.ink2),
                  const SizedBox(width: AppSpacingTokens.s4),
                  Flexible(
                    child: AppText(
                      text: isOpenTime
                          ? AppStrings.openTimePayAtCloseNote.tr()
                          : AppStrings.bookingEstimatedHoldNote.tr(),
                      variant: AppTextVariant.overline,
                      color: tokens.ink2,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _startOpenTime(BuildContext context) async {
    if (_isVerifying ||
        _checkoutOpen ||
        ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    setState(() => _isVerifying = true);
    final cubit = context.read<BookingCubit>();
    final String? bookingId;
    try {
      bookingId = await cubit.startOpenTimeBooking();
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
    if (bookingId == null || bookingId.isEmpty || !context.mounted) return;
    context.goNamed(RouterKeys.activeSession, extra: bookingId);
  }

  Future<void> _continue(
    BuildContext context,
    Map<String, dynamic> subtotals,
    BookingOfferInfo offerInfo,
    double totalPrice,
    double originalTotalPrice,
  ) async {
    if (_isVerifying ||
        _checkoutOpen ||
        ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    setState(() => _isVerifying = true);
    final cubit = context.read<BookingCubit>();
    final bool isAvailable;
    try {
      isAvailable = await cubit.verifyAvailabilityBeforeProceed();
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
    if (!isAvailable || !mounted) return;

    final currentState = cubit.state;
    final startTime = currentState.startTime;
    final holdToken = currentState.holdToken;
    final holdExpiresAt = currentState.holdExpiresAt;
    final heldStartAt = currentState.heldStartAt;
    if (startTime == null ||
        holdToken == null ||
        holdExpiresAt == null ||
        heldStartAt == null) {
      return;
    }

    final rawBreakdown = subtotals['roomsBreakdown'];
    final roomsBreakdown = rawBreakdown is List
        ? rawBreakdown.whereType<Map<String, dynamic>>().toList()
        : <Map<String, dynamic>>[];

    final params = widget.params;
    final checkoutParams = CheckoutParams(
      lounge: params.lounge,
      rooms: params.rooms,
      roomActivityIds: currentState.roomActivityIds,
      roomsBreakdown: roomsBreakdown,
      date: currentState.selectedDate,
      startTime: startTime,
      duration: currentState.durationMinutes,
      originalRoomSubtotal:
          (subtotals['originalRoomSubtotal'] as num?)?.toDouble() ?? 0.0,
      discountedRoomSubtotal:
          (subtotals['discountedRoomSubtotal'] as num?)?.toDouble() ?? 0.0,
      discountAmount:
          (subtotals['roomDiscountAmount'] as num?)?.toDouble() ?? 0.0,
      discountPercentage: offerInfo.discountPercentage,
      discountLabel: offerInfo.discountLabel,
      discountSource: offerInfo.discountSource,
      addonsTotal: (subtotals['addonsTotal'] as num?)?.toDouble() ?? 0.0,
      totalPrice: totalPrice,
      originalTotalPrice: originalTotalPrice,
      addOns: params.extras,
      playMode: params.rooms.length == 1 ? currentState.playMode.name : null,
      extraControllers: currentState.extraControllersCount,
      extraControllerPrice: params.room.extraControllerPrice,
      appliedHourlyRate: offerInfo.discountedHourlyRate,
      holdToken: holdToken,
      holdExpiresAt: holdExpiresAt,
      resolvedStartAt: heldStartAt,
    );

    if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) return;
    _checkoutOpen = true;
    try {
      await context.pushNamed(RouterKeys.checkout, extra: checkoutParams);
    } finally {
      _checkoutOpen = false;
    }
  }
}
