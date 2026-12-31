import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:kazmo/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:kazmo/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/art_core/widgets/text/price_widget.dart';
import 'package:kazmo/core/constants/booking_status.dart';

import '../../data/models/booking_model.dart';
import 'booking_activity_summary.dart';
import 'booking_card_actions.dart';
import 'booking_card_notice_callout.dart';
import 'booking_card_schedule_strip.dart';

class BookingCard extends StatefulWidget {
  final BookingModel booking;
  final VoidCallback? onCancel;
  final bool isHighlighted;
  final bool isCancelling;

  const BookingCard({
    super.key,
    required this.booking,
    this.onCancel,
    this.isHighlighted = false,
    this.isCancelling = false,
  });

  @override
  State<BookingCard> createState() => _BookingCardState();
}

class _BookingCardState extends State<BookingCard> {
  bool _showHighlight = false;
  Timer? _highlightTimer;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    if (widget.isHighlighted) {
      _showHighlight = true;
      _startHighlightTimer();
    }
    _manageCountdownTimer();
  }

  @override
  void didUpdateWidget(covariant BookingCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isHighlighted && !oldWidget.isHighlighted) {
      setState(() => _showHighlight = true);
      _startHighlightTimer();
    }
    if (widget.booking != oldWidget.booking) {
      _manageCountdownTimer();
    }
  }

  void _startHighlightTimer() {
    _highlightTimer?.cancel();
    _highlightTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _showHighlight = false);
    });
  }

  void _manageCountdownTimer() {
    _countdownTimer?.cancel();
    if (widget.booking.isUpcoming) {
      _countdownTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final booking = widget.booking;
    final isUpcoming = booking.isUpcoming;
    final location = booking.loungeLocation.trim();
    final roomSpecsText = _roomSpecsText(booking);

    return PlaySpotSurfaceCard(
      padding: const EdgeInsets.all(AppSpacingTokens.s16),
      selected: _showHighlight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: booking.loungeName,
                      variant: AppTextVariant.subheading,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (location.isNotEmpty) ...[
                      const SizedBox(height: AppSpacingTokens.s4),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            color: tokens.inkMuted,
                            size: 14,
                          ),
                          const SizedBox(width: AppSpacingTokens.s4),
                          Expanded(
                            child: AppText(
                              text: location,
                              variant: AppTextVariant.caption,
                              color: tokens.ink2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              _BookingStatusPill(status: booking.status),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          BookingCardScheduleStrip(booking: booking, isUpcoming: isUpcoming),
          BookingActivitySummary(booking: booking),
          if (roomSpecsText.isNotEmpty) ...[
            const SizedBox(height: AppSpacingTokens.s8),
            Row(
              children: [
                Icon(
                  Icons.sports_esports_outlined,
                  size: 15,
                  color: tokens.inkMuted,
                ),
                const SizedBox(width: AppSpacingTokens.s8),
                Expanded(
                  child: AppText(
                    text: roomSpecsText,
                    variant: AppTextVariant.caption,
                    color: tokens.ink2,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacingTokens.s12),
          _PaymentStatusRow(booking: booking),
          _CancellationReasonAlert(booking: booking),
          if (isUpcoming) ...[
            const SizedBox(height: AppSpacingTokens.s12),
            BookingCardNoticeCallout(booking: booking),
          ],
          const SizedBox(height: AppSpacingTokens.s12),
          BookingCardActions(
            booking: booking,
            isUpcoming: isUpcoming,
            isCancelling: widget.isCancelling,
            onCancel: widget.onCancel,
          ),
        ],
      ),
    );
  }

  String _roomSpecsText(BookingModel booking) {
    final playMode = booking.playMode;
    final spaceType = booking.spaceType?.trim() ?? '';
    final screenSize = booking.screenSize.trim();
    final parts = <String>[
      if (spaceType.isNotEmpty) spaceType,
      if (playMode != null)
        playMode == 'single'
            ? AppStrings.singlePlay.tr()
            : AppStrings.multiPlay.tr(),
      if (booking.controllersCount > 0)
        '${booking.controllersCount} ${AppStrings.controllers.tr()}',
      if (screenSize.isNotEmpty) screenSize,
    ];
    return parts.join(' · ');
  }
}

class _BookingStatusPill extends StatelessWidget {
  final BookingStatus status;

  const _BookingStatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final (tone, label) = switch (status) {
      BookingStatus.inProgress => (
        PlaySpotStatusTone.success,
        AppStrings.live.tr(),
      ),
      BookingStatus.upcoming => (
        PlaySpotStatusTone.success,
        AppStrings.bookingStatusUpcoming.tr(),
      ),
      BookingStatus.pending => (
        PlaySpotStatusTone.warning,
        AppStrings.bookingStatusPending.tr(),
      ),
      BookingStatus.cancelled => (
        PlaySpotStatusTone.danger,
        AppStrings.bookingStatusCancelled.tr(),
      ),
      _ => (PlaySpotStatusTone.neutral, AppStrings.bookingStatusCompleted.tr()),
    };

    return PlaySpotStatusPill(
      label: label,
      tone: tone,
      showDot: status == BookingStatus.inProgress,
    );
  }
}

/// Payment status and payment method rendered as separate pills, never merged
/// into the booking status pill.
class _PaymentStatusRow extends StatelessWidget {
  final BookingModel booking;

  const _PaymentStatusRow({required this.booking});

  @override
  Widget build(BuildContext context) {
    final paymentStatus = booking.paymentStatus.toLowerCase();
    final method = booking.paymentMethod?.toLowerCase();
    final isCashPayLater =
        method == 'cash' &&
        (paymentStatus == 'unpaid' || paymentStatus.isEmpty) &&
        (booking.status == BookingStatus.inProgress ||
            booking.status == BookingStatus.upcoming ||
            booking.status == BookingStatus.pending);

    final (payTone, payLabel) = switch (paymentStatus) {
      'paid' => (PlaySpotStatusTone.success, AppStrings.paid.tr()),
      'partial' || 'partially_paid' => (
        PlaySpotStatusTone.accent,
        AppStrings.partiallyPaid.tr(),
      ),
      'refunded' => (PlaySpotStatusTone.neutral, AppStrings.refunded.tr()),
      'pending' => (
        PlaySpotStatusTone.warning,
        AppStrings.verificationPending.tr(),
      ),
      _ => isCashPayLater
          ? (PlaySpotStatusTone.neutral, AppStrings.payAfterPlay.tr())
          : (PlaySpotStatusTone.neutral, AppStrings.unpaid.tr()),
    };

    final methodLabel = switch (method) {
      'cash' => AppStrings.cashAtLounge.tr(),
      'mixed' => AppStrings.mixedPayment.tr(),
      _ => AppStrings.manualTransfer.tr(),
    };
    final methodTone = method == 'cash'
        ? PlaySpotStatusTone.success
        : PlaySpotStatusTone.neutral;

    final tokens = AppColorTokens.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Wrap(
            spacing: AppSpacingTokens.s8,
            runSpacing: AppSpacingTokens.s4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              PlaySpotStatusPill(
                label: payLabel,
                tone: payTone,
                showDot: paymentStatus == 'paid' || paymentStatus == 'pending',
              ),
              PlaySpotStatusPill(label: methodLabel, tone: methodTone),
            ],
          ),
        ),
        if (booking.totalPrice > 0) ...[
          const SizedBox(width: AppSpacingTokens.s8),
          PriceWidget(
            price: booking.totalPrice,
            size: KazmoMoneySize.price,
            color: tokens.accentText,
          ),
        ],
      ],
    );
  }
}

class _CancellationReasonAlert extends StatelessWidget {
  final BookingModel booking;

  const _CancellationReasonAlert({required this.booking});

  @override
  Widget build(BuildContext context) {
    final rejectionReason = booking.rejectionReason?.trim() ?? '';
    final cancellationReason = booking.cancellationReason?.trim() ?? '';
    final isRejection = rejectionReason.isNotEmpty;
    final reason = isRejection ? rejectionReason : cancellationReason;
    if (reason.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AppSpacingTokens.s12),
      child: KazmoAlert(
        tone: KazmoAlertTone.danger,
        icon: Icons.error_outline_rounded,
        title: isRejection
            ? AppStrings.rejectionReason.tr()
            : AppStrings.cancellationReason.tr(),
        body: reason,
      ),
    );
  }
}
