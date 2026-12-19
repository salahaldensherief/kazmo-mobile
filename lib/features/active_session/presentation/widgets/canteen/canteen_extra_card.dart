import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_elevation_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../../../art_core/app_strings.dart';
import '../../../../../art_core/theme/app_color_tokens.dart';
import '../../../../../art_core/widgets/images/app_images.dart';
import '../../../../../art_core/widgets/text/app_text.dart';
import '../../../../lounge_details/data/models/extra_model.dart';
import '../../../domain/entities/out_of_stock_item.dart';
import 'canteen_qty_stepper.dart';

class CanteenExtraCard extends StatelessWidget {
  final ExtraModel item;
  final int qty;
  final OutOfStockItem? unavailableItem;
  final bool isArabic;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const CanteenExtraCard({
    super.key,
    required this.item,
    required this.qty,
    required this.unavailableItem,
    required this.isArabic,
    required this.onAdd,
    required this.onRemove,
  });

  IconData _getCategoryIcon(String cat) {
    switch (cat.toLowerCase()) {
      case 'drinks':
        return Icons.local_drink_rounded;
      case 'food':
        return Icons.fastfood_rounded;
      case 'snacks':
        return Icons.cookie_outlined;
      case 'desserts':
        return Icons.icecream_outlined;
      default:
        return Icons.restaurant_rounded;
    }
  }

  String _getTranslatedCategory(String cat) {
    switch (cat.toLowerCase()) {
      case 'drinks':
        return AppStrings.drinks.tr();
      case 'food':
        return AppStrings.food.tr();
      case 'snacks':
        return AppStrings.snacks.tr();
      default:
        return cat;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final displayName = isArabic
        ? (item.nameAr.isNotEmpty ? item.nameAr : item.name)
        : (item.nameEn.isNotEmpty ? item.nameEn : item.name);
    final icon = item.icon?.trim();
    final stockIssue = unavailableItem;

    return Container(
      margin: EdgeInsetsDirectional.only(bottom: AppSpacingTokens.s8),
      padding: EdgeInsetsDirectional.all(AppSpacingTokens.s12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
        border: Border.all(
          color: unavailableItem != null
              ? colors.danger
              : (qty > 0 ? colors.accent : colors.border),
          width: qty > 0 ? 1.5 : 1.0,
        ),
        boxShadow: AppElevationTokens.shadowCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null && icon.isNotEmpty) ...[
                AppImage(
                  urlImg: icon,
                  width: AppComponentTokens.extent48,
                  height: AppComponentTokens.extent48,
                  fit: BoxFit.cover,
                  borderRadius: AppComponentTokens.extent12,
                ),
                const SizedBox(width: AppSpacingTokens.s12),
              ] else ...[
                Container(
                  width: AppComponentTokens.extent48,
                  height: AppComponentTokens.extent48,
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(
                      AppRadiusTokens.control,
                    ),
                    border: Border.all(
                      color: colors.accent.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Icon(
                    _getCategoryIcon(item.category),
                    color: colors.accent,
                    size: AppComponentTokens.extent22,
                  ),
                ),
                const SizedBox(width: AppSpacingTokens.s12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: displayName,
                      variant: AppTextVariant.body,
                      fontWeight: FontWeight.bold,
                      color: colors.ink,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacingTokens.s4),
                  ],
                ),
              ),
              CanteenQtyStepper(
                qty: qty,
                accentColor: colors.accent,
                onAdd:
                    item.isAvailable &&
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
                    "${item.price.toStringAsFixed(2)} ${AppStrings.egpSymbol.tr()}",
                variant: AppTextVariant.label,
                fontWeight: FontWeight.bold,
                color: colors.accentText,
              ),
              if (item.category.isNotEmpty)
                Container(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacingTokens.s8,
                    vertical: AppSpacingTokens.s4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
                  ),
                  child: AppText(
                    text: _getTranslatedCategory(item.category),
                    variant: AppTextVariant.overline,
                    color: colors.ink2,
                  ),
                ),
            ],
          ),
          if (!item.isAvailable || unavailableItem != null) ...[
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
                text: !item.isAvailable || stockIssue == null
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
