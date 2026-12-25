import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

import '../../app_strings.dart';
import '../../theme/app_color_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../buttons/app_button.dart';
import '../buttons/res/button_behavior.dart';
import '../buttons/res/button_content.dart';
import '../cards/play_spot_surface_card.dart';
import '../chips/play_spot_filter_pill.dart';
import '../layout/dashed_divider.dart';
import '../text/app_text.dart';
import '../text/price_widget.dart';

/// Shared `transfer-sheet` body used by the checkout transfer proof sheet and the
/// standalone manual payment sheet.
///
/// It is presentation only: methods availability, the amount due and every form
/// control are supplied by the caller. A submitted proof never claims that the
/// transfer was verified.
class KazmoTransferSheetBody extends StatelessWidget {
  final Widget? holdBanner;
  final Widget? methodSelector;
  final String destinationLabel;
  final String destination;
  final VoidCallback? onCopy;
  final double amount;
  final double? originalAmount;
  final String? depositNote;
  final Widget senderField;
  final Widget referenceField;
  final Widget uploadBox;
  final VoidCallback? onWhatsApp;
  final VoidCallback? onSubmit;
  final bool submitEnabled;
  final bool isSubmitting;

  const KazmoTransferSheetBody({
    super.key,
    required this.destinationLabel,
    required this.destination,
    required this.amount,
    required this.senderField,
    required this.referenceField,
    required this.uploadBox,
    this.holdBanner,
    this.methodSelector,
    this.onCopy,
    this.originalAmount,
    this.depositNote,
    this.onWhatsApp,
    this.onSubmit,
    this.submitEnabled = true,
    this.isSubmitting = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final banner = holdBanner;
    final selector = methodSelector;
    final original = originalAmount;
    final note = depositNote;
    final hasDiscount = original != null && original > amount;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (banner != null) ...[
            banner,
            const SizedBox(height: AppSpacingTokens.s12),
          ],
          if (selector != null) ...[
            selector,
            const SizedBox(height: AppSpacingTokens.s12),
          ],
          PlaySpotSurfaceCard(
            tone: PlaySpotCardTone.subtle,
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
                            text: destinationLabel,
                            variant: AppTextVariant.caption,
                            color: tokens.ink2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: AppSpacingTokens.s4),
                          Directionality(
                            textDirection: ui.TextDirection.ltr,
                            child: AppText(
                              text: destination,
                              variant: AppTextVariant.subheading,
                              fontWeight: FontWeight.w700,
                              color: tokens.accentText,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onCopy != null) ...[
                      const SizedBox(width: AppSpacingTokens.s8),
                      PlaySpotFilterPill(
                        label: AppStrings.transferCopy.tr(),
                        icon: TablerIcons.copy,
                        variant: PlaySpotFilterPillVariant.accentSoft,
                        onTap: onCopy,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacingTokens.s12),
                DashedDivider(color: tokens.borderStrong),
                const SizedBox(height: AppSpacingTokens.s12),
                Row(
                  children: [
                    Expanded(
                      child: AppText(
                        text: AppStrings.transferAmountDueLabel.tr(),
                        variant: AppTextVariant.caption,
                        color: tokens.ink2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacingTokens.s12),
                    PriceWidget(
                      price: amount,
                      originalAmount: hasDiscount ? original : null,
                      variant: hasDiscount
                          ? KazmoMoneyVariant.discountPair
                          : KazmoMoneyVariant.amount,
                      size: KazmoMoneySize.price,
                      color: tokens.ink,
                    ),
                  ],
                ),
                if (note != null && note.isNotEmpty) ...[
                  const SizedBox(height: AppSpacingTokens.s8),
                  AppText(
                    text: note,
                    variant: AppTextVariant.caption,
                    color: tokens.ink2,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          AppText(
            text: AppStrings.receiptAttachmentPendingNotice.tr(),
            variant: AppTextVariant.caption,
            color: tokens.ink2,
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          senderField,
          const SizedBox(height: AppSpacingTokens.s12),
          referenceField,
          const SizedBox(height: AppSpacingTokens.s12),
          uploadBox,
          const SizedBox(height: AppSpacingTokens.s12),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  variant: AppButtonVariant.secondary,
                  block: true,
                  content: ButtonContent(
                    label: AppStrings.transferWhatsApp.tr(),
                    icon: Icon(
                      TablerIcons.brand_whatsapp,
                      size: 18,
                      color: tokens.success,
                    ),
                  ),
                  behavior: ButtonBehavior.tap(
                    isEnabled: onWhatsApp != null,
                    onTap: onWhatsApp,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              Expanded(
                child: AppButton(
                  variant: AppButtonVariant.primary,
                  block: true,
                  loading: isSubmitting,
                  content: ButtonContent(
                    label: AppStrings.submitTransferProof.tr(),
                  ),
                  behavior: ButtonBehavior.tap(
                    isEnabled: submitEnabled && !isSubmitting,
                    onTap: onSubmit,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          AppText(
            text: AppStrings.transferReviewDisclaimer.tr(),
            variant: AppTextVariant.caption,
            color: tokens.ink2,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
