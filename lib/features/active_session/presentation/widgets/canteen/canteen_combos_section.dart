import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../../art_core/app_strings.dart';
import '../../../../../art_core/theme/play_spot_theme.dart';
import '../../../../../art_core/widgets/text/app_text.dart';
import '../../../domain/entities/canteen_combo.dart';
import '../../../domain/entities/out_of_stock_item.dart';
import 'canteen_combo_card.dart';

class CanteenCombosSection extends StatelessWidget {
  final List<CanteenCombo> combos;
  final List<OutOfStockItem> unavailable;
  final bool isArabic;
  final int Function(String id) getQty;
  final OutOfStockItem? Function(
    List<OutOfStockItem> unavail,
    CanteenCombo combo,
  )
  findUnavailable;
  final void Function(CanteenCombo combo) onAdd;
  final void Function(CanteenCombo combo) onRemove;

  const CanteenCombosSection({
    super.key,
    required this.combos,
    required this.unavailable,
    required this.isArabic,
    required this.getQty,
    required this.findUnavailable,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    if (combos.isEmpty) return const SizedBox.shrink();
    final colors = PlaySpotColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.local_fire_department_rounded,
              color: colors.warning,
              size: 19.sp,
            ),
            const SizedBox(width: AppSpacingTokens.s4),
            Expanded(
              child: AppText(
                text: AppStrings.combosAndOffers.tr(),
                fontSize: AppTypographyTokens.subtitleSize,
                fontWeight: FontWeight.bold,
                color: colors.ink,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacingTokens.s8),
        ...combos.map((combo) {
          final qty = getQty(combo.id);
          final unavail = findUnavailable(unavailable, combo);
          return CanteenComboCard(
            combo: combo,
            qty: qty,
            unavailableItem: unavail,
            isArabic: isArabic,
            onAdd: () => onAdd(combo),
            onRemove: () => onRemove(combo),
          );
        }),
        const SizedBox(height: AppSpacingTokens.s16),
      ],
    );
  }
}
