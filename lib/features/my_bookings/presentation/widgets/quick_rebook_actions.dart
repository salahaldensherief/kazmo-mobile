import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_style_config.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class QuickRebookActions extends StatelessWidget {
  final bool canCheckout;
  final VoidCallback onCheckout;
  final VoidCallback onCustomize;

  const QuickRebookActions({
    super.key,
    required this.canCheckout,
    required this.onCheckout,
    required this.onCustomize,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(AppSpacingTokens.s12),
          decoration: BoxDecoration(
            color: colors.accentSoft,
            borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
            border: Border.all(color: colors.accent.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.verified_user_outlined,
                color: colors.accent,
                size: AppComponentTokens.extent18,
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              Expanded(
                child: OpticalRowLabel(
                  child: AppText(
                    text: AppStrings.quickRebookPricingAtCheckout.tr(),
                    variant: AppTextVariant.caption,
                    color: colors.ink2,
                    overflow: TextOverflow.visible,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacingTokens.s20),
        AppButton(
          content: ButtonContent(
            label: AppStrings.instantCheckout.tr(),
            icon: Icon(
              Icons.flash_on_rounded,
              color: canCheckout ? colors.onAccent : colors.inkMuted,
              size: AppComponentTokens.extent18,
            ),
          ),
          buttonConfig: ButtonConfig(
            height: AppComponentTokens.extent48,
            gradient: canCheckout ? colors.primaryGradient : null,
            backgroundColor: colors.surfaceSubtle,
            borderRadius: 999,
            textStyle: AppTypographyTokens.body().copyWith(
              color: canCheckout ? colors.onAccent : colors.inkMuted,

              fontWeight: FontWeight.w700,
            ),
          ),
          behavior: ButtonBehavior.tap(
            isEnabled: canCheckout,
            onTap: canCheckout ? onCheckout : null,
          ),
        ),
        const SizedBox(height: AppSpacingTokens.s8),
        AppButton(
          content: ButtonContent(label: AppStrings.quickRebookCustomize.tr()),
          buttonConfig: ButtonConfig(
            height: AppComponentTokens.extent46,
            backgroundColor: Colors.transparent,
            borderColor: colors.borderStrong,
            isOutlined: true,
            borderRadius: 999,
            textStyle: AppTypographyTokens.label().copyWith(
              color: colors.ink,

              fontWeight: FontWeight.w700,
            ),
          ),
          behavior: ButtonBehavior.tap(onTap: onCustomize),
        ),
      ],
    );
  }
}
