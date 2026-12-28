import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:kazmo/art_core/widgets/images/app_images.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/features/lounge_details/data/models/extra_model.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/lounge_details_cubit.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/lounge_details_state.dart';

/// Compact inline extras picker with category filtering, horizontal peek tiles,
/// 1-tap add / stepper controls, and an optional full-menu link.
class LoungeInlineExtrasCarousel extends StatefulWidget {
  final VoidCallback? onViewAll;

  const LoungeInlineExtrasCarousel({super.key, this.onViewAll});

  @override
  State<LoungeInlineExtrasCarousel> createState() =>
      _LoungeInlineExtrasCarouselState();
}

class _LoungeInlineExtrasCarouselState
    extends State<LoungeInlineExtrasCarousel> {
  String _selectedCategory = 'all';

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
      buildWhen: (previous, current) =>
          previous.extras != current.extras ||
          previous.selectedExtras != current.selectedExtras,
      builder: (context, state) {
        final items = state.extras.where((item) => item.isAvailable).toList();
        if (items.isEmpty) {
          return const SizedBox.shrink();
        }

        final tokens = AppColorTokens.of(context);
        String normalizeCategory(String raw) {
          final c = raw.trim().toLowerCase();
          if (c == 'cold_drinks' || c == 'hot_drinks') return 'drinks';
          return c;
        }

        final categories = items
            .map((item) => normalizeCategory(item.category))
            .where((cat) => cat.isNotEmpty)
            .toSet()
            .toList(growable: false);
        final activeCategory =
            _selectedCategory == 'all' || categories.contains(_selectedCategory)
            ? _selectedCategory
            : 'all';
        final visibleItems = activeCategory == 'all'
            ? items
            : items
                  .where(
                    (item) =>
                        normalizeCategory(item.category) == activeCategory,
                  )
                  .toList(growable: false);
        final selectedCount = items.fold<int>(
          0,
          (sum, item) => sum + (state.selectedExtras[item.id] ?? 0),
        );
        final selectedTotal = items.fold<double>(
          0,
          (sum, item) =>
              sum + item.price * (state.selectedExtras[item.id] ?? 0),
        );
        final textScale = (MediaQuery.textScalerOf(context).scale(14) / 14)
            .clamp(1.0, 1.6);
        final tileHeight =
            AppComponentTokens.inlineExtrasCarouselHeight *
            math.max(1.0, textScale * 0.95);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ExtrasHeader(
              selectedCount: selectedCount,
              selectedTotal: selectedTotal,
              showViewAll: widget.onViewAll != null && items.length > 3,
              onViewAll: widget.onViewAll,
              onClear: selectedCount > 0
                  ? () =>
                        context.read<LoungeDetailsCubit>().clearSelectedExtras()
                  : null,
              tokens: tokens,
            ),
            if (categories.length > 1) ...[
              const SizedBox(height: AppSpacingTokens.s8),
              _InlineCategoryPills(
                categories: categories,
                selectedCategory: activeCategory,
                onSelect: (category) =>
                    setState(() => _selectedCategory = category),
              ),
            ],
            const SizedBox(height: AppSpacingTokens.s12),
            SizedBox(
              height: tileHeight,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: visibleItems.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacingTokens.s12),
                itemBuilder: (context, index) {
                  final item = visibleItems[index];
                  final quantity = state.selectedExtras[item.id] ?? 0;
                  return _CompactExtraTile(item: item, quantity: quantity);
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ExtrasHeader extends StatelessWidget {
  final int selectedCount;
  final double selectedTotal;
  final bool showViewAll;
  final VoidCallback? onViewAll;
  final VoidCallback? onClear;
  final AppColorTokens tokens;

  const _ExtrasHeader({
    required this.selectedCount,
    required this.selectedTotal,
    required this.showViewAll,
    required this.onViewAll,
    required this.onClear,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final formattedTotal = selectedTotal == selectedTotal.roundToDouble()
        ? selectedTotal.toInt().toString()
        : selectedTotal.toStringAsFixed(2);
    final statusBadge = selectedCount > 0
        ? Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacingTokens.s8,
              vertical: AppSpacingTokens.s4,
            ),
            decoration: BoxDecoration(
              color: tokens.accentSoft,
              borderRadius: AppRadiusTokens.pillBorderRadius,
              border: Border.all(color: tokens.accentBorder),
            ),
            child: AppText(
              text:
                  '+$formattedTotal ${AppStrings.egpSymbol.tr()} ($selectedCount)',
              variant: AppTextVariant.overline,
              fontWeight: FontWeight.w700,
              color: tokens.accentText,
              maxLines: 1,
            ),
          )
        : Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacingTokens.s8,
              vertical: AppSpacingTokens.s4,
            ),
            decoration: BoxDecoration(
              color: tokens.surface2,
              borderRadius: AppRadiusTokens.pillBorderRadius,
              border: Border.all(color: tokens.border),
            ),
            child: AppText(
              text: AppStrings.checkoutOptional.tr(),
              variant: AppTextVariant.overline,
              fontWeight: FontWeight.w600,
              color: tokens.ink2,
              maxLines: 1,
            ),
          );

    final clearAction = onClear != null
        ? AppButton(
            variant: AppButtonVariant.ghost,
            size: AppButtonSize.compact,
            content: ButtonContent(label: AppStrings.remove.tr()),
            behavior: ButtonBehavior.tap(onTap: onClear),
          )
        : null;
    final viewAllAction = showViewAll && onViewAll != null
        ? AppButton(
            variant: AppButtonVariant.ghost,
            size: AppButtonSize.compact,
            content: ButtonContent(label: AppStrings.inlineExtrasViewAll.tr()),
            behavior: ButtonBehavior.tap(onTap: onViewAll),
          )
        : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final stackActions = constraints.maxWidth < 330 || textScale > 1.25;
        final title = AppText(
          text: AppStrings.inlineExtrasTitle.tr(),
          variant: AppTextVariant.subheading,
          fontWeight: FontWeight.w700,
          color: tokens.ink,
          maxLines: stackActions ? 2 : 1,
          overflow: TextOverflow.ellipsis,
        );

        if (stackActions) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              title,
              const SizedBox(height: AppSpacingTokens.s4),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacingTokens.s8,
                runSpacing: AppSpacingTokens.s4,
                children: [statusBadge, ?clearAction, ?viewAllAction],
              ),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(child: title),
                  const SizedBox(width: AppSpacingTokens.s8),
                  statusBadge,
                ],
              ),
            ),
            if (clearAction != null) ...[
              const SizedBox(width: AppSpacingTokens.s4),
              clearAction,
            ] else if (viewAllAction != null) ...[
              const SizedBox(width: AppSpacingTokens.s4),
              viewAllAction,
            ],
          ],
        );
      },
    );
  }
}

