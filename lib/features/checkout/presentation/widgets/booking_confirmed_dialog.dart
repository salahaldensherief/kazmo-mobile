import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_elevation_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/features/booking/presentation/widgets/booking_date_time_format.dart';
import 'package:kazmo/features/my_bookings/data/models/booking_model.dart';

import 'booking_qr_code.dart';

/// `booking-confirmed` and its `pending` / `upload-failed` variants.
///
/// The QR plate and the booking code are rendered only for the confirmed
/// variant; both pending variants stay explicitly QR-free.
enum BookingConfirmedVariant { confirmed, pending, uploadFailed }

class BookingConfirmedDialog extends StatelessWidget {
  final BookingConfirmedVariant variant;
  final String title;
  final String description;
  final String? bookingCode;
  final String? slotLabel;
  final String? qrData;
  final VoidCallback onViewBookings;
  final VoidCallback? onClose;

  const BookingConfirmedDialog({
    super.key,
    required this.variant,
    required this.title,
    required this.description,
    required this.onViewBookings,
    this.onClose,
    this.bookingCode,
    this.slotLabel,
    this.qrData,
  });

  static Future<void> showConfirmed(
    BuildContext context,
    BookingModel booking, {
    VoidCallback? onViewBookings,
    VoidCallback? onClose,
  }) {
    final routerContext = context;
    final slotLabel =
        '${BookingDateTimeFormat.dayMonth(context, booking.date)} '
        '\u00b7 '
        '${BookingDateTimeFormat.timeOfDay(context, TimeOfDay.fromDateTime(booking.startDateTime))}';
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: AppColorTokens.of(context).scrim,
      builder: (_) => BookingConfirmedDialog(
        variant: BookingConfirmedVariant.confirmed,
        title: AppStrings.bookingConfirmedTitle.tr(),
        description: AppStrings.bookingConfirmedQrDesc.tr(),
        bookingCode: booking.id,
        slotLabel: slotLabel,
        qrData: 'kazmo://booking/${booking.id}',
        onViewBookings:
            onViewBookings ??
            () {
              if (routerContext.mounted) {
                routerContext.goNamed(
                  RouterKeys.home,
                  extra: <String, dynamic>{
                    'tabIndex': 1,
                    'highlightedBookingId': booking.id,
                  },
                );
              }
            },
        onClose:
            onClose ??
            () {
              if (routerContext.mounted) {
                routerContext.goNamed(RouterKeys.home, extra: 0);
              }
            },
      ),
    );
  }

  static Future<void> showPending({
    ValueChanged<DialogRoute<void>>? onRoute,
    required BuildContext context,
    required bool uploadFailed,
    required String description,
    required String slotLabel,
    required VoidCallback onViewBookings,
    VoidCallback? onClose,
  }) {
    final route = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: AppColorTokens.of(context).scrim,
      builder: (_) => BookingConfirmedDialog(
        variant: uploadFailed
            ? BookingConfirmedVariant.uploadFailed
            : BookingConfirmedVariant.pending,
        title: AppStrings.bookingPendingRequestTitle.tr(),
        description: description,
        slotLabel: slotLabel,
        onViewBookings: onViewBookings,
        onClose: onClose,
      ),
    );
    onRoute?.call(route);
    return Navigator.of(context, rootNavigator: true).push(route);
  }

  bool get _isConfirmed => variant == BookingConfirmedVariant.confirmed;

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isConfirmed = _isConfirmed;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s16,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppComponentTokens.dialogWidth,
        ),
        child: Container(
          padding: const EdgeInsets.all(AppSpacingTokens.s24),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: AppRadiusTokens.dialogBorderRadius,
            boxShadow: AppElevationTokens.shadowDialog(
              Theme.of(context).brightness,
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: AppComponentTokens.dialogIcon,
                  height: AppComponentTokens.dialogIcon,
                  decoration: BoxDecoration(
                    color: isConfirmed
                        ? tokens.successSoft
                        : tokens.warningSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isConfirmed
                        ? Icons.calendar_month_rounded
                        : Icons.schedule_rounded,
                    color: isConfirmed ? tokens.success : tokens.warning,
                    size: 26,
                  ),
                ),
                const SizedBox(height: AppSpacingTokens.s12),
                AppText(
                  text: title,
                  variant: AppTextVariant.heading,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacingTokens.s8),
                AppText(
                  text: description,
                  variant: AppTextVariant.caption,
                  color: tokens.ink2,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacingTokens.s12),
                _StatusPlate(
                  variant: variant,
                  bookingCode: bookingCode,
                  slotLabel: slotLabel,
                  qrData: qrData,
                ),
                const SizedBox(height: AppSpacingTokens.s16),
                AppButton(
                  block: true,
                  variant: AppButtonVariant.primary,
                  content: ButtonContent(label: AppStrings.viewMyBookings.tr()),
                  behavior: ButtonBehavior.tap(
                    onTap: () {
                      Navigator.of(context).pop();
                      onViewBookings();
                    },
                  ),
                ),
                const SizedBox(height: AppSpacingTokens.s8),
                AppButton(
                  block: true,
                  variant: AppButtonVariant.secondary,
                  content: ButtonContent(label: AppStrings.close.tr()),
                  behavior: ButtonBehavior.tap(
                    onTap: () {
                      Navigator.of(context).pop();
                      onClose?.call();
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPlate extends StatelessWidget {
  final BookingConfirmedVariant variant;
  final String? bookingCode;
  final String? slotLabel;
  final String? qrData;

  const _StatusPlate({
    required this.variant,
    this.bookingCode,
    this.slotLabel,
    this.qrData,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final confirmed = variant == BookingConfirmedVariant.confirmed;
    final rawCode = bookingCode?.trim();
    final isFullUuid =
        rawCode != null &&
        RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        ).hasMatch(rawCode);
    final code = isFullUuid ? '#${rawCode.substring(0, 8).toUpperCase()}' : rawCode;
    final qr = qrData;
    final slot = slotLabel;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacingTokens.s12),
      decoration: BoxDecoration(
        color: tokens.surfaceSubtle,
        borderRadius: AppRadiusTokens.cardBorderRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: PlaySpotStatusPill(
                  label: confirmed
                      ? AppStrings.bookingStatusPillConfirmed.tr()
                      : AppStrings.bookingStatusPillPendingReview.tr(),
                  tone: confirmed
                      ? PlaySpotStatusTone.success
                      : PlaySpotStatusTone.warning,
                ),
              ),
              if (confirmed && code != null && code.isNotEmpty) ...[
                const SizedBox(width: AppSpacingTokens.s8),
                Flexible(
                  child: Directionality(
                    textDirection: ui.TextDirection.ltr,
                    child: AppText(
                      text: code,
                      variant: AppTextVariant.caption,
                      color: tokens.ink2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (confirmed && qr != null) ...[
            const SizedBox(height: AppSpacingTokens.s12),
            Center(child: KazmoQRCode(data: qr)),
            const SizedBox(height: AppSpacingTokens.s8),
            AppText(
              text: AppStrings.bookingShowQrOnArrival.tr(),
              variant: AppTextVariant.caption,
              color: tokens.ink2,
              textAlign: TextAlign.center,
            ),
          ] else ...[
            const SizedBox(height: AppSpacingTokens.s8),
            AppText(
              text: AppStrings.bookingNoQrShort.tr(),
              variant: AppTextVariant.body,
              color: tokens.ink2,
              textAlign: TextAlign.center,
            ),
          ],
          if (slot != null && slot.isNotEmpty) ...[
            const SizedBox(height: AppSpacingTokens.s8),
            Container(height: 1, color: tokens.border),
            const SizedBox(height: AppSpacingTokens.s8),
            Row(
              children: [
                AppText(
                  text: AppStrings.bookingSlotLabel.tr(),
                  variant: AppTextVariant.caption,
                  color: tokens.ink2,
                ),
                const SizedBox(width: AppSpacingTokens.s12),
                Expanded(
                  child: AppText(
                    text: slot,
                    variant: AppTextVariant.bodyStrong,
                    color: tokens.ink,
                    textAlign: TextAlign.end,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
