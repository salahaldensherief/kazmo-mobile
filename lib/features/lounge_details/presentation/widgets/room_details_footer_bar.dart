import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/layout/sticky_bottom_bar.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/art_core/widgets/text/price_widget.dart';

/// Room details footer: estimated hourly price with the select action, or the
/// booked variant with the next slot time and a disabled action.
class RoomDetailsFooterBar extends StatelessWidget {
  final double price;
  final double? originalPrice;
  final bool booked;
  final String? nextSlotLabel;
  final VoidCallback? onSelect;

  const RoomDetailsFooterBar({
    super.key,
    required this.price,
    required this.booked,
    this.originalPrice,
    this.nextSlotLabel,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final slot = nextSlotLabel;
    return KazmoFooterBar(
      overlay: false,
      summary: booked
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: AppStrings.roomNextSlot.tr(),
                  variant: AppTextVariant.overline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: AppText(
                    text: slot ?? '—',
                    variant: AppTextVariant.subheading,
                    fontWeight: FontWeight.w600,
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: AppStrings.estimatedRoomSubtotal.tr(),
                  variant: AppTextVariant.overline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                PriceWidget(
                  price: price,
                  originalAmount: originalPrice,
                  variant: originalPrice == null
                      ? KazmoMoneyVariant.amount
                      : KazmoMoneyVariant.discountPair,
                  size: KazmoMoneySize.price,
                ),
              ],
            ),
      primaryAction: booked
          ? AppButton(
              variant: AppButtonVariant.secondary,
              content: ButtonContent(label: AppStrings.roomBusy.tr()),
              behavior: ButtonBehavior.tap(isEnabled: false),
            )
          : AppButton(
              variant: AppButtonVariant.primary,
              content: ButtonContent(label: AppStrings.roomSelectRoom.tr()),
              behavior: ButtonBehavior.tap(
                isEnabled: onSelect != null,
                onTap: onSelect,
              ),
            ),
    );
  }
}
