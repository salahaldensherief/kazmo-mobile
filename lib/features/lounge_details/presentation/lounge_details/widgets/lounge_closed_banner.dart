import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/play_spot_theme.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class LoungeClosedBanner extends StatelessWidget {
  const LoungeClosedBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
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
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: colors.danger.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.info_outline, color: colors.danger, size: 20.sp),
          const SizedBox(width: AppSpacingTokens.s8),
          AppText(
            text: AppStrings.closed.tr().toUpperCase(),
            fontSize: AppTypographyTokens.bodySize,
            fontWeight: FontWeight.bold,
            color: colors.danger,
            letterSpacing: 1,
          ),
        ],
      ),
    );
  }
}
