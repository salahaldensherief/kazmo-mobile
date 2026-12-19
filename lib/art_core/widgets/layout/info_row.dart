import 'package:playspot/art_core/theme/app_optical_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import '../../theme/play_spot_theme.dart';
import '../text/app_text.dart';

class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? labelColor;
  final Color? valueColor;
  final double? fontSize;
  final IconData? prefixIcon;

  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.labelColor,
    this.valueColor,
    this.fontSize,
    this.prefixIcon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacingTokens.s8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                if (prefixIcon != null) ...[
                  Icon(
                    prefixIcon,
                    size: 16,
                    color: labelColor ?? colors.inkSecondary,
                  ),
                  const SizedBox(width: AppSpacingTokens.s8),
                ],
                Flexible(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top:
                          2 *
                          AppOpticalTokens.capCentreOffset(
                            label,
                            fontSize ?? AppTypographyTokens.bodySize,
                          ),
                    ),
                    child: AppText(
                      text: label,
                      fontSize: fontSize ?? AppTypographyTokens.bodySize,
                      color: labelColor ?? colors.inkSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s16),
          AppText(
            text: value,
            fontSize: fontSize ?? AppTypographyTokens.bodySize,
            color: valueColor ?? colors.ink,
            fontWeight: FontWeight.w600,
          ),
        ],
      ),
    );
  }
}
