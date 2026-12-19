import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_style_config.dart';
import 'package:playspot/art_core/widgets/images/app_images.dart';
import 'package:playspot/features/lounge_details/data/models/extra_model.dart';
import 'package:playspot/art_core/widgets/canteen/canteen_category_bar.dart';

import '../lounge_details_cubit.dart';
import '../lounge_details_state.dart';

/// True adds the selected items, false continues without them, null cancels.
class BookingCanteenOfferDialog extends StatefulWidget {
  const BookingCanteenOfferDialog({super.key});

  @override
  State<BookingCanteenOfferDialog> createState() =>
      _BookingCanteenOfferDialogState();
}

class _BookingCanteenOfferDialogState extends State<BookingCanteenOfferDialog> {
  String selectedCategory = 'all';

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Container(
      height: math.min(MediaQuery.sizeOf(context).height * .88, 720),
      constraints: const BoxConstraints(maxWidth: 600),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.canvas,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadiusTokens.heroBottom),
        ),
      ),
      child: BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
        buildWhen: (a, b) =>
            a.extras != b.extras || a.selectedExtras != b.selectedExtras,
        builder: (context, state) {
          final items = state.extras.where((item) => item.isAvailable).toList();
          final categories = items.map((item) => item.category).toSet();
          final visibleItems = selectedCategory == 'all'
              ? items
              : items
                    .where((item) => item.category == selectedCategory)
                    .toList();
          final count = items.fold<int>(
            0,
            (sum, item) => sum + (state.selectedExtras[item.id] ?? 0),
          );
          final total = items.fold<double>(
            0,
            (sum, item) =>
                sum + item.price * (state.selectedExtras[item.id] ?? 0),
          );
          return Column(
            children: [
              const SizedBox(height: AppSpacingTokens.s8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.borderStrong,
                  borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
                ),
              ),
              const SizedBox(height: AppSpacingTokens.s8),
              const _OfferHeader(),
              if (categories.length > 1) ...[
                const SizedBox(height: AppSpacingTokens.s16),
                CanteenCategoryBar(
                  selectedCategory: selectedCategory,
                  hasCombos: false,
                  categories: categories,
                  onSelectCategory: (value) =>
                      setState(() => selectedCategory = value),
                ),
              ],
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacingTokens.s20,
                  AppSpacingTokens.s16,
                  AppSpacingTokens.s20,
                  AppSpacingTokens.s12,
                ),
                child: AppBaselineRow(
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Expanded(
                      child: AppText(
                        text: AppStrings.bookingCanteenOfferSection.tr(),
                        color: colors.ink,
                        variant: AppTextVariant.subheading,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    AppText(
                      text: AppStrings.canteenItemCount.tr(
                        namedArgs: {'count': '${items.length}'},
                      ),
                      color: colors.ink2,
                      variant: AppTextVariant.caption,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacingTokens.s16,
                    0,
                    AppSpacingTokens.s16,
                    AppSpacingTokens.s12,
                  ),
                  itemCount: visibleItems.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacingTokens.s8),
                  itemBuilder: (context, index) => _OfferItem(
                    item: visibleItems[index],
                    quantity: state.selectedExtras[visibleItems[index].id] ?? 0,
                  ),
                ),
              ),
              _OfferFooter(count: count, total: total),
            ],
          );
        },
      ),
    );
  }
}

class _OfferHeader extends StatelessWidget {
  const _OfferHeader();

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s4,
        AppSpacingTokens.s8,
        AppSpacingTokens.s8,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: BorderRadius.circular(AppRadiusTokens.control),
            ),
            child: Icon(
              Icons.local_cafe_outlined,
              color: colors.accent,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: AppStrings.bookingCanteenOfferTitle.tr(),
                  variant: AppTextVariant.heading,
                  fontWeight: FontWeight.w700,
                  color: colors.ink,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                AppText(
                  text: AppStrings.bookingCanteenOfferSubtitle.tr(),
                  variant: AppTextVariant.caption,
                  color: colors.ink2,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: AppStrings.close.tr(),
            onPressed: () => Navigator.of(context).pop(),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(Icons.close_rounded, color: colors.ink2),
          ),
        ],
      ),
    );
  }
}

class _OfferItem extends StatelessWidget {
  const _OfferItem({required this.item, required this.quantity});

