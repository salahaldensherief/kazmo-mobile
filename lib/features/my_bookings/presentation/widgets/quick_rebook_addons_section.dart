import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../art_core/app_strings.dart';
import '../../../../../art_core/theme/app_color_tokens.dart';
import '../../../../../art_core/widgets/text/app_text.dart';
import '../quick_rebook_cubit.dart';
import '../quick_rebook_state.dart';

class QuickRebookAddonsSection extends StatelessWidget {
  final QuickRebookState state;

  const QuickRebookAddonsSection({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.availableExtras.isEmpty) {
      return const SizedBox.shrink();
    }

    final colors = AppColorTokens.of(context);
    final isArabic = context.locale.languageCode == 'ar';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          text: AppStrings.previousAddons.tr(),
          variant: AppTextVariant.label,
          fontWeight: FontWeight.bold,
          color: colors.ink,
        ),
        const SizedBox(height: AppSpacingTokens.s8),
        Container(
          padding: EdgeInsets.all(AppSpacingTokens.s12),
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            children: state.availableExtras.map((extra) {
              final quantity = state.selectedAddonQuantities[extra.id] ?? 0;
              final name = isArabic ? extra.nameAr : extra.nameEn;

              return Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacingTokens.s4),
                child: Row(
                  children: [
                    Icon(
                      Icons.local_cafe_outlined,
                      color: colors.ink2,
                      size: AppComponentTokens.extent16,
                    ),
                    const SizedBox(width: AppSpacingTokens.s8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: name,
                            variant: AppTextVariant.caption,
                            color: colors.ink,
                          ),
                          AppText(
                            text:
                                '${extra.price.toStringAsFixed(0)} ${AppStrings.egp.tr()}',
                            variant: AppTextVariant.overline,
                            color: colors.ink2,
                          ),
                        ],
                      ),
                    ),
                    if (quantity > 0) ...[
                      _buildQuantityButton(
                        colors,
                        icon: Icons.remove,
                        onTap: () => context
                            .read<QuickRebookCubit>()
                            .updateAddonQuantity(extra.id, quantity - 1),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacingTokens.s8,
                        ),
                        child: AppText(
                          text: quantity.toString(),
                          variant: AppTextVariant.caption,
                          fontWeight: FontWeight.bold,
                          color: colors.ink,
                        ),
                      ),
                    ],
                    _buildQuantityButton(
                      colors,
                      icon: Icons.add,
                      isPrimary: true,
                      onTap: () => context
                          .read<QuickRebookCubit>()
                          .updateAddonQuantity(extra.id, quantity + 1),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildQuantityButton(
    AppColorTokens colors, {
    required IconData icon,
    required VoidCallback onTap,
    bool isPrimary = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Center(
          child: Container(
            padding: EdgeInsets.all(AppSpacingTokens.s8),
            decoration: BoxDecoration(
              color: isPrimary ? colors.accentSoft : colors.surface,
              borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
              border: Border.all(
                color: isPrimary
                    ? colors.accent.withValues(alpha: 0.3)
                    : colors.border,
              ),
            ),
            child: Icon(
              icon,
              color: isPrimary ? colors.accent : colors.ink,
              size: AppComponentTokens.extent14,
            ),
          ),
        ),
      ),
    );
  }
}
