import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_elevation_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../../../art_core/app_strings.dart';
import '../../../../../art_core/theme/app_color_tokens.dart';
import '../../../../../art_core/widgets/images/app_images.dart';
import '../../../../../art_core/widgets/text/app_text.dart';
import '../../../domain/entities/canteen_combo.dart';
import '../../../domain/entities/out_of_stock_item.dart';
import 'canteen_qty_stepper.dart';

class CanteenComboCard extends StatelessWidget {
  final CanteenCombo combo;
  final int qty;
  final OutOfStockItem? unavailableItem;
  final bool isArabic;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const CanteenComboCard({
    super.key,
    required this.combo,
    required this.qty,
    required this.unavailableItem,
    required this.isArabic,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final title = combo.getName(isArabic);
    final componentsSummary = combo.items
        .map((c) => "${c.quantity}x ${c.getName(isArabic)}")
        .join(" + ");
    final hasSavings = combo.savings > 0;
    final imageUrl = combo.imageUrl;
    final stockIssue = unavailableItem;

    return Container(
      margin: EdgeInsetsDirectional.only(bottom: AppSpacingTokens.s12),
      padding: EdgeInsetsDirectional.all(AppSpacingTokens.s16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
        border: Border.all(
          color: unavailableItem != null
              ? colors.danger
              : (qty > 0 ? colors.secondaryAccent : colors.border),
          width: qty > 0 ? 1.5 : 1.0,
        ),
        boxShadow: AppElevationTokens.shadowCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacingTokens.s8,
                  vertical: AppSpacingTokens.s4,
                ),
                decoration: BoxDecoration(
                  color: colors.warningSoft,
                  borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
                  border: Border.all(
                    color: colors.warning.withValues(alpha: 0.35),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.local_fire_department_rounded,
                      color: colors.warning,
                      size: AppComponentTokens.extent11,
                    ),
                    const SizedBox(width: AppSpacingTokens.s4),
                    OpticalRowLabel(
                      child: AppText(
                        text: AppStrings.canteenComboBadge.tr(),
                        variant: AppTextVariant.overline,
                        fontWeight: FontWeight.bold,
                        color: colors.warning,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasSavings) ...[
                const SizedBox(width: AppSpacingTokens.s8),
                Container(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacingTokens.s8,
                    vertical: AppSpacingTokens.s4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.successSoft,
                    borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
                    border: Border.all(
                      color: colors.success.withValues(alpha: 0.35),
                      width: 0.8,
                    ),
                  ),
                  child: AppText(
                    text:
                        "${AppStrings.saveAmount.tr(args: [combo.savings.toStringAsFixed(0)])} ${AppStrings.egpSymbol.tr()}",
                    variant: AppTextVariant.overline,
                    fontWeight: FontWeight.bold,
                    color: colors.success,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (imageUrl != null && imageUrl.isNotEmpty) ...[
                AppImage(
                  urlImg: imageUrl,
                  width: AppComponentTokens.extent58,
                  height: AppComponentTokens.extent58,
                  fit: BoxFit.cover,
                  borderRadius: AppComponentTokens.extent12,
                ),
                const SizedBox(width: AppSpacingTokens.s12),
              ] else ...[
                Container(
                  width: AppComponentTokens.extent58,
                  height: AppComponentTokens.extent58,
                  decoration: BoxDecoration(
                    color: colors.secondaryAccentSoft,
                    borderRadius: BorderRadius.circular(
                      AppRadiusTokens.control,
                    ),
                    border: Border.all(
                      color: colors.secondaryAccent.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Icon(
                    Icons.fastfood_rounded,
                    color: colors.secondaryAccent,
                    size: AppComponentTokens.extent26,
                  ),
                ),
                const SizedBox(width: AppSpacingTokens.s12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: title,
                      variant: AppTextVariant.body,
                      fontWeight: FontWeight.bold,
                      color: colors.ink,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (componentsSummary.isNotEmpty) ...[
                      const SizedBox(height: AppSpacingTokens.s4),
                      AppText(
                        text: componentsSummary,
                        variant: AppTextVariant.caption,
                        color: colors.ink2,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: AppSpacingTokens.s4),
                  ],
                ),
              ),
              CanteenQtyStepper(
                qty: qty,
                accentColor: colors.secondaryAccent,
                onAdd:
                    combo.isAvailable &&
                        (stockIssue == null || qty < stockIssue.available)
                    ? onAdd
                    : null,
                onRemove: onRemove,
              ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          Wrap(
            spacing: AppSpacingTokens.s8,
            runSpacing: AppSpacingTokens.s4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppText(
                text:
                    "${combo.price.toStringAsFixed(2)} ${AppStrings.egpSymbol.tr()}",
                variant: AppTextVariant.body,
                fontWeight: FontWeight.bold,
                color: colors.accentText,
              ),
              if (combo.separateItemsPrice > combo.price)
                AppText(
                  text:
                      "${combo.separateItemsPrice.toStringAsFixed(2)} ${AppStrings.egpSymbol.tr()}",
                  style: AppTypographyTokens.caption().copyWith(
                    color: colors.inkMuted,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
            ],
          ),
          if (!combo.isAvailable || unavailableItem != null) ...[
            const SizedBox(height: AppSpacingTokens.s8),
            Container(
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacingTokens.s8,
                vertical: AppSpacingTokens.s4,
              ),
              decoration: BoxDecoration(
                color: colors.dangerSoft,
                borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
              ),
              child: AppText(
                text: !combo.isAvailable || stockIssue == null
                    ? AppStrings.canteenItemUnavailable.tr()
                    : AppStrings.remainingQuantity.tr(
                        args: [stockIssue.available.toString()],
                      ),
                variant: AppTextVariant.overline,
                fontWeight: FontWeight.bold,
                color: colors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
