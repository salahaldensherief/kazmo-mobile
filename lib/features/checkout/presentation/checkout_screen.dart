import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/router/app_router.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/widgets/layout/app_dialog.dart';
import 'package:kazmo/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:kazmo/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:kazmo/core/constants/booking_status.dart';
import 'package:kazmo/core/utils/booking_error_formatter.dart';
import 'package:kazmo/features/booking/data/models/booking_params.dart';
import 'package:kazmo/features/booking/presentation/widgets/booking_date_time_format.dart';
import 'package:kazmo/features/booking/presentation/widgets/price_changed_bottom_sheet.dart';
import 'package:kazmo/features/profile/presentation/profile/profile_cubit.dart';

import 'checkout_cubit.dart';
import 'checkout_state.dart';
import 'widgets/booking_confirmed_dialog.dart';
import 'widgets/booking_rejected_dialog.dart';
import 'widgets/booking_review_summary.dart';
import 'widgets/checkout_body.dart';

class CheckoutScreen extends StatefulWidget {
  final CheckoutParams params;

  const CheckoutScreen({super.key, required this.params});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _voucherController = TextEditingController();
  bool _allowPop = false;
  DialogRoute<void>? _pendingRoute;
  bool _terminalOpen = false;

  void _dismissPending() {
    final route = _pendingRoute;
    if (route != null && route.isActive) route.navigator?.removeRoute(route);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CheckoutCubit>().initCheckout(widget.params);
      }
    });
  }

  @override
  void dispose() {
    _voucherController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBackAttempt();
      },
      child: BlocListener<CheckoutCubit, CheckoutState>(
        listenWhen: (previous, current) =>
            previous.status != current.status ||
            previous.liveBookingStatus != current.liveBookingStatus ||
            previous.errorMessage != current.errorMessage ||
            previous.priceChangedFailure != current.priceChangedFailure ||
            previous.isHoldExpired != current.isHoldExpired,
        listener: _handleStateChange,
        child: Scaffold(
          backgroundColor: tokens.canvas,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                KazmoAppBar(
                  title: AppStrings.orderSummary.tr(),
                  onBack: _handleBackAttempt,
                ),
                Expanded(
                  child: CheckoutBody(
                    params: widget.params,
                    voucherController: _voucherController,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _handleStateChange(BuildContext context, CheckoutState state) {
    final confirmedBooking = state.confirmedBooking;
    if (state.liveBookingStatus == BookingStatus.upcoming &&
        confirmedBooking != null) {
      if (_terminalOpen) return;
      _terminalOpen = true;
      _dismissPending();
      BookingConfirmedDialog.showConfirmed(
        context,
        confirmedBooking,
        onViewBookings: () => _goToMyBookings(bookingId: confirmedBooking.id),
        onClose: _goToHome,
      ).whenComplete(() {
        if (mounted) _terminalOpen = false;
      });
      return;
    }

    final rejectionReason = state.rejectionReason;
    if (state.liveBookingStatus == BookingStatus.cancelled &&
        rejectionReason != null) {
      if (_terminalOpen) return;
      _terminalOpen = true;
      _dismissPending();
      BookingRejectedDialog.show(
        context: context,
        rejectionReason: rejectionReason,
        summary: BookingReviewSummary.fromCheckout(
          context: context,
          params: widget.params,
          state: state,
        ),
        onRetry: () => context.read<CheckoutCubit>().retryAfterRejection(),
        onCancel: () => context.goNamed(RouterKeys.home, extra: 1),
      ).whenComplete(() {
        if (mounted) _terminalOpen = false;
      });
      return;
    }

    if (state.status == CheckoutStatus.success) {
      context.read<ProfileCubit>().getUserData();
      _showPendingRequestDialog(state);
      return;
    }

    if (state.status != CheckoutStatus.failure) return;

    final priceFailure = state.priceChangedFailure;
    if (priceFailure != null) {
      PriceChangedBottomSheet.show(
        context,
        oldPrice: priceFailure.oldPrice,
        newPrice: priceFailure.newPrice,
        newQuote: priceFailure.newQuote,
      ).then((accepted) {
        if (accepted && context.mounted) {
          context.read<CheckoutCubit>().retryServerQuote();
        }
      });
      return;
    }

    final rawMessage = state.errorMessage;
    if (rawMessage == null || rawMessage.trim().isEmpty) return;
    final isEnglish =
        Localizations.maybeLocaleOf(context)?.languageCode == 'en';
    final errorMsg = state.isSlotTaken
        ? rawMessage
        : getBookingErrorMessage(rawMessage, isEnglish);
    GameHudToast.show(context, errorMsg, type: ToastType.error);
  }

  void _showPendingRequestDialog(CheckoutState state) {
    if (_pendingRoute != null || _terminalOpen) return;
    final isMultiRoom = widget.params.rooms.length > 1;
    final descriptionKey = state.paymentProofUploadFailed
        ? AppStrings.bookingCreatedProofUploadFailed
        : state.isReconciledPending
        ? AppStrings.bookingCreatedPendingConfirmation
        : state.paymentProofAttached
        ? (isMultiRoom
              ? AppStrings.bookingPendingReviewWithMultiRoomNote
              : AppStrings.bookingPendingReview)
        : (isMultiRoom
              ? AppStrings.bookingRequestNoPaymentWithMultiRoomNote
              : AppStrings.bookingRequestNoPayment);

    BookingConfirmedDialog.showPending(
      onRoute: (route) => _pendingRoute = route,
      context: context,
      uploadFailed: state.paymentProofUploadFailed,
      description: descriptionKey.tr(),
      slotLabel: _slotLabel(),
      onViewBookings: () => _goToMyBookings(bookingId: state.createdBookingId),
      onClose: _goToHome,
    ).whenComplete(() {
      if (mounted) _pendingRoute = null;
    });
  }

  String _slotLabel() {
    final date = BookingDateTimeFormat.dayMonth(context, widget.params.date);
    final time = BookingDateTimeFormat.timeOfDay(
      context,
      widget.params.startTime,
    );
    return '$date \u00b7 $time';
  }

  void _goToMyBookings({String? bookingId}) {
    final navContext = AppRouter.navigatorKey.currentContext ?? context;
    if (bookingId != null && bookingId.isNotEmpty) {
      navContext.goNamed(
        RouterKeys.home,
        extra: <String, dynamic>{
          'tabIndex': 1,
          'highlightedBookingId': bookingId,
        },
      );
      return;
    }
    navContext.goNamed(RouterKeys.home, extra: 1);
  }

  void _goToHome() {
    final navContext = AppRouter.navigatorKey.currentContext ?? context;
    navContext.goNamed(RouterKeys.home, extra: 0);
  }

  void _popNow() {
    if (!mounted || _allowPop) return;
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
      if (context.canPop()) {
        context.pop();
      } else {
        _goToHome();
      }
    });
  }

  void _handleBackAttempt() {
    final state = context.read<CheckoutCubit>().state;
    if (state.status == CheckoutStatus.loading) return;
    // Once a booking has already been created, never pop back into the stale
    // booking form where the user could accidentally double-book the slot.
    if (state.createdBookingId != null) {
      _goToHome();
      return;
    }
    final hasActiveHold =
        state.holdToken != null &&
        !state.isHoldExpired &&
        state.createdBookingId == null;
    if (!hasActiveHold) {
      _popNow();
      return;
    }
    AppDialog.show(
      context,
      type: AppDialogType.confirm,
      title: AppStrings.leaveCheckoutTitle,
      description: AppStrings.leaveCheckoutMessage,
      confirmText: AppStrings.checkoutLeaveAction,
      cancelText: AppStrings.checkoutLeaveStay,
      onConfirm: _popNow,
    );
  }
}
