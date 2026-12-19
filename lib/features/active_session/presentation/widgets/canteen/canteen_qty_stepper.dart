import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../../../art_core/app_strings.dart';
import '../../../../../art_core/theme/app_color_tokens.dart';
import '../../../../../art_core/widgets/text/app_text.dart';

class CanteenQtyStepper extends StatelessWidget {
  final int qty;
  final VoidCallback? onAdd;
  final VoidCallback onRemove;
  final Color? accentColor;

  const CanteenQtyStepper({
    super.key,
    required this.qty,
    required this.onAdd,
    required this.onRemove,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final effectiveAccent = accentColor ?? colors.accent;
    final canAdd = onAdd != null;
    if (qty == 0) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
          onTap: onAdd,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacingTokens.s12,
              vertical: AppSpacingTokens.s8,
            ),
            decoration: BoxDecoration(
              color: effectiveAccent.withValues(alpha: canAdd ? 0.14 : 0.06),
              borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
              border: Border.all(
                color: effectiveAccent.withValues(alpha: canAdd ? 0.55 : 0.2),
                width: 1.2,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.add_rounded,
                  size: AppComponentTokens.extent16,
                  color: canAdd ? effectiveAccent : colors.inkMuted,
                ),
                const SizedBox(width: AppSpacingTokens.s4),
                OpticalRowLabel(
                  child: AppText(
                    text: AppStrings.addSuggestion.tr(),
                    variant: AppTextVariant.caption,
                    fontWeight: FontWeight.bold,
                    color: canAdd ? effectiveAccent : colors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacingTokens.s4,
        vertical: AppSpacingTokens.s4,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
        border: Border.all(
          color: effectiveAccent.withValues(alpha: 0.45),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
              onTap: onRemove,
              child: Container(
                width: AppComponentTokens.extent34,
                height: AppComponentTokens.extent34,
                decoration: BoxDecoration(
                  color: colors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.border),
                ),
                child: Center(
                  child: Icon(
                    Icons.remove_rounded,
                    size: 16,
                    color: colors.ink,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacingTokens.s12,
            ),
            child: AppText(
              text: '$qty',
              variant: AppTextVariant.body,
              fontWeight: FontWeight.bold,
              color: colors.ink,
            ),
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
              onTap: onAdd,
              child: Container(
                width: AppComponentTokens.extent34,
                height: AppComponentTokens.extent34,
                decoration: BoxDecoration(
                  color: canAdd ? effectiveAccent : colors.inkMuted,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(Icons.add_rounded, size: 16, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
