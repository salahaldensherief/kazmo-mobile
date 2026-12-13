import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/layout/app_bottom_sheet.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/art_core/widgets/text/price_widget.dart';

import '../../domain/entities/booking_price_quote.dart';

/// Server price changed while booking. Both totals are supplied by the caller;
/// the sheet only renders them and the displayed difference.
class PriceChangedBottomSheet extends StatelessWidget {
  final double oldPrice;
  final double newPrice;
  final BookingPriceQuote? newQuote;

  const PriceChangedBottomSheet({
    super.key,
    required this.oldPrice,
    required this.newPrice,
    this.newQuote,
  });

  static Future<bool> show(
    BuildContext context, {
    required double oldPrice,
    required double newPrice,
    BookingPriceQuote? newQuote,
  }) async {
    final result = await AppBottomSheet.show<bool>(
      context: context,
      child: PriceChangedBottomSheet(
        oldPrice: oldPrice,
        newPrice: newPrice,
        newQuote: newQuote,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final difference = newPrice - oldPrice;
    final isIncrease = difference > 0;
    final sign = difference > 0
        ? '+'
        : difference < 0
        ? '-'
        : '';
    final oldLabel = '${_amount(oldPrice)} ${AppStrings.egp.tr()}';
    final newLabel = '${_amount(newPrice)} ${AppStrings.egp.tr()}';
    final quote = newQuote;
    final reason = AppStrings.bookingPriceChangedReason.tr(
      args: [oldLabel, newLabel],
    );

    final actions = Row(
      children: [
        Expanded(
          child: AppButton(
            variant: AppButtonVariant.secondary,
            block: true,
            content: ButtonContent(label: AppStrings.bookingGoBack.tr()),
            behavior: ButtonBehavior.tap(
              onTap: () => Navigator.of(context).pop(false),
            ),
          ),
        ),
        const SizedBox(width: AppSpacingTokens.s8),
        Expanded(
          child: AppButton(
            variant: AppButtonVariant.primary,
            block: true,
            content: ButtonContent(label: AppStrings.bookingAcceptPrice.tr()),
            behavior: ButtonBehavior.tap(
              onTap: () => Navigator.of(context).pop(true),
            ),
          ),
        ),
      ],
    );

    return KazmoSheet(
      title: AppStrings.priceUpdated.tr(),
      onClose: () => Navigator.of(context).maybePop(),
      actions: actions,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: AppComponentTokens.dialogIcon,
                height: AppComponentTokens.dialogIcon,
                decoration: BoxDecoration(
                  color: tokens.warningSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.error_outline_rounded,
                  color: tokens.warning,
                  size: 28,
                ),
              ),
            ),
            const SizedBox(height: AppSpacingTokens.s12),
            AppText(
              text: reason,
              variant: AppTextVariant.body,
              color: tokens.ink2,
            ),
            if (quote?.hasPeak == true) ...[
              const SizedBox(height: AppSpacingTokens.s8),
              AppText(
                text: AppStrings.priceUpdatedDesc.tr(),
                variant: AppTextVariant.caption,
                color: tokens.ink2,
              ),
            ],
            const SizedBox(height: AppSpacingTokens.s12),
            PlaySpotSurfaceCard(
              tone: PlaySpotCardTone.subtle,
              padding: const EdgeInsets.all(AppSpacingTokens.s12),
              child: Row(
                children: [
                  Expanded(
                    child: AppText(
                      text: AppStrings.bookingPriceChangedDifference.tr(),
                      variant: AppTextVariant.caption,
                      color: tokens.ink2,
                    ),
                  ),
                  const SizedBox(width: AppSpacingTokens.s8),
                  PriceWidget(
                    amountText: '$sign${_amount(difference.abs())}',
                    size: KazmoMoneySize.price,
                    color: isIncrease ? tokens.warning : tokens.success,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacingTokens.s8),
            AppText(
              text: AppStrings.bookingPriceChangedNote.tr(),
              variant: AppTextVariant.caption,
              color: tokens.ink2,
            ),
          ],
        ),
      ),
    );
  }

  String _amount(double value) {
    return NumberFormat('#,##0.##', 'en').format(value);
  }
}
