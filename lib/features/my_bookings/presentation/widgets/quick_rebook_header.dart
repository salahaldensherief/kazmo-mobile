import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/play_spot_theme.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class QuickRebookHeader extends StatelessWidget {
  final VoidCallback onClose;

  const QuickRebookHeader({super.key, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(AppSpacingTokens.s8),
          decoration: BoxDecoration(
            color: colors.accentSoft,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Icon(Icons.bolt_rounded, color: colors.accent, size: 24.sp),
        ),
        const SizedBox(width: AppSpacingTokens.s12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                text: AppStrings.quickRebookTitle.tr(),
                fontSize: AppTypographyTokens.sectionHeadingSize,
                fontWeight: FontWeight.bold,
                color: colors.ink,
              ),
              const SizedBox(height: AppSpacingTokens.s4),
              AppText(
                text: AppStrings.quickRebookSubtitle.tr(),
                fontSize: AppTypographyTokens.captionSize,
                color: colors.inkSecondary,
              ),
            ],
          ),
        ),
        IconButton(
          icon: Icon(
            Icons.close_rounded,
            color: colors.inkSecondary,
            size: 20.sp,
          ),
          onPressed: onClose,
        ),
      ],
    );
  }
}
