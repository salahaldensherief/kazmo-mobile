import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_optical_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

enum PlaySpotStatusTone {
  neutral,
  accent,
  success,
  warning,
  danger,
  live,
  darkSoft,
}

/// Compact, non-interactive KAZMO status badge.
class PlaySpotStatusPill extends StatelessWidget {
  final String label;
  final Color? foregroundColor;
  final Color? backgroundColor;
  final Color? borderColor;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool showDot;
  final double? fontSize;
  final PlaySpotStatusTone? tone;

  const PlaySpotStatusPill({
    super.key,
    required this.label,
    this.foregroundColor,
    this.backgroundColor,
    this.borderColor,
    this.icon,
    this.trailingIcon,
    this.showDot = false,
    this.fontSize,
    this.tone,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final resolved = _resolveColors(tokens);
    final border = resolved.border;
    final dotColor = tone == PlaySpotStatusTone.live
        ? tokens.success
        : resolved.foreground;

    return Container(
      key: const ValueKey('kazmo-status-pill'),
      constraints: const BoxConstraints(
        minHeight: AppComponentTokens.mobileStatusChipHeight,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s8,
        vertical: AppSpacingTokens.s4,
      ),
      decoration: BoxDecoration(
        color: resolved.background,
        borderRadius: AppRadiusTokens.pillBorderRadius,
        border: border == null ? null : Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacingTokens.s4),
          ] else if (icon != null) ...[
            Icon(icon, size: 12, color: resolved.foreground),
            const SizedBox(width: AppSpacingTokens.s4),
          ],
          Flexible(
            child: Padding(
              padding: EdgeInsets.only(
                top:
                    2 *
                    AppOpticalTokens.capCentreOffset(
                      label,
                      fontSize ?? AppTextVariant.overline.fontSize,
                    ),
              ),
              child: AppText(
                text: label,
                variant: AppTextVariant.overline,
                fontSize: fontSize,
                height: 1.0,
                color: resolved.foreground,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: AppSpacingTokens.s4),
            Icon(trailingIcon, size: 12, color: resolved.foreground),
          ],
        ],
      ),
    );
  }

  _StatusColors _resolveColors(AppColorTokens tokens) {
    final currentTone = tone;
    if (currentTone == null) {
      return _StatusColors(
        foreground: foregroundColor ?? tokens.ink2,
        background: backgroundColor ?? tokens.surfaceSubtle,
        border: borderColor,
      );
    }
    return switch (currentTone) {
      PlaySpotStatusTone.neutral => _StatusColors(
        foreground: tokens.ink2,
        background: tokens.surfaceSubtle,
      ),
      PlaySpotStatusTone.accent => _StatusColors(
        foreground: tokens.accentText,
        background: tokens.accentSoft,
      ),
      PlaySpotStatusTone.success => _StatusColors(
        foreground: tokens.success,
        background: tokens.successSoft,
      ),
      PlaySpotStatusTone.warning => _StatusColors(
        foreground: tokens.warning,
        background: tokens.warningSoft,
      ),
      PlaySpotStatusTone.danger => _StatusColors(
        foreground: tokens.danger,
        background: tokens.dangerSoft,
      ),
      PlaySpotStatusTone.live => _StatusColors(
        foreground: tokens.onAccent,
        background: tokens.live,
      ),
      PlaySpotStatusTone.darkSoft => _StatusColors(
        foreground: Colors.white,
        background: Colors.white.withValues(alpha: 0.13),
        border: Colors.white.withValues(alpha: 0.15),
      ),
    };
  }
}

class _StatusColors {
  final Color foreground;
  final Color background;
  final Color? border;

  const _StatusColors({
    required this.foreground,
    required this.background,
    this.border,
  });
}
