import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_elevation_tokens.dart';
import '../../theme/app_motion_tokens.dart';
import '../../theme/app_optical_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../../theme/app_typography_tokens.dart';
import '../text/app_text.dart';

enum PlaySpotFilterPillVariant { filter, selected, soft, accentSoft, disabled }

/// Selectable KAZMO filter chip with a 36 px visual box and 48 px hit target.
class PlaySpotFilterPill extends StatefulWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final PlaySpotFilterPillVariant? variant;

  const PlaySpotFilterPill({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
    this.variant,
  });

  @override
  State<PlaySpotFilterPill> createState() => _PlaySpotFilterPillState();
}

class _PlaySpotFilterPillState extends State<PlaySpotFilterPill> {
  bool _focused = false;

  PlaySpotFilterPillVariant get _variant =>
      widget.variant ??
      (widget.selected
          ? PlaySpotFilterPillVariant.selected
          : PlaySpotFilterPillVariant.filter);

  bool get _isEnabled => _variant != PlaySpotFilterPillVariant.disabled;

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final appearance = _appearance(tokens);
    final border = appearance.border;
    final duration = AppMotionTokens.resolveDuration(
      context,
      AppMotionTokens.standard,
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      child: FocusableActionDetector(
        enabled: _isEnabled,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _isEnabled ? widget.onTap : null,
            borderRadius: AppRadiusTokens.pillBorderRadius,
            child: Center(
              heightFactor: 1,
              widthFactor: 1,
              child: Opacity(
                opacity: appearance.opacity,
                child: AnimatedContainer(
                  key: const ValueKey('kazmo-chip-visual'),
                  duration: duration,
                  height: AppComponentTokens.chipHeight,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacingTokens.s12,
                  ),
                  decoration: BoxDecoration(
                    color: appearance.background,
                    borderRadius: AppRadiusTokens.pillBorderRadius,
                    border: border == null ? null : Border.all(color: border),
                    boxShadow: _focused
                        ? AppElevationTokens.focusRing(tokens)
                        : AppElevationTokens.shadowCard,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.icon != null) ...[
                        Icon(
                          widget.icon,
                          size: 14,
                          color: appearance.foreground,
                        ),
                        const SizedBox(width: AppSpacingTokens.s4),
                      ],
                      Flexible(
                        child: Padding(
                          padding: EdgeInsets.only(
                            top:
                                2 *
                                AppOpticalTokens.capCentreOffset(
                                  widget.label,
                                  AppTextVariant.label.fontSize,
                                ),
                          ),
                          child: AppText(
                            text: widget.label,
                            variant: AppTextVariant.label,
                            color: appearance.foreground,
                            fontWeight:
                                _variant == PlaySpotFilterPillVariant.selected
                                ? FontWeight.w700
                                : AppTypographyTokens.labelWeight,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  _PillAppearance _appearance(AppColorTokens tokens) {
    return switch (_variant) {
      PlaySpotFilterPillVariant.filter => _PillAppearance(
        background: tokens.surface,
        foreground: tokens.ink,
        border: tokens.borderControl,
      ),
      PlaySpotFilterPillVariant.selected => _PillAppearance(
        background: tokens.accent,
        foreground: tokens.onAccent,
        border: tokens.accent,
      ),
      PlaySpotFilterPillVariant.soft => _PillAppearance(
        background: tokens.surfaceSubtle,
        foreground: tokens.ink,
      ),
      PlaySpotFilterPillVariant.accentSoft => _PillAppearance(
        background: tokens.accentSoft,
        foreground: tokens.accent,
        border: tokens.accentBorder,
      ),
      PlaySpotFilterPillVariant.disabled => _PillAppearance(
        background: tokens.surfaceSubtle,
        foreground: tokens.inkMuted,
        border: tokens.border,
        opacity: 0.65,
      ),
    };
  }
}

class _PillAppearance {
  final Color background;
  final Color foreground;
  final Color? border;
  final double opacity;

  const _PillAppearance({
    required this.background,
    required this.foreground,
    this.border,
    this.opacity = 1.0,
  });
}
