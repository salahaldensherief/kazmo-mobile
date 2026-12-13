import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_elevation_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

import 'booking_review_summary.dart';
import 'booking_review_summary_card.dart';
import 'booking_review_timeline_card.dart';

/// `booking-rejected`: danger status alert, rejection-reason card, the supplied
/// booking summary with its meta grid, the request timeline and the explicit
/// no-QR-until-confirmed policy note.
class BookingRejectedDialog extends StatelessWidget {
  final String rejectionReason;
  final String? reviewedAtLabel;
  final BookingReviewSummary? summary;
  final VoidCallback onRetry;
  final VoidCallback onCancel;

  const BookingRejectedDialog({
    super.key,
    required this.rejectionReason,
    required this.onRetry,
    required this.onCancel,
    this.reviewedAtLabel,
    this.summary,
  });

  static Future<void> show({
    required BuildContext context,
    required String rejectionReason,
    required VoidCallback onRetry,
    required VoidCallback onCancel,
    String? reviewedAtLabel,
    BookingReviewSummary? summary,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: AppColorTokens.of(context).scrim,
      builder: (context) => BookingRejectedDialog(
        rejectionReason: rejectionReason,
        reviewedAtLabel: reviewedAtLabel,
        summary: summary,
        onRetry: onRetry,
        onCancel: onCancel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final dialogSummary = summary;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s16,
        vertical: AppSpacingTokens.s24,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: AppComponentTokens.dialogWidth,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: AppComponentTokens.dialogIcon,
                    height: AppComponentTokens.dialogIcon,
                    decoration: BoxDecoration(
                      color: tokens.dangerSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.cancel_rounded,
                      color: tokens.danger,
                      size: 26,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacingTokens.s12),
                AppText(
                  text: AppStrings.bookingStatusRejectedTitle.tr(),
                  variant: AppTextVariant.heading,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacingTokens.s8),
                AppText(
                  text: AppStrings.bookingStatusRejectedSubtitle.tr(),
                  variant: AppTextVariant.caption,
                  color: tokens.ink2,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacingTokens.s12),
                KazmoAlert(
                  tone: KazmoAlertTone.danger,
                  icon: Icons.warning_amber_rounded,
                  title: AppStrings.bookingDeclinedTitle.tr(),
                  body: rejectionReason.isNotEmpty
                      ? rejectionReason
                      : AppStrings.bookingDeclinedNoReason.tr(),
                ),
                const SizedBox(height: AppSpacingTokens.s12),
                _RejectionReasonCard(
                  rejectionReason: rejectionReason,
                  reviewedAtLabel: reviewedAtLabel,
                ),
                if (dialogSummary != null) ...[
                  const SizedBox(height: AppSpacingTokens.s12),
                  BookingReviewSummaryCard(
                    summary: dialogSummary,
                    statusLabel: AppStrings.bookingStatusPillRejected.tr(),
                    statusTone: PlaySpotStatusTone.danger,
                  ),
                ],
                const SizedBox(height: AppSpacingTokens.s12),
                const BookingReviewTimelineCard(rejected: true),
                const SizedBox(height: AppSpacingTokens.s12),
                KazmoAlert(
                  tone: KazmoAlertTone.warning,
                  icon: Icons.info_outline_rounded,
                  body: AppStrings.bookingNoQrPolicy.tr(),
                ),
                const SizedBox(height: AppSpacingTokens.s16),
                AppButton(
                  block: true,
                  variant: AppButtonVariant.primary,
                  content: ButtonContent(
                    label: AppStrings.bookingUploadNewProof.tr(),
                  ),
                  behavior: ButtonBehavior.tap(
                    onTap: () {
                      Navigator.of(context).pop();
                      onRetry();
                    },
                  ),
                ),
                const SizedBox(height: AppSpacingTokens.s8),
                AppButton(
                  block: true,
                  variant: AppButtonVariant.secondary,
                  content: ButtonContent(
                    label: AppStrings.bookingBackToMyBookings.tr(),
                  ),
                  behavior: ButtonBehavior.tap(
                    onTap: () {
                      Navigator.of(context).pop();
                      onCancel();
                    },
                  ),
                ),
                const SizedBox(height: AppSpacingTokens.s8),
                AppText(
                  text: AppStrings.bookingReuploadHint.tr(),
                  variant: AppTextVariant.caption,
                  color: tokens.ink2,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RejectionReasonCard extends StatelessWidget {
  final String rejectionReason;
  final String? reviewedAtLabel;

  const _RejectionReasonCard({
    required this.rejectionReason,
    this.reviewedAtLabel,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final reviewedAt = reviewedAtLabel;
    return Container(
      padding: const EdgeInsets.all(AppSpacingTokens.s12),
      decoration: BoxDecoration(
        color: tokens.dangerSoft,
        borderRadius: AppRadiusTokens.cardBorderRadius,
        border: Border.all(color: tokens.danger.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: AppStrings.rejectionReason.tr(),
            variant: AppTextVariant.overline,
            fontWeight: FontWeight.w700,
            color: tokens.danger,
          ),
          const SizedBox(height: AppSpacingTokens.s4),
          AppText(
            text: rejectionReason.isNotEmpty
                ? rejectionReason
                : AppStrings.bookingDeclinedNoReason.tr(),
            variant: AppTextVariant.bodyStrong,
            color: tokens.ink,
          ),
          if (reviewedAt != null && reviewedAt.isNotEmpty) ...[
            const SizedBox(height: AppSpacingTokens.s4),
            AppText(
              text: reviewedAt,
              variant: AppTextVariant.caption,
              color: tokens.ink2,
            ),
          ],
        ],
      ),
    );
  }
}