class _InlineCategoryPills extends StatelessWidget {
  final List<String> categories;
  final String selectedCategory;
  final ValueChanged<String> onSelect;

  const _InlineCategoryPills({
    required this.categories,
    required this.selectedCategory,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          PlaySpotFilterPill(
            label: AppStrings.all.tr(),
            selected: selectedCategory == 'all',
            onTap: () => onSelect('all'),
          ),
          for (final category in categories) ...[
            const SizedBox(width: AppSpacingTokens.s8),
            PlaySpotFilterPill(
              label: _labelFor(category),
              selected: selectedCategory == category,
              onTap: () => onSelect(category),
            ),
          ],
        ],
      ),
    );
  }

  String _labelFor(String category) {
    return switch (category) {
      'drinks' || 'cold_drinks' || 'hot_drinks' => AppStrings.drinks.tr(),
      'snacks' => AppStrings.snacks.tr(),
      'food' => AppStrings.food.tr(),
      'desserts' => AppStrings.desserts.tr(),
      _ => AppStrings.canteenOtherCategory.tr(),
    };
  }
}

class _CompactExtraTile extends StatelessWidget {
  final ExtraModel item;
  final int quantity;

  const _CompactExtraTile({required this.item, required this.quantity});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isArabic = context.locale.languageCode == 'ar';
    final name = isArabic ? item.nameAr : item.nameEn;
    final priceLabel = _formatPrice(item.price);
    final isSelected = quantity > 0;

