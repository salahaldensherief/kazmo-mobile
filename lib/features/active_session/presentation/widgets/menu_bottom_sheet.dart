import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../art_core/widgets/buttons/res/button_content.dart';
import '../../../../art_core/widgets/cards/play_spot_surface_card.dart';
import '../../../../art_core/widgets/chips/play_spot_filter_pill.dart';
import '../../../../art_core/widgets/controls/kazmo_stepper.dart';
import '../../../../art_core/widgets/feedback/kazmo_alert.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../../../art_core/widgets/text/price_widget.dart';
import '../../../../art_core/widgets/text_field/app_text_field.dart';
import '../../../lounge_details/data/models/extra_model.dart';
import '../../domain/entities/canteen_combo.dart';
import '../../domain/entities/order_item.dart';
import '../../domain/entities/out_of_stock_item.dart';
import '../active_session_cubit.dart';
import '../active_session_state.dart';

/// Canteen sheet: canteen rows with a stepper, stock-aware carts and one
/// `Add to order` action. Ordering still goes through the existing cubit RPC.
class MenuBottomSheet extends StatefulWidget {
  final ActiveSessionCubit cubit;

  const MenuBottomSheet({super.key, required this.cubit});

  @override
  State<MenuBottomSheet> createState() => _MenuBottomSheetState();
}

class _MenuBottomSheetState extends State<MenuBottomSheet> {
  final Map<String, int> _extraQuantities = {};
  final Map<String, int> _comboQuantities = {};
  String? _note;
  String _selectedCategory = 'all';

  @override
  void initState() {
    super.initState();
    final session = widget.cubit.state.session;
    if (session != null && session.loungeId.isNotEmpty) {
      widget.cubit.loadMenu(session.loungeId, forceRefresh: true);
    }
  }

  int _getExtraQty(String id) => _extraQuantities[id] ?? 0;
  int _getComboQty(String id) => _comboQuantities[id] ?? 0;

  ({Map<String, int> extras, Map<String, int> combos}) _effectiveCart(
    List<ExtraModel> extras,
    List<CanteenCombo> combos,
    List<OutOfStockItem> unavailable,
  ) {
    final remaining = <String, int>{
      for (final item in unavailable)
        item.id: item.available > 0 ? item.available : 0,
    };
    final selectedExtras = <String, int>{};
    final selectedCombos = <String, int>{};

    for (final item in extras) {
      if (!item.isAvailable) continue;
      final requested = _getExtraQty(item.id);
      if (requested <= 0) continue;
      final stock = remaining[item.id];
      final qty = stock != null && stock < requested ? stock : requested;
      if (qty <= 0) continue;
      selectedExtras[item.id] = qty;
      if (stock != null) remaining[item.id] = stock - qty;
    }

    for (final offer in combos) {
      if (!offer.isAvailable) continue;
      var qty = _getComboQty(offer.id);
      if (qty <= 0) continue;
      final offerStock = remaining[offer.id];
      if (offerStock != null && offerStock < qty) qty = offerStock;

      final requirements = <String, int>{};
      for (final component in offer.items) {
        if (component.quantity <= 0) continue;
        requirements.update(
          component.extraId,
          (current) => current + component.quantity,
          ifAbsent: () => component.quantity,
        );
      }
      for (final requirement in requirements.entries) {
        final stock = remaining[requirement.key];
        if (stock != null) {
          final capacity = stock ~/ requirement.value;
          if (capacity < qty) qty = capacity;
        }
      }
      if (qty <= 0) continue;
      selectedCombos[offer.id] = qty;
      if (offerStock != null) remaining[offer.id] = offerStock - qty;
      for (final requirement in requirements.entries) {
        final stock = remaining[requirement.key];
        if (stock != null) {
          remaining[requirement.key] = stock - qty * requirement.value;
        }
      }
    }

    return (extras: selectedExtras, combos: selectedCombos);
  }

