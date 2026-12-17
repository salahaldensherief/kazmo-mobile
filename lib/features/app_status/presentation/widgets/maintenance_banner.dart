import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/play_spot_theme.dart';

class MaintenanceBanner extends StatelessWidget {
  final String? customMessage;

  const MaintenanceBanner({super.key, this.customMessage});

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    final raw = customMessage;
    final message = (raw != null && raw.isNotEmpty)
        ? raw
        : AppStrings.maintenanceActiveSessionNotice.tr();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s16,
        vertical: AppSpacingTokens.s12,
      ),
      decoration: BoxDecoration(
        color: colors.warningSoft,
        border: Border(
          bottom: BorderSide(
            color: colors.warning.withValues(alpha: 0.45),
            width: 1.w,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(6.r),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.warning.withValues(alpha: 0.16),
            ),
            child: Icon(
              TablerIcons.alert_triangle,
              color: colors.warning,
              size: 20.r,
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s12),
          Expanded(
            child: AppText(
              text: message,
              color: colors.warning,
              fontSize: AppTypographyTokens.captionSize,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
