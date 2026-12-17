import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:playspot/art_core/theme/play_spot_theme.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class RoomDetailChip extends StatelessWidget {
  final String label;
  final Color themeColor;
  const RoomDetailChip({
    super.key,
    required this.label,
    required this.themeColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    final effectiveAccent = colors.isDark ? themeColor : colors.accent;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s8,
        vertical: AppSpacingTokens.s4,
      ),
      decoration: BoxDecoration(
        color: colors.isDark
            ? Colors.white.withValues(alpha: 0.03)
            : colors.surfaceSunken,
        borderRadius: BorderRadius.circular(6.r),
        border: Border.all(
          color: colors.isDark
              ? effectiveAccent.withValues(alpha: 0.15)
              : colors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle,
            size: 14,
            color: colors.isDark
                ? effectiveAccent.withValues(alpha: 0.6)
                : effectiveAccent,
          ),
          6.horizontalSpace,
          Flexible(
            child: AppText(
              text: label,
              fontSize: AppTypographyTokens.captionSize,
              color: colors.isDark ? Colors.white70 : colors.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