  double _calculateTotal(
    List<ExtraModel> extras,
    List<CanteenCombo> combos,
    Map<String, int> extraQuantities,
    Map<String, int> comboQuantities,
  ) {
    var total = 0.0;
    extraQuantities.forEach((id, qty) {
      if (qty <= 0) return;
      for (final item in extras) {
        if (item.id == id && item.isAvailable) {
          total += item.price * qty;
          break;
        }
      }
    });
    comboQuantities.forEach((id, qty) {
      if (qty <= 0) return;
      for (final combo in combos) {
        if (combo.id == id && combo.isAvailable) {
          total += combo.price * qty;
          break;
        }
      }
    });
    return total;
  }

  int _totalItemCount(
    List<ExtraModel> extras,
    List<CanteenCombo> combos,
    Map<String, int> extraQuantities,
    Map<String, int> comboQuantities,
  ) {
    var count = 0;
    extraQuantities.forEach((id, qty) {
      if (extras.any((item) => item.id == id && item.isAvailable)) {
        count += qty;
      }
    });
    comboQuantities.forEach((id, qty) {
      if (combos.any((combo) => combo.id == id && combo.isAvailable)) {
        count += qty;
      }
    });
    return count;
  }

  OutOfStockItem? _findUnavailableExtra(
    List<OutOfStockItem> unavailable,
    String extraId,
  ) {
    for (final item in unavailable) {
      if (item.id == extraId) return item;
    }
    return null;
  }

  int _extraMax(ExtraModel item, List<OutOfStockItem> unavailable) {
    final stock = _findUnavailableExtra(unavailable, item.id);
    if (stock != null) return stock.available > 0 ? stock.available : 0;
    return 99;
  }

  int _comboMax(CanteenCombo combo, List<OutOfStockItem> unavailable) {
    var max = 99;
    for (final component in combo.items) {
      if (component.quantity <= 0) continue;
      final stock = _findUnavailableExtra(unavailable, component.extraId);
      if (stock == null) continue;
      final capacity = stock.available ~/ component.quantity;
      if (capacity < max) max = capacity;
    }
    return max;
  }

