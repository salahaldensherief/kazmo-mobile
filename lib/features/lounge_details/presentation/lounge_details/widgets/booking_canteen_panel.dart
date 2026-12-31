import 'package:kazmo/features/lounge_details/presentation/widgets/room_extras_scope.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_typography_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/play_spot_theme.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_style_config.dart';
import 'package:kazmo/art_core/widgets/images/app_images.dart';
import 'package:kazmo/features/lounge_details/data/models/extra_model.dart';
import 'package:kazmo/art_core/widgets/canteen/canteen_category_bar.dart';

import '../lounge_details_cubit.dart';
import '../lounge_details_state.dart';

/// Inline extras editor. When [onContinue] is provided (automatic upsell step),
/// the player can add items or skip and proceed directly to booking in one tap.
class BookingCanteenPanel extends StatefulWidget {
  const BookingCanteenPanel({
    super.key,
    required this.onClose,
    this.onContinue,
    this.titleOverride,
  });

  final ValueChanged<bool> onClose;
  final VoidCallback? onContinue;
  final String? titleOverride;

  @override
  State<BookingCanteenPanel> createState() => _BookingCanteenPanelState();
}

class _BookingCanteenPanelState extends State<BookingCanteenPanel> {
  String selectedCategory = 'all';

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    final room = RoomExtrasScope.of(context);
    return Material(
      color: colors.canvas,
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
              buildWhen: (a, b) =>
                  a.extras != b.extras ||
                  a.extrasFor(room?.id) != b.extrasFor(room?.id),
              builder: (context, state) {
                final items = state.extras
                    .where((item) => item.isAvailable)
                    .toList();
                String normalizeCategory(String raw) {
                  final c = raw.trim().toLowerCase();
                  if (c == 'cold_drinks' || c == 'hot_drinks') return 'drinks';
                  return c;
                }

                final categories = items
                    .map((item) => normalizeCategory(item.category))
                    .toSet();
                final visibleItems = selectedCategory == 'all'
                    ? items
                    : items
                          .where(
                            (item) =>
                                normalizeCategory(item.category) ==
                                selectedCategory,
                          )
                          .toList();
                final count = items.fold<int>(
                  0,
                  (sum, item) =>
                      sum + (state.extrasFor(room?.id)[item.id] ?? 0),
                );
                final total = items.fold<double>(
                  0,
                  (sum, item) =>
                      sum +
                      item.price * (state.extrasFor(room?.id)[item.id] ?? 0),
                );
                final footer = _OfferFooter(
                  count: count,
                  total: total,
                  onClose: widget.onClose,
                  onContinue: widget.onContinue,
                );
                final scrollFooter =
                    MediaQuery.textScalerOf(
                          context,
                        ).scale(AppTypographyTokens.bodySize) >
                        AppTypographyTokens.headingSize ||
                    MediaQuery.sizeOf(context).height < 600;
                return Column(
                  children: [
                    Expanded(
                      child: CustomScrollView(
                        slivers: [
                          SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SizedBox(height: AppSpacingTokens.s12),
                                _OfferHeader(
                                  titleOverride: widget.titleOverride,
                                  onClose: () => widget.onClose(true),
                                ),
                                if (categories.length > 1) ...[
                                  const SizedBox(height: AppSpacingTokens.s16),
                                  CanteenCategoryBar(
                                    selectedCategory: selectedCategory,
                                    hasCombos: false,
                                    categories: categories,
                                    onSelectCategory: (value) => setState(
                                      () => selectedCategory = value,
                                    ),
                                  ),
                                ],
                                Padding(
                                  padding: const EdgeInsetsDirectional.fromSTEB(
                                    20,
                                    16,
                                    20,
                                    AppSpacingTokens.s12,
                                  ),
                                  child: Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: AppSpacingTokens.s8,
                                    runSpacing: AppSpacingTokens.s4,
                                    children: [
                                      AppText(
                                        text: AppStrings
                                            .bookingCanteenOfferSection
                                            .tr(),
                                        color: colors.ink,
                                        variant: AppTextVariant.subheading,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      AppText(
                                        text: AppStrings.canteenItemCount.tr(
                                          namedArgs: {
                                            'count': '${items.length}',
                                          },
                                        ),
                                        color: colors.inkSecondary,
                                        variant: AppTextVariant.caption,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              AppSpacingTokens.s16,
                              0,
                              AppSpacingTokens.s16,
                              AppSpacingTokens.s12,
                            ),
                            sliver: SliverList.separated(
                              itemCount: visibleItems.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: AppSpacingTokens.s8),
                              itemBuilder: (context, index) {
                                final item = visibleItems[index];
                                return _OfferItem(
                                  item: item,
                                  quantity:
                                      state.extrasFor(room?.id)[item.id] ?? 0,
                                );
                              },
                            ),
                          ),
                          if (scrollFooter) SliverToBoxAdapter(child: footer),
                        ],
                      ),
                    ),
                    if (!scrollFooter) footer,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _OfferHeader extends StatelessWidget {
  const _OfferHeader({required this.onClose, this.titleOverride});
  final VoidCallback onClose;
  final String? titleOverride;

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    final customTitle = titleOverride?.trim();
    final hasCustomTitle = customTitle != null && customTitle.isNotEmpty;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 8, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: BorderRadius.circular(12),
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
                  text: hasCustomTitle
                      ? customTitle
                      : AppStrings.bookingCanteenOfferTitle.tr(),
                  variant: hasCustomTitle
                      ? AppTextVariant.subheading
                      : AppTextVariant.heading,
                  fontWeight: FontWeight.w700,
                  color: colors.ink,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (!hasCustomTitle) ...[
                  const SizedBox(height: AppSpacingTokens.s4),
                  AppText(
                    text: AppStrings.bookingCanteenOfferSubtitle.tr(),
                    variant: AppTextVariant.caption,
                    color: colors.inkSecondary,
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: AppStrings.close.tr(),
            onPressed: onClose,
            constraints: const BoxConstraints(
              minWidth: AppComponentTokens.minHitTarget,
              minHeight: AppComponentTokens.minHitTarget,
            ),
            icon: Icon(Icons.close_rounded, color: colors.inkSecondary),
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
    final colors = PlaySpotColors.of(context);
    final name = context.locale.languageCode == 'ar'
        ? item.nameAr
        : item.nameEn;
    final fallback = Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        item.category == 'drinks'
            ? Icons.local_drink_outlined
            : Icons.restaurant_outlined,
        color: colors.accent,
      ),
    );
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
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
              MediaQuery.textScalerOf(
                    context,
                  ).scale(AppTypographyTokens.bodySize) >
                  19) {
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
    final colors = PlaySpotColors.of(context);

    if (quantity == 0) {
      return AppButton(
        content: ButtonContent(
          label: AppStrings.bookingCanteenOfferAddItem.tr(),
          icon: Icon(Icons.add_rounded, size: 16, color: colors.accent),
        ),
        buttonConfig: ButtonConfig(
          height: AppComponentTokens.buttonHeight,
          backgroundColor: colors.accentSoft,
          borderColor: colors.accent.withValues(alpha: 0.35),
          borderRadius: AppRadiusTokens.pill,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacingTokens.s16),
          textStyle: AppTypographyTokens.label(
            color: colors.accentText,
            isArabic: context.locale.languageCode == 'ar',
          ).copyWith(fontWeight: FontWeight.w700),
        ),
        behavior: ButtonBehavior.tap(
          onTap: () => RoomExtrasScope.adjust(context, item.id, 1),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: AppRadiusTokens.pillBorderRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: AppStrings.canteenRemoveItem.tr(),
            onPressed: () => RoomExtrasScope.adjust(context, item.id, -1),
            constraints: const BoxConstraints(
              minWidth: AppComponentTokens.minHitTarget,
              minHeight: AppComponentTokens.minHitTarget,
            ),
            icon: Icon(Icons.remove_rounded, color: colors.accent),
          ),
          AppText(
            text: '$quantity',
            variant: AppTextVariant.bodyStrong,
            color: colors.ink,
            fontWeight: FontWeight.w700,
          ),
          IconButton(
            tooltip: AppStrings.canteenAddItem.tr(),
            onPressed: quantity < 99
                ? () => RoomExtrasScope.adjust(context, item.id, 1)
                : null,
            constraints: const BoxConstraints(
              minWidth: AppComponentTokens.minHitTarget,
              minHeight: AppComponentTokens.minHitTarget,
            ),
            icon: Icon(Icons.add_rounded, color: colors.accent),
          ),
        ],
      ),
    );
  }
}

class _OfferFooter extends StatelessWidget {
  const _OfferFooter({
    required this.count,
    required this.total,
    required this.onClose,
    this.onContinue,
  });

  final ValueChanged<bool> onClose;
  final VoidCallback? onContinue;
  final int count;
  final double total;

  String _formatAmount(double value) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    final continueAction = onContinue;
    final isContinueMode = continueAction != null;
    final primaryLabel = isContinueMode
        ? (count > 0
              ? AppStrings.continueWithExtrasAmount.tr(
                  namedArgs: {
                    'amount': _formatAmount(total),
                    'currency': AppStrings.egpSymbol.tr(),
                  },
                )
              : AppStrings.skipAndContinueBooking.tr())
        : AppStrings.bookingCanteenOfferAdd.tr();
    final primaryEnabled = isContinueMode || count > 0;

    return Container(
      width: double.infinity,
      padding: EdgeInsetsDirectional.fromSTEB(
        20,
        12,
        20,
        math.max(MediaQuery.viewPaddingOf(context).bottom, 12),
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacingTokens.s8,
            runSpacing: AppSpacingTokens.s4,
            children: [
              AppText(
                variant: AppTextVariant.label,
                text: count == 0
                    ? AppStrings.bookingCanteenOfferNothingSelected.tr()
                    : AppStrings.canteenSelectedCount.tr(
                        namedArgs: {'count': '$count'},
                      ),
                color: colors.inkSecondary,
                fontWeight: FontWeight.w600,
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
              color: colors.inkSecondary,
              variant: AppTextVariant.overline,
            ),
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          AppButton(
            content: ButtonContent(
              label: primaryLabel,
              trailingIcon: isContinueMode
                  ? Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: colors.onAccent,
                    )
                  : null,
            ),
            behavior: ButtonBehavior.tap(
              isEnabled: primaryEnabled,
              onTap: isContinueMode
                  ? continueAction
                  : (count > 0 ? () => onClose(true) : null),
            ),
            buttonConfig: ButtonConfig(
              width: double.infinity,
              height: AppComponentTokens.buttonHeight,
              gradient: primaryEnabled ? colors.primaryGradient : null,
              backgroundColor: colors.surfaceSubtle,
              borderRadius: AppRadiusTokens.pill,
              textStyle: AppTypographyTokens.body(
                color: primaryEnabled ? colors.onAccent : colors.inkMuted,
                isArabic: context.locale.languageCode == 'ar',
              ).copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (!isContinueMode || count > 0) ...[
            const SizedBox(height: AppSpacingTokens.s8),
            AppButton(
              content: ButtonContent(
                label: AppStrings.bookingCanteenOfferNoThanks.tr(),
              ),
              behavior: ButtonBehavior.tap(
                onTap: () {
                  if (isContinueMode) {
                    context.read<LoungeDetailsCubit>().clearSelectedExtras();
                  } else {
                    onClose(false);
                  }
                },
              ),
              buttonConfig: ButtonConfig(
                width: double.infinity,
                height: AppComponentTokens.buttonHeight,
                backgroundColor: colors.surfaceSubtle,
                borderColor: colors.border,
                borderRadius: AppRadiusTokens.pill,
                textStyle: AppTypographyTokens.label(
                  color: colors.inkSecondary,
                  isArabic: context.locale.languageCode == 'ar',
                ).copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
