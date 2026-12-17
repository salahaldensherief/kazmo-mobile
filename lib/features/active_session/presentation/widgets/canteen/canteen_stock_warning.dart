import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../../art_core/app_strings.dart';
import '../../../../../art_core/theme/play_spot_theme.dart';
import '../../../../../art_core/widgets/text/app_text.dart';

class CanteenStockWarning extends StatelessWidget {
  const CanteenStockWarning({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    return Padding(
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacingTokens.s16,
      ),
      child: Container(
        width: double.infinity,
        padding: EdgeInsetsDirectional.all(AppSpacingTokens.s12),
        decoration: BoxDecoration(
          color: colors.dangerSoft,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: colors.danger.withValues(alpha: 0.45)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: colors.danger,
              size: 20.sp,
            ),
            const SizedBox(width: AppSpacingTokens.s8),
            Expanded(
              child: AppText(
                text: AppStrings.outOfStockError.tr(),
                fontSize: AppTypographyTokens.captionSize,
                fontWeight: FontWeight.w600,
                color: colors.danger,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