  void _placeOrder(
    List<ExtraModel> extras,
    List<CanteenCombo> combos,
    Map<String, int> extraQuantities,
    Map<String, int> comboQuantities,
  ) {
    final List<OrderItem> items = [];
    extraQuantities.forEach((id, qty) {
      if (qty <= 0) return;
      for (final item in extras) {
        if (item.id == id && item.isAvailable) {
          items.add(
            OrderItem(
              id: item.id,
              name: item.name,
              nameAr: item.nameAr,
              nameEn: item.nameEn,
              price: item.price,
              quantity: qty,
              note: _note,
              isCombo: false,
            ),
          );
          break;
        }
      }
    });

    comboQuantities.forEach((id, qty) {
      if (qty <= 0) return;
      for (final combo in combos) {
        if (combo.id == id && combo.isAvailable) {
          items.add(
            OrderItem(
              id: combo.id,
              name: combo.nameAr,
              nameAr: combo.nameAr,
              nameEn: combo.nameEn,
              price: combo.price,
              quantity: qty,
              note: _note,
              isCombo: true,
            ),
          );
          break;
        }
      }
    });

    if (items.isNotEmpty) widget.cubit.placeOrder(items);
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';

    return BlocConsumer<ActiveSessionCubit, ActiveSessionState>(
      bloc: widget.cubit,
      listenWhen: (previous, current) =>
          previous.orderStatus != current.orderStatus,
      listener: (context, state) {
        if (state.orderStatus == ActionStatus.success) {
          Navigator.of(context).pop();
        }
      },
      buildWhen: (previous, current) =>
          previous.menu != current.menu ||
          previous.combos != current.combos ||
          previous.unavailableItems != current.unavailableItems ||
          previous.orderStatus != current.orderStatus ||
          previous.session != current.session,
      builder: (context, state) {
        final extras = state.menu;
        final combos = state.combos;
        final unavailable = state.unavailableItems;
        final cart = _effectiveCart(extras, combos, unavailable);
        final total = _calculateTotal(extras, combos, cart.extras, cart.combos);
        final totalCount = _totalItemCount(
          extras,
          combos,
          cart.extras,
          cart.combos,
        );
        final isLoading = state.orderStatus == ActionStatus.loading;
        final session = state.session;

        final categories = <String>{};
        for (final extra in extras) {
          final category = _normalizeCategory(extra.category);
          if (category.isNotEmpty) categories.add(category);
        }
        final filteredExtras =
            _selectedCategory == 'all' || _selectedCategory == 'combos'
            ? extras
            : extras
                  .where(
                    (extra) =>
                        _normalizeCategory(extra.category) == _selectedCategory,
                  )
                  .toList();
        final showCombos =
            (_selectedCategory == 'all' || _selectedCategory == 'combos') &&
            combos.isNotEmpty;
        final showExtras =
            _selectedCategory != 'combos' && filteredExtras.isNotEmpty;

        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.78,
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacingTokens.s16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SheetHeader(
                  subtitle: session == null
                      ? null
                      : '${session.loungeName} \u00b7 ${session.roomName}',
                  onClose: () => Navigator.of(context).pop(),
                ),
                const SizedBox(height: AppSpacingTokens.s12),
                _CategoryBar(
                  categories: categories.toList(growable: false),
                  hasCombos: combos.isNotEmpty,
                  selected: _selectedCategory,
                  onSelected: (category) =>
                      setState(() => _selectedCategory = category),
                ),
                const SizedBox(height: AppSpacingTokens.s8),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsetsDirectional.only(
                      bottom: AppSpacingTokens.s12,
                    ),
                    children: [
                      if (unavailable.isNotEmpty) ...[
                        const SizedBox(height: AppSpacingTokens.s8),
                        KazmoAlert(
                          tone: KazmoAlertTone.warning,
                          icon: Icons.inventory_2_outlined,
                          body: AppStrings.canteenStockLimited.tr(),
                        ),
                      ],
                      if (showCombos) ...[
                        _SectionLabel(label: AppStrings.combos.tr()),
                        for (final combo in combos)
                          _MenuRow(
                            stepperKey: ValueKey('canteen-combo-${combo.id}'),
                            title: combo.getName(isArabic),
                            subtitle: _comboSubtitle(combo, isArabic),
                            imageUrl: combo.imageUrl,
                            category: 'combos',
                            price: combo.price,
                            originalAmount:
                                combo.separateItemsPrice > combo.price
                                ? combo.separateItemsPrice
                                : null,
                            quantity: cart.combos[combo.id] ?? 0,
                            enabled: combo.isAvailable,
                            unavailableLabel: combo.isAvailable
                                ? null
                                : AppStrings.canteenItemUnavailable.tr(),
                            max: _comboMax(combo, unavailable),
                            onChanged: (value) => setState(
                              () => _comboQuantities[combo.id] = value,
                            ),
                          ),
                      ],
                      if (showExtras) ...[
                        if (showCombos)
                          _SectionLabel(
                            label: _selectedCategory == 'all'
                                ? AppStrings.canteenMenu.tr()
                                : _categoryLabel(_selectedCategory),
                          ),
                        for (final item in filteredExtras)
                          _MenuRow(
                            stepperKey: ValueKey('canteen-extra-${item.id}'),
                            title: _extraName(item, isArabic),
                            subtitle: item.category.trim().isEmpty
                                ? null
                                : _categoryLabel(item.category),
                            imageUrl: item.imageUrl,
                            category: _normalizeCategory(item.category),
                            price: item.price,
                            quantity: cart.extras[item.id] ?? 0,
                            enabled: item.isAvailable,
                            unavailableLabel: _unavailableLabel(
                              item,
                              unavailable,
                            ),
                            max: _extraMax(item, unavailable),
                            onChanged: (value) => setState(
                              () => _extraQuantities[item.id] = value,
                            ),
                          ),
                      ],
                      if (!showCombos && !showExtras)
                        Padding(
                          padding: const EdgeInsetsDirectional.symmetric(
                            vertical: AppSpacingTokens.s24,
                          ),
                          child: AppText(
                            text: AppStrings.canteenMenuEmpty.tr(),
                            variant: AppTextVariant.body,
                            color: AppColorTokens.of(context).ink2,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      const SizedBox(height: AppSpacingTokens.s8),
                      AppTextField(
                        hint: AppStrings.orderNoteHint.tr(),
                        maxLines: 2,
                        onChanged: (value) => _note = value,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacingTokens.s8),
                _OrderFooter(
                  totalCount: totalCount,
                  total: total,
                  isOrdering: isLoading,
                  onOrder: () =>
                      _placeOrder(extras, combos, cart.extras, cart.combos),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _extraName(ExtraModel item, bool isArabic) {
    final localized = isArabic ? item.nameAr : item.nameEn;
    final trimmed = localized.trim();
    return trimmed.isNotEmpty ? trimmed : item.name;
  }

  String? _unavailableLabel(ExtraModel item, List<OutOfStockItem> unavailable) {
    if (!item.isAvailable) return AppStrings.canteenItemUnavailable.tr();
    final stock = _findUnavailableExtra(unavailable, item.id);
    if (stock != null && stock.available <= 0) {
      return AppStrings.canteenItemUnavailable.tr();
    }
    return null;
  }

  String _comboSubtitle(CanteenCombo combo, bool isArabic) {
    if (combo.items.isEmpty) return combo.getDescription(isArabic);
    return combo.items
        .map(
          (component) =>
              '${component.quantity}\u00d7 ${component.getName(isArabic)}',
        )
        .join(' \u00b7 ');
  }

  String _normalizeCategory(String raw) {
    final normalized = raw.trim().toLowerCase();
    return switch (normalized) {
      'cold_drinks' || 'hot_drinks' => 'drinks',
      _ => normalized,
    };
  }

  String _categoryLabel(String category) {
    return switch (_normalizeCategory(category)) {
      'all' => AppStrings.all.tr(),
      'combos' => AppStrings.combos.tr(),
      'drinks' => AppStrings.drinks.tr(),
      'food' => AppStrings.food.tr(),
      'snacks' => AppStrings.snacks.tr(),
      'desserts' => AppStrings.desserts.tr(),
      _ => category,
    };
  }
}

class _SheetHeader extends StatelessWidget {
  final String? subtitle;
  final VoidCallback onClose;

  const _SheetHeader({required this.onClose, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final description = subtitle;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              AppText(
                text: AppStrings.orderExtras.tr(),
                variant: AppTextVariant.heading,
                fontWeight: FontWeight.w700,
                color: tokens.ink,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (description != null && description.isNotEmpty)
                AppText(
                  text: description,
                  variant: AppTextVariant.caption,
                  color: tokens.ink2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacingTokens.s8),
        IconButton(
          onPressed: onClose,
          tooltip: AppStrings.close.tr(),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: Icon(Icons.close_rounded, color: tokens.ink2),
        ),
      ],
    );
  }
}

class _CategoryBar extends StatelessWidget {
  final List<String> categories;
  final bool hasCombos;
  final String selected;
  final ValueChanged<String> onSelected;

  const _CategoryBar({
    required this.categories,
    required this.hasCombos,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final chips = <String>['all', if (hasCombos) 'combos', ...categories];
    return SizedBox(
      height: AppSpacingTokens.s48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: chips.length,
        separatorBuilder: (context, index) =>
            const SizedBox(width: AppSpacingTokens.s8),
        itemBuilder: (context, index) {
          final category = chips[index];
          return PlaySpotFilterPill(
            label: _label(category),
            selected: selected == category,
            onTap: () => onSelected(category),
          );
        },
      ),
    );
  }

  String _label(String category) {
    return switch (category.toLowerCase()) {
      'all' => AppStrings.all.tr(),
      'combos' => AppStrings.combos.tr(),
      'drinks' => AppStrings.drinks.tr(),
      'food' => AppStrings.food.tr(),
      'snacks' => AppStrings.snacks.tr(),
      'desserts' => AppStrings.desserts.tr(),
      _ => category,
    };
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        top: AppSpacingTokens.s4,
        bottom: AppSpacingTokens.s8,
      ),
      child: AppText(
        text: label,
        variant: AppTextVariant.label,
        fontWeight: FontWeight.w700,
        color: AppColorTokens.of(context).ink2,
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final Key? stepperKey;
  final String title;
  final String? subtitle;
  final String? imageUrl;
  final String category;
  final double price;
  final double? originalAmount;
  final int quantity;
  final bool enabled;
  final String? unavailableLabel;
  final int max;
  final ValueChanged<int> onChanged;

  const _MenuRow({
    this.stepperKey,
    required this.title,
    required this.price,
    required this.quantity,
    required this.enabled,
    required this.max,
    required this.onChanged,
    this.subtitle,
    this.imageUrl,
    this.category = '',
    this.originalAmount,
    this.unavailableLabel,
  });

  IconData _fallbackIcon() {
    return switch (category) {
      'drinks' => Icons.local_drink_rounded,
      'food' => Icons.lunch_dining_rounded,
      'combos' => Icons.fastfood_rounded,
      _ => Icons.cookie_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final canChange = enabled && max > 0;
    final subtitleText = subtitle;
    final url = imageUrl?.trim();
    final fallbackThumb = ColoredBox(
      color: tokens.surfaceSubtle,
      child: Center(
        child: Icon(_fallbackIcon(), size: 20, color: tokens.inkMuted),
      ),
    );

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSpacingTokens.s8),
      child: PlaySpotSurfaceCard(
        tone: PlaySpotCardTone.tight,
        child: KazmoStepper(
          key: stepperKey,
          value: quantity,
          min: 0,
          max: canChange ? max : 0,
          onChanged: canChange ? onChanged : null,
          incrementLabel: AppStrings.canteenAddItem.tr(),
          decrementLabel: AppStrings.canteenRemoveItem.tr(),
          details: Row(
            children: [
              ClipRRect(
                borderRadius: AppRadiusTokens.controlBorderRadius,
                child: SizedBox(
                  width: AppSpacingTokens.s48,
                  height: AppSpacingTokens.s48,
                  child: url == null || url.isEmpty
                      ? fallbackThumb
                      : CachedNetworkImage(
                          imageUrl: url,
                          fit: BoxFit.cover,
                          memCacheWidth: 160,
                          fadeInDuration: const Duration(milliseconds: 120),
                          placeholder: (context, value) => fallbackThumb,
                          errorWidget: (context, value, error) => fallbackThumb,
                        ),
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppText(
                      text: title,
                      variant: AppTextVariant.bodyStrong,
                      color: canChange ? tokens.ink : tokens.inkMuted,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitleText != null && subtitleText.isNotEmpty)
                      AppText(
                        text: subtitleText,
                        variant: AppTextVariant.caption,
                        color: tokens.ink2,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: AppSpacingTokens.s4),
                    PriceWidget(
                      price: price,
                      originalAmount: originalAmount,
                      variant: originalAmount == null
                          ? KazmoMoneyVariant.amount
                          : KazmoMoneyVariant.discountPair,
                      size: KazmoMoneySize.compact,
                      color: canChange ? tokens.accentText : tokens.inkMuted,
                    ),
                    if (unavailableLabel != null) ...[
                      const SizedBox(height: AppSpacingTokens.s4),
                      AppText(
                        text: unavailableLabel ?? '',
                        variant: AppTextVariant.caption,
                        color: tokens.danger,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderFooter extends StatelessWidget {
  final int totalCount;
  final double total;
  final bool isOrdering;
  final VoidCallback onOrder;

  const _OrderFooter({
    required this.totalCount,
    required this.total,
    required this.isOrdering,
    required this.onOrder,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: AppText(
                text: totalCount > 0
                    ? '$totalCount ${AppStrings.cart.tr()}'
                    : AppStrings.cartEmpty.tr(),
                variant: AppTextVariant.caption,
                color: tokens.ink2,
              ),
            ),
            const SizedBox(width: AppSpacingTokens.s8),
            PriceWidget(
              price: total,
              size: KazmoMoneySize.price,
              color: tokens.accentText,
            ),
          ],
        ),
        const SizedBox(height: AppSpacingTokens.s8),
        AppButton(
          key: const ValueKey('canteen-order-button'),
          block: true,
          variant: AppButtonVariant.primary,
          loading: isOrdering,
          content: ButtonContent(label: AppStrings.addToOrder.tr()),
          behavior: ButtonBehavior.tap(
            isEnabled: totalCount > 0 && !isOrdering,
            onTap: onOrder,
          ),
        ),
      ],
    );
  }
}
