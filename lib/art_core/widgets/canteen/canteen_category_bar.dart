import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../app_strings.dart';
import '../../theme/play_spot_theme.dart';
import '../text/app_text.dart';

class CanteenCategoryBar extends StatelessWidget {
  final String selectedCategory;
  final bool hasCombos;
  final Set<String> categories;
  final ValueChanged<String> onSelectCategory;

  const CanteenCategoryBar({
    super.key,
    required this.selectedCategory,
    required this.hasCombos,
    required this.categories,
    required this.onSelectCategory,
  });

  IconData _getCategoryIcon(String cat) {
    switch (cat.toLowerCase()) {
      case 'drinks':
      case 'cold_drinks':
        return Icons.local_drink_rounded;
      case 'hot_drinks':
        return Icons.local_cafe_rounded;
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
      case 'cold_drinks':
        return 'cold_drinks'.tr();
      case 'hot_drinks':
        return 'hot_drinks'.tr();
      case 'food':
        return AppStrings.food.tr();
      case 'snacks':
        return AppStrings.snacks.tr();
      case 'desserts':
        return AppStrings.desserts.tr();
      case 'other':
        return AppStrings.canteenOtherCategory.tr();
      default:
        return cat;
    }
  }

  Widget _buildPill(
    PlaySpotColors colors, {
    required String id,
    required String label,
    required IconData icon,
    required bool isSelected,
    Color? accentColor,
  }) {
    final activeColor = accentColor ?? colors.accent;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => onSelectCategory(id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: const BoxConstraints(minHeight: 48),
          padding: EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacingTokens.s12,
            vertical: AppSpacingTokens.s8,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? activeColor.withValues(alpha: 0.14)
                : colors.surfaceSubtle,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isSelected ? activeColor : colors.border,
              width: isSelected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: isSelected ? activeColor : colors.inkSecondary,
              ),
              const SizedBox(width: AppSpacingTokens.s4),
              AppText(
                text: label,
                variant: AppTextVariant.caption,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? activeColor : colors.inkSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacingTokens.s16,
        ),
        children: [
          _buildPill(
            colors,
            id: 'all',
            label: AppStrings.all.tr(),
            icon: Icons.grid_view_rounded,
            isSelected: selectedCategory == 'all',
          ),
          if (hasCombos) ...[
            const SizedBox(width: AppSpacingTokens.s8),
            _buildPill(
              colors,
              id: 'combos',
              label: AppStrings.combosAndOffers.tr(),
              icon: Icons.local_fire_department_rounded,
              isSelected: selectedCategory == 'combos',
              accentColor: colors.warning,
            ),
          ],
          ...categories.map((cat) {
            return Padding(
              padding: EdgeInsetsDirectional.only(start: AppSpacingTokens.s8),
              child: _buildPill(
                colors,
                id: cat,
                label: _getTranslatedCategory(cat),
                icon: _getCategoryIcon(cat),
                isSelected: selectedCategory == cat,
              ),
            );
          }),
        ],
      ),
    );
  }
}
