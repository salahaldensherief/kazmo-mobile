import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/art_core/widgets/text/price_widget.dart';
import 'package:kazmo/features/lounge_details/data/models/extra_model.dart';

import '../checkout_cubit.dart';
import '../checkout_state.dart';

/// Inline horizontal drinks & snacks strip shown directly inside Checkout so
/// players can add canteen items with one tap without hunting for a hidden sheet.
class CheckoutInlineExtrasCarousel extends StatelessWidget {
  const CheckoutInlineExtrasCarousel({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isArabic = context.locale.languageCode == 'ar';

    return BlocBuilder<CheckoutCubit, CheckoutState>(
      buildWhen: (previous, current) =>
          previous.availableExtras != current.availableExtras ||
          previous.selectedExtras != current.selectedExtras ||
          previous.createdBookingId != current.createdBookingId,
      builder: (context, state) {
        if (state.availableExtras.isEmpty || state.createdBookingId != null) {
          return const SizedBox.shrink();
        }

        final selectedCount = state.selectedExtras.values.fold<int>(
          0,
          (sum, qty) => sum + qty,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: AppText(
                    text: AppStrings.bookingCanteenOfferTitle.tr(),
                    variant: AppTextVariant.bodyStrong,
                    color: tokens.ink,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacingTokens.s8),
                AppText(
                  text: selectedCount > 0
                      ? AppStrings.canteenSelectedCount.tr(
                          namedArgs: {'count': '$selectedCount'},
                        )
                      : AppStrings.checkoutOptional.tr(),
                  variant: AppTextVariant.caption,
                  color: selectedCount > 0 ? tokens.accentText : tokens.ink2,
                ),
              ],
            ),
            const SizedBox(height: AppSpacingTokens.s8),
            SizedBox(
              height: AppComponentTokens.checkoutExtraCarouselHeight,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: state.availableExtras.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacingTokens.s8),
                itemBuilder: (context, index) {
                  final extra = state.availableExtras[index];
                  final qty = state.selectedExtras[extra.id] ?? 0;
                  return _InlineExtraCard(
                    extra: extra,
                    isArabic: isArabic,
                    quantity: qty,
                    onDelta: (delta) => context
                        .read<CheckoutCubit>()
                        .updateExtraQuantity(extra, delta),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacingTokens.s12),
          ],
        );
      },
    );
  }
}

class _InlineExtraCard extends StatelessWidget {
  final ExtraModel extra;
  final bool isArabic;
  final int quantity;
  final ValueChanged<int> onDelta;

  const _InlineExtraCard({
    required this.extra,
    required this.isArabic,
    required this.quantity,
    required this.onDelta,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final selected = quantity > 0;
    final name = isArabic && extra.nameAr.isNotEmpty
        ? extra.nameAr
        : extra.name;

    return SizedBox(
      width: AppComponentTokens.checkoutExtraCardWidth,
      child: PlaySpotSurfaceCard(
        padding: const EdgeInsets.all(AppSpacingTokens.s12),
        selected: selected,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            AppText(
              text: name,
              variant: AppTextVariant.label,
              color: tokens.ink,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  child: PriceWidget(
                    price: extra.price,
                    size: KazmoMoneySize.compact,
                    color: tokens.accentText,
                  ),
                ),
                const SizedBox(width: AppSpacingTokens.s4),
                if (!selected)
                  InkWell(
                    borderRadius: AppRadiusTokens.pillBorderRadius,
                    onTap: () => onDelta(1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacingTokens.s8,
                        vertical: AppSpacingTokens.s4,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.accentSoft,
                        borderRadius: AppRadiusTokens.pillBorderRadius,
                        border: Border.all(color: tokens.accentBorder),
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        size: 16,
                        color: tokens.accent,
                      ),
                    ),
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      color: tokens.accentSoft,
                      borderRadius: AppRadiusTokens.pillBorderRadius,
                      border: Border.all(color: tokens.accentBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          borderRadius: AppRadiusTokens.pillBorderRadius,
                          onTap: () => onDelta(-1),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacingTokens.s4),
                            child: Icon(
                              Icons.remove_rounded,
                              size: 14,
                              color: tokens.accent,
                            ),
                          ),
                        ),
                        AppText(
                          text: '$quantity',
                          variant: AppTextVariant.caption,
                          fontWeight: FontWeight.w700,
                          color: tokens.ink,
                        ),
                        InkWell(
                          borderRadius: AppRadiusTokens.pillBorderRadius,
                          onTap: () => onDelta(1),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacingTokens.s4),
                            child: Icon(
                              Icons.add_rounded,
                              size: 14,
                              color: tokens.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