    return Container(
      width: AppComponentTokens.inlineExtrasCardWidth,
      padding: const EdgeInsets.all(AppSpacingTokens.s8),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: AppRadiusTokens.cardBorderRadius,
        border: Border.all(
          color: isSelected ? tokens.accent : tokens.border,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _CompactThumb(item: item, isSelected: isSelected, tokens: tokens),
          const SizedBox(width: AppSpacingTokens.s12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: name,
                  variant: AppTextVariant.label,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                AppText(
                  text: '$priceLabel ${AppStrings.egpSymbol.tr()}',
                  variant: AppTextVariant.caption,
                  fontWeight: FontWeight.w700,
                  color: tokens.accentText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          _TileControl(item: item, quantity: quantity),
        ],
      ),
    );
  }

  String _formatPrice(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2);
  }
}

class _CompactThumb extends StatelessWidget {
  final ExtraModel item;
  final bool isSelected;
  final AppColorTokens tokens;

  const _CompactThumb({
    required this.item,
    required this.isSelected,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: AppComponentTokens.inlineExtrasImageHeight,
      height: AppComponentTokens.inlineExtrasImageHeight,
      decoration: BoxDecoration(
        color: isSelected ? tokens.accentSoft : tokens.surface2,
        borderRadius: AppRadiusTokens.controlBorderRadius,
        border: Border.all(
          color: isSelected ? tokens.accentBorder : tokens.border,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        _iconForCategory(item.category),
        size: 22,
        color: isSelected ? tokens.accent : tokens.ink2,
      ),
    );

    if (item.imageUrl case final imageUrl?) {
      return AppImage(
        urlImg: imageUrl,
        width: AppComponentTokens.inlineExtrasImageHeight,
        height: AppComponentTokens.inlineExtrasImageHeight,
        fit: BoxFit.cover,
        borderRadius: AppRadiusTokens.control,
        errorWidget: fallback,
      );
    }
    return fallback;
  }

  IconData _iconForCategory(String category) {
    return switch (category) {
      'drinks' || 'cold_drinks' || 'hot_drinks' => Icons.local_cafe_outlined,
      'snacks' => Icons.cookie_outlined,
      'food' => Icons.fastfood_outlined,
      'desserts' => Icons.cake_outlined,
      _ => Icons.restaurant_outlined,
    };
  }
}

class _TileControl extends StatelessWidget {
  final ExtraModel item;
  final int quantity;

  const _TileControl({required this.item, required this.quantity});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final cubit = context.read<LoungeDetailsCubit>();

    if (quantity == 0) {
      return Semantics(
        button: true,
        label: AppStrings.bookingCanteenOfferAddItem.tr(),
        child: InkWell(
          onTap: () => cubit.updateExtraQuantity(item.id, 1),
          borderRadius: AppRadiusTokens.controlBorderRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppComponentTokens.minHitTarget,
              minHeight: AppComponentTokens.minHitTarget,
            ),
            child: Center(
              child: Container(
                width: AppComponentTokens.buttonCompactHeight,
                height: AppComponentTokens.buttonCompactHeight,
                decoration: BoxDecoration(
                  color: tokens.accentSoft,
                  borderRadius: AppRadiusTokens.controlBorderRadius,
                  border: Border.all(color: tokens.accentBorder),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.add_rounded,
                  size: 20,
                  color: tokens.accentText,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: tokens.accentSoft,
        borderRadius: AppRadiusTokens.pillBorderRadius,
        border: Border.all(color: tokens.accentBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(
            tooltip: AppStrings.canteenRemoveItem.tr(),
            icon: Icons.remove_rounded,
            color: tokens.accentText,
            onPressed: () => cubit.updateExtraQuantity(item.id, -1),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacingTokens.s4,
            ),
            child: AppText(
              text: '$quantity',
              variant: AppTextVariant.label,
              fontWeight: FontWeight.w700,
              color: tokens.ink,
              maxLines: 1,
            ),
          ),
          _StepperButton(
            tooltip: AppStrings.canteenAddItem.tr(),
            icon: Icons.add_rounded,
            color: tokens.accentText,
            onPressed: quantity < 99
                ? () => cubit.updateExtraQuantity(item.id, 1)
                : null,
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;

  const _StepperButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppComponentTokens.chipHeight,
      height: AppComponentTokens.buttonCompactHeight,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        icon: Icon(icon, size: 16, color: color),
      ),
    );
  }
}
