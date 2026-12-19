import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class LoungeClosedBanner extends StatelessWidget {
  const LoungeClosedBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Container(
      width: double.infinity,
      margin: EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        0,
        AppSpacingTokens.s16,
        AppSpacingTokens.s16,
      ),
      padding: EdgeInsets.symmetric(vertical: AppSpacingTokens.s12),
      decoration: BoxDecoration(
        color: colors.dangerSoft,
        borderRadius: BorderRadius.circular(AppRadiusTokens.card),
        border: Border.all(color: colors.danger.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.info_outline,
            color: colors.danger,
            size: AppComponentTokens.extent20,
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          OpticalRowLabel(
            child: AppText(
              text: AppStrings.closed.tr().toUpperCase(),
              variant: AppTextVariant.body,
              fontWeight: FontWeight.bold,
              color: colors.danger,
            ),
          ),
        ],
      ),
    );
  }
}