  final ExtraModel item;
  final int quantity;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final name = context.locale.languageCode == 'ar'
        ? item.nameAr
        : item.nameEn;
    final fallback = Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(AppRadiusTokens.control),
      ),
      child: Icon(
        item.category == 'drinks'
            ? Icons.local_drink_outlined
            : Icons.restaurant_outlined,
        color: colors.accent,
      ),
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacingTokens.s12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadiusTokens.card),
        border: Border.all(
          color: quantity > 0 ? colors.accent : colors.border,
          width: quantity > 0 ? 1.5 : 1,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final details = Row(
            children: [
              if (item.imageUrl case final imageUrl?)
                AppImage(
                  urlImg: imageUrl,
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                  borderRadius: 12,
                  errorWidget: fallback,
                )
              else
                fallback,
              const SizedBox(width: AppSpacingTokens.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      color: colors.ink,
                      variant: AppTextVariant.body,
                      fontWeight: FontWeight.w700,
                    ),
                    const SizedBox(height: AppSpacingTokens.s4),
                    AppText(
                      text:
                          '${item.price.toStringAsFixed(2)} ${AppStrings.egpSymbol.tr()}',
                      color: colors.accentText,
                      variant: AppTextVariant.body,
                      fontWeight: FontWeight.w700,
                    ),
                  ],
                ),
              ),
            ],
          );
          final selector = _QuantityControl(item: item, quantity: quantity);
          if (constraints.maxWidth < 350 ||
              MediaQuery.textScalerOf(context).scale(14) > 19) {
            return Column(
              children: [
                details,
                const SizedBox(height: AppSpacingTokens.s8),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: selector,
                ),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: details),
              selector,
            ],
          );
        },
      ),
    );
  }
}

class _QuantityControl extends StatelessWidget {
  const _QuantityControl({required this.item, required this.quantity});

  final ExtraModel item;
  final int quantity;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final cubit = context.read<LoungeDetailsCubit>();
    if (quantity == 0) {
      return AppButton(
        content: ButtonContent(
          label: AppStrings.bookingCanteenOfferAddItem.tr(),
          icon: Icon(Icons.add_rounded, size: 16, color: colors.accent),
        ),
        buttonConfig: ButtonConfig(
          height: 44,
          backgroundColor: colors.accentSoft,
          borderColor: colors.accent.withValues(alpha: 0.35),
          borderRadius: 999,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacingTokens.s16),
          textStyle: AppTypographyTokens.label().copyWith(
            color: colors.accentText,

            fontWeight: FontWeight.w700,
          ),
        ),
        behavior: ButtonBehavior.tap(
          onTap: () => cubit.updateExtraQuantity(item.id, 1),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: AppStrings.canteenRemoveItem.tr(),
            onPressed: () => cubit.updateExtraQuantity(item.id, -1),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(Icons.remove_rounded, color: colors.accent),
          ),
          AppText(
            text: '$quantity',
            color: colors.ink,
            fontWeight: FontWeight.w700,
          ),
          IconButton(
            tooltip: AppStrings.canteenAddItem.tr(),
            onPressed: quantity < 99
                ? () => cubit.updateExtraQuantity(item.id, 1)
                : null,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(Icons.add_rounded, color: colors.accent),
          ),
        ],
      ),
    );
  }
}

class _OfferFooter extends StatelessWidget {
  const _OfferFooter({required this.count, required this.total});

  final int count;
  final double total;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s20,
        AppSpacingTokens.s12,
        AppSpacingTokens.s20,
        math.max(
          MediaQuery.viewPaddingOf(context).bottom,
          AppSpacingTokens.s12,
        ),
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppBaselineRow(
            mainAxisSize: MainAxisSize.max,
            children: [
              Expanded(
                child: AppText(
                  text: count == 0
                      ? AppStrings.bookingCanteenOfferNothingSelected.tr()
                      : AppStrings.canteenSelectedCount.tr(
                          namedArgs: {'count': '$count'},
                        ),
                  color: colors.ink2,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (count > 0)
                AppText(
                  text:
                      '${total.toStringAsFixed(2)} ${AppStrings.egpSymbol.tr()}',
                  color: colors.ink,
                  variant: AppTextVariant.subheading,
                  fontWeight: FontWeight.w700,
                ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppText(
              text: AppStrings.bookingCanteenOfferPriceNote.tr(),
              color: colors.ink2,
              variant: AppTextVariant.overline,
            ),
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          AppButton(
            content: ButtonContent(
              label: AppStrings.bookingCanteenOfferAdd.tr(),
            ),
            behavior: ButtonBehavior.tap(
              isEnabled: count > 0,
              onTap: count > 0 ? () => Navigator.of(context).pop(true) : null,
            ),
            buttonConfig: ButtonConfig(
              width: double.infinity,
              height: 48,
              gradient: count > 0 ? colors.primaryGradient : null,
              backgroundColor: colors.surfaceSubtle,
              borderRadius: 999,
              textStyle: AppTypographyTokens.body().copyWith(
                color: count > 0 ? colors.onAccent : colors.inkMuted,

                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          AppButton(
            content: ButtonContent(
              label: AppStrings.bookingCanteenOfferNoThanks.tr(),
            ),
            behavior: ButtonBehavior.tap(
              onTap: () => Navigator.of(context).pop(false),
            ),
            buttonConfig: ButtonConfig(
              width: double.infinity,
              height: 46,
              backgroundColor: colors.surfaceSubtle,
              borderColor: colors.border,
              borderRadius: 999,
              textStyle: AppTypographyTokens.label().copyWith(
                color: colors.ink2,

                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
