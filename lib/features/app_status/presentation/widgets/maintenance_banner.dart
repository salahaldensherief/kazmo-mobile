import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';

class MaintenanceBanner extends StatelessWidget {
  final String? customMessage;

  const MaintenanceBanner({super.key, this.customMessage});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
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
            width: AppComponentTokens.extent1,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(AppSpacingTokens.s8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.warning.withValues(alpha: 0.16),
            ),
            child: Icon(
              TablerIcons.alert_triangle,
              color: colors.warning,
              size: AppComponentTokens.extent20,
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s12),
          Expanded(
            child: OpticalRowLabel(
              child: AppText(
                text: message,
                color: colors.warning,
                variant: AppTextVariant.caption,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
