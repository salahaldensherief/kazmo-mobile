import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_motion_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

/// One 40 px visual slot inside the 3-column time grid (48 px hit target).
class TimeSlotTile extends StatelessWidget {
  final String label;
  final bool selected;
  final bool inRange;
  final bool booked;
  final bool waitlisted;
  final bool disabled;
  final String? disabledReason;
  final VoidCallback? onTap;

  const TimeSlotTile({
    super.key,
    required this.label,
    required this.selected,
    required this.inRange,
    required this.booked,
    required this.waitlisted,
    this.disabled = false,
    this.disabledReason,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final background = selected
        ? tokens.accent
        : (booked || disabled)
        ? tokens.surfaceSubtle
        : inRange
        ? tokens.accentSoft
        : tokens.surfaceSubtle;
    final foreground = selected
        ? tokens.onAccent
        : (booked || disabled)
        ? tokens.inkMuted
        : inRange
        ? tokens.accent
        : tokens.ink;

    final reason = disabledReason;
    final semanticsLabel = disabled && reason != null && reason.isNotEmpty
        ? '$label, $reason'
        : booked
        ? waitlisted
              ? '$label, ${AppStrings.waitlistJoined.tr()}'
              : '$label, ${AppStrings.booked.tr()}'
        : selected
        ? '$label, ${AppStrings.slotSelected.tr()}'
        : label;

    return Semantics(
      button: onTap != null && !disabled,
      enabled: onTap != null && !disabled,
      selected: selected,
      label: semanticsLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppComponentTokens.minHitTarget,
          minHeight: AppComponentTokens.minHitTarget,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadiusTokens.controlBorderRadius,
            child: Center(
              child: AnimatedContainer(
                duration: AppMotionTokens.resolveDuration(
                  context,
                  AppMotionTokens.standard,
                ),
                height: AppComponentTokens.buttonCompactHeight,
                width: double.infinity,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacingTokens.s4,
                ),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: AppRadiusTokens.controlBorderRadius,
                  border: selected
                      ? Border.all(color: tokens.accent)
                      : inRange
                      ? Border.all(color: tokens.accentBorder)
                      : null,
                ),
                child: AppText(
                  text: label,
                  variant: AppTextVariant.label,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: foreground,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDecoration: booked ? TextDecoration.lineThrough : null,
                  textDirection: ui.TextDirection.ltr,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
