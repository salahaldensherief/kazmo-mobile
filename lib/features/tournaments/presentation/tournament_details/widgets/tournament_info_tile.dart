import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';

import '../../../../../art_core/theme/app_color_tokens.dart';
import '../../../../../art_core/widgets/cards/play_spot_surface_card.dart';
import '../../../../../art_core/widgets/text/app_text.dart';

class TournamentInfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? iconColor;
  final Widget? customValueWidget;

  const TournamentInfoTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.iconColor,
    this.customValueWidget,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final effectiveIconColor = iconColor ?? colors.accent;

    return PlaySpotSurfaceCard(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s12,
        vertical: AppSpacingTokens.s12,
      ),
      borderRadius: 13,
      backgroundColor: colors.surfaceSubtle,
      elevated: false,
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(AppSpacingTokens.s8),
            decoration: BoxDecoration(
              color: effectiveIconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadiusTokens.control),
              border: Border.all(
                color: effectiveIconColor.withValues(alpha: 0.25),
              ),
            ),
            child: Icon(
              icon,
              color: effectiveIconColor,
              size: AppComponentTokens.extent18,
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: label,
                  color: colors.inkMuted,
                  variant: AppTextVariant.overline,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                customValueWidget ??
                    AppText(
                      text: value,
                      color: colors.ink,
                      fontWeight: FontWeight.bold,
                      variant: AppTextVariant.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
