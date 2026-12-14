import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_elevation_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';

enum PlaySpotCardTone { padded, tight, flush, dark, subtle }

/// Flat bordered KAZMO surface. Cards never cast a shadow.
class PlaySpotSurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final VoidCallback? onTap;
  final bool elevated;
  final PlaySpotCardTone tone;
  final bool selected;

  const PlaySpotSurfaceCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = AppRadiusTokens.card,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 1,
    this.onTap,
    this.elevated = false,
    this.tone = PlaySpotCardTone.padded,
    this.selected = false,
  });

  EdgeInsetsGeometry get _resolvedPadding {
    final customPadding = padding;
    if (customPadding != null) return customPadding;
    return switch (tone) {
      PlaySpotCardTone.padded ||
      PlaySpotCardTone.dark ||
      PlaySpotCardTone.subtle => const EdgeInsets.all(AppSpacingTokens.s16),
      PlaySpotCardTone.tight => const EdgeInsets.all(AppSpacingTokens.s12),
      PlaySpotCardTone.flush => EdgeInsets.zero,
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final radius = BorderRadius.circular(borderRadius);
    final isDark = tone == PlaySpotCardTone.dark;
    final toneColor = isDark
        ? tokens.live
        : tone == PlaySpotCardTone.subtle
        ? tokens.surfaceSubtle
        : tokens.surface;
    final effectiveBorderColor = selected
        ? tokens.accent
        : borderColor ?? (isDark ? Colors.transparent : tokens.border);
    final effectiveBorderWidth = selected ? 2.0 : (isDark ? 0.0 : borderWidth);

    final surfaceColor = backgroundColor ?? toneColor;
    final boxBorder = effectiveBorderWidth == 0
        ? null
        : Border.all(color: effectiveBorderColor, width: effectiveBorderWidth);

    if (onTap == null) {
      return Container(
        key: const ValueKey('kazmo-card-surface'),
        margin: margin,
        padding: _resolvedPadding,
        clipBehavior: tone == PlaySpotCardTone.flush
            ? Clip.antiAlias
            : Clip.none,
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: radius,
          border: boxBorder,
          boxShadow: AppElevationTokens.shadowCard,
        ),
        child: child,
      );
    }

    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: Material(
        color: surfaceColor,
        borderRadius: radius,
        clipBehavior: tone == PlaySpotCardTone.flush
            ? Clip.antiAlias
            : Clip.none,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            key: const ValueKey('kazmo-card-surface'),
            padding: _resolvedPadding,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: boxBorder,
              boxShadow: AppElevationTokens.shadowCard,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
